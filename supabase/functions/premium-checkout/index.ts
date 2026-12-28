// Crée une commande de pass sans publicité et rend l'URL de la page de paiement SasPay.
// Le prix est fixé côté serveur (premium_orders.amount_xof), jamais lu depuis la requête.
import { createClient } from 'npm:@supabase/supabase-js@2';
import { reconcileOrders } from '../_shared/reconcile.ts';

const SASPAY_API = Deno.env.get('SASPAY_API_URL') ?? 'https://api.saspay.me/api/v1';
const PRICE_XOF = 2500;

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });
}

/** Origine d'une adresse web, ou `null` si ce n'en est pas une. */
function originOf(address: string): string | null {
  try {
    const parsed = new URL(address);
    return /^https?:$/.test(parsed.protocol) ? parsed.origin : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'Méthode non autorisée' }, 405);

  const secretKey = Deno.env.get('SASPAY_SECRET_KEY');
  if (!secretKey) return json({ error: 'Paiement pas encore configuré.' }, 503);

  const url = Deno.env.get('SUPABASE_URL')!;
  const userClient = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } },
  });
  const { data: auth } = await userClient.auth.getUser();
  const user = auth?.user;
  if (!user) return json({ error: 'Connecte-toi pour activer le pass.' }, 401);

  const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  const { data: profile } = await admin.from('profiles').select('name, is_premium').eq('id', user.id).maybeSingle();
  if (profile?.is_premium) return json({ alreadyPremium: true });

  let returnUrl = '';
  let verify = false;
  try {
    const body = await req.json();
    returnUrl = String(body?.returnUrl ?? '');
    verify = body?.verify === true;
  } catch { /* corps vide accepté */ }

  // Retour de la page de paiement : on revérifie les commandes de cet élève auprès de SasPay.
  if (verify) {
    await reconcileOrders(admin, { userId: user.id });
    const { data: after } = await admin.from('profiles').select('is_premium').eq('id', user.id).maybeSingle();
    return json({ isPremium: after?.is_premium === true });
  }
  // Même origine exacte que l'app : « https://notre-site.app.pirate.com » commence pareil mais n'est pas nous.
  const allowed = (Deno.env.get('APP_URL') ?? '').replace(/\/$/, '');
  if (allowed && originOf(returnUrl) !== originOf(allowed)) returnUrl = `${allowed}/profile`;
  if (!originOf(returnUrl)) return json({ error: 'URL de retour invalide.' }, 400);

  // Personne n'a besoin de plus de 10 essais par heure : au-delà, on protège le compte SasPay.
  const { count } = await admin
    .from('premium_orders')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', user.id)
    .gte('created_at', new Date(Date.now() - 3_600_000).toISOString());
  if ((count ?? 0) >= 10) return json({ error: 'Trop d’essais. Réessaie dans une heure.' }, 429);

  const { data: order, error: orderError } = await admin
    .from('premium_orders')
    .insert({ user_id: user.id, amount_xof: PRICE_XOF })
    .select('id')
    .single();
  if (orderError || !order) {
    console.error('[checkout] commande impossible', orderError?.message);
    return json({ error: 'Commande impossible pour le moment.' }, 500);
  }

  const sep = returnUrl.includes('?') ? '&' : '?';
  const res = await fetch(`${SASPAY_API}/checkout-sessions/`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${secretKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      amount: PRICE_XOF.toFixed(2),
      currency: 'XOF',
      description: 'NerdsBattle : pass sans publicité',
      customer_email: user.email,
      customer_name: profile?.name ?? 'Élève NerdsBattle',
      return_url: `${returnUrl}${sep}paiement=${order.id}`,
      metadata: { order_id: order.id },
    }),
  });

  if (!res.ok) {
    console.error('[checkout] SasPay a refusé', res.status, await res.text());
    await admin.from('premium_orders').update({ status: 'failed' }).eq('id', order.id);
    return json({ error: "Le paiement n'a pas pu démarrer. Réessaie dans un instant." }, 502);
  }

  // SasPay peut envelopper la session dans `data` : on accepte les deux formes.
  const raw = (await res.json().catch(() => ({}))) as Record<string, unknown>;
  const box = (raw.data && typeof raw.data === 'object' ? raw.data : raw.session && typeof raw.session === 'object' ? raw.session : raw) as Record<string, unknown>;
  const pick = (...keys: string[]) => {
    for (const k of keys) {
      const v = box[k] ?? raw[k];
      if (typeof v === 'string' && v) return v;
      if (typeof v === 'number') return String(v);
    }
    return '';
  };
  const sessionId = pick('id', 'session_id', 'checkout_session_id', 'uuid', 'reference');
  const checkoutUrl = pick('checkout_url', 'url', 'payment_url', 'checkoutUrl', 'redirect_url', 'link');
  if (!checkoutUrl) {
    console.error('[checkout] réponse SasPay sans URL', 'champs :', Object.keys(raw).join(','), '| data :', Object.keys(box).join(','));
    await admin.from('premium_orders').update({ status: 'failed' }).eq('id', order.id);
    return json({ error: "Le paiement n'a pas pu démarrer. Réessaie dans un instant." }, 502);
  }
  await admin.from('premium_orders').update({ saspay_session_id: sessionId || null }).eq('id', order.id);
  return json({ checkoutUrl, orderId: order.id });
});
