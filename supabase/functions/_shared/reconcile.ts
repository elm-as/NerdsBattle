// Vérifie auprès de SasPay l'état réel des sessions de paiement et active les pass payés.
// Le webhook SasPay ne renvoie pas nos métadonnées : on retrouve la commande par la
// session que l'on a enregistrée à sa création.
import type { SupabaseClient } from 'npm:@supabase/supabase-js@2';

const SASPAY_API = Deno.env.get('SASPAY_API_URL') ?? 'https://api.saspay.me/api/v1';

interface PendingOrder {
  id: string;
  amount_xof: number;
  saspay_session_id: string;
}

async function sessionStatus(sessionId: string, secretKey: string) {
  const res = await fetch(`${SASPAY_API}/checkout-sessions/${encodeURIComponent(sessionId)}/status/`, {
    headers: { Authorization: `Bearer ${secretKey}` },
  });
  if (!res.ok) {
    console.warn('[saspay] statut illisible', sessionId, res.status);
    return null;
  }
  const raw = (await res.json().catch(() => ({}))) as Record<string, unknown>;
  // SasPay peut envelopper la réponse dans `data`.
  return ((raw.data && typeof raw.data === 'object' ? raw.data : raw)) as {
    status?: string;
    transaction_status?: string;
    transaction_reference?: string;
    transaction_id?: string;
  };
}

/** Rend le nombre de commandes passées à « payée ». */
export async function reconcileOrders(admin: SupabaseClient, filter: { userId?: string; orderId?: string } = {}) {
  const secretKey = Deno.env.get('SASPAY_SECRET_KEY');
  if (!secretKey) return 0;

  let query = admin
    .from('premium_orders')
    .select('id, amount_xof, saspay_session_id')
    .eq('status', 'pending')
    .not('saspay_session_id', 'is', null)
    .gte('created_at', new Date(Date.now() - 3 * 24 * 3600 * 1000).toISOString())
    .order('created_at', { ascending: false })
    .limit(25);
  if (filter.userId) query = query.eq('user_id', filter.userId);
  if (filter.orderId) query = query.eq('id', filter.orderId);

  const { data: orders, error } = await query;
  if (error || !orders) {
    console.error('[saspay] commandes illisibles', error?.message);
    return 0;
  }

  let paid = 0;
  for (const order of orders as PendingOrder[]) {
    const status = await sessionStatus(order.saspay_session_id, secretKey);
    if (!status) continue;
    if (status.status === 'PAID' && (status.transaction_status ?? 'SUCCESS') === 'SUCCESS') {
      const { data, error: rpcError } = await admin.rpc('mark_premium_order_paid', {
        p_order_id: order.id,
        p_reference: status.transaction_reference ?? status.transaction_id ?? 'saspay',
        p_amount: order.amount_xof,
      });
      if (rpcError) console.error('[saspay] activation impossible', order.id, rpcError.message);
      else if (data === true) paid++;
    } else if (status.status === 'EXPIRED' || status.status === 'CANCELLED') {
      await admin.from('premium_orders').update({ status: 'failed' }).eq('id', order.id);
    }
  }
  return paid;
}
