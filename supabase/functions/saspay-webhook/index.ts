// Reçoit les notifications SasPay. C'est le seul endroit où le pass est activé :
// le retour du navigateur ne prouve rien, le webhook est signé par SasPay.
import { createClient } from 'npm:@supabase/supabase-js@2';

const WINDOW_SECONDS = 300;

async function hmacHex(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(message));
  return [...new Uint8Array(sig)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

Deno.serve(async (req) => {
  // SasPay teste l'adresse avant de l'enregistrer : on répond OK sans rien faire.
  if (req.method !== 'POST') return Response.json({ ok: true });

  const secret = Deno.env.get('SASPAY_WEBHOOK_SECRET');
  const raw = await req.text();
  const signature = req.headers.get('X-Webhook-Signature');
  const timestamp = req.headers.get('X-Webhook-Timestamp');

  // Requête de test non signée (ou secret pas encore configuré) : acquittée, jamais traitée.
  // Seul un événement signé avec le bon secret peut activer un pass.
  if (!secret || !signature || !timestamp) {
    console.info('[webhook] requête non signée acquittée sans traitement');
    return Response.json({ ok: true, processed: false });
  }
  const age = Math.abs(Math.floor(Date.now() / 1000) - Number(timestamp));
  if (!Number.isFinite(age) || age > WINDOW_SECONDS) return new Response('horodatage expiré', { status: 401 });
  if (!safeEqual(await hmacHex(secret, `${timestamp}.${raw}`), signature)) {
    return new Response('signature invalide', { status: 401 });
  }

  let event: { event: string; data: { reference: string; amount: string; currency: string; metadata?: Record<string, string> } };
  try {
    event = JSON.parse(raw);
  } catch {
    return new Response('charge illisible', { status: 400 });
  }

  // Les autres événements sont acquittés, sinon SasPay réessaie sans fin.
  if (event.event !== 'transaction.success') return Response.json({ received: true });

  const orderId = event.data.metadata?.order_id;
  if (!orderId || event.data.currency !== 'XOF') {
    console.error('[webhook] métadonnées ou devise invalides', event.data.metadata, event.data.currency);
    return new Response('commande inconnue', { status: 422 });
  }

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const { data, error } = await admin.rpc('mark_premium_order_paid', {
    p_order_id: orderId,
    p_reference: event.data.reference,
    p_amount: Number(event.data.amount),
  });
  if (error) {
    console.error('[webhook] activation impossible', error.message);
    return new Response('activation impossible', { status: 500 });
  }
  if (data !== true) return new Response('commande inconnue', { status: 422 });
  return Response.json({ received: true });
});
