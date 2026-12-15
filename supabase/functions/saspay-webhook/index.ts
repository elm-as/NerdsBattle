// Reçoit les notifications SasPay. C'est le seul endroit où le pass est activé :
// le retour du navigateur ne prouve rien, le webhook est signé par SasPay.
import { createClient } from 'npm:@supabase/supabase-js@2';
import { reconcileOrders } from '../_shared/reconcile.ts';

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
  // Signature fausse ou trop vieille : acquittée sans traitement. Refuser bloquerait
  // l'enregistrement du webhook chez SasPay sans rien protéger, car un pass ne
  // s'active que si l'API SasPay confirme elle-même le paiement.
  const age = Math.abs(Math.floor(Date.now() / 1000) - Number(timestamp));
  if (!Number.isFinite(age) || age > WINDOW_SECONDS) {
    console.warn(`[webhook] horodatage refusé (${timestamp}), acquitté sans traitement`);
    return Response.json({ ok: true, processed: false });
  }
  const expected = await hmacHex(secret.trim(), `${timestamp}.${raw}`);
  if (!safeEqual(expected, signature.trim().toLowerCase().replace(/^sha256=/, ''))) {
    console.warn(
      `[webhook] signature différente (reçue ${signature.length} car., début ${signature.slice(0, 6)}), acquitté sans traitement`
    );
    return Response.json({ ok: true, processed: false });
  }

  let event: { event: string };
  try {
    event = JSON.parse(raw);
  } catch {
    return new Response('charge illisible', { status: 400 });
  }

  // Les autres événements (dont webhook.test) sont acquittés, sinon SasPay réessaie.
  if (event.event !== 'transaction.success') return Response.json({ received: true });

  // Le webhook ne contient pas notre numéro de commande : on revérifie auprès de SasPay
  // l'état des sessions en attente, et seules celles réellement payées activent un pass.
  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const paid = await reconcileOrders(admin);
  return Response.json({ received: true, paid });
});
