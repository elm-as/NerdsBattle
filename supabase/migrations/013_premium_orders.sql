-- Paiement du pass sans publicité par SasPay.
-- Une commande est créée par la fonction premium-checkout, puis payée par le webhook
-- saspay-webhook. Le prix est fixé ici, jamais envoyé par l'app.

CREATE TABLE IF NOT EXISTS public.premium_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  amount_xof integer NOT NULL DEFAULT 2500,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'paid', 'failed')),
  saspay_session_id text,
  saspay_reference text,
  created_at timestamptz NOT NULL DEFAULT now(),
  paid_at timestamptz
);

CREATE INDEX IF NOT EXISTS premium_orders_user_idx ON public.premium_orders (user_id);

ALTER TABLE public.premium_orders ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "premium_orders: own read" ON public.premium_orders;
CREATE POLICY "premium_orders: own read" ON public.premium_orders
  FOR SELECT TO authenticated USING (auth.uid() = user_id);

REVOKE ALL ON public.premium_orders FROM anon, authenticated;
GRANT SELECT ON public.premium_orders TO authenticated;

-- Appelée uniquement par le webhook (service_role). Idempotente : SasPay peut renvoyer
-- le même événement plusieurs fois.
CREATE OR REPLACE FUNCTION public.mark_premium_order_paid(p_order_id uuid, p_reference text, p_amount numeric)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.premium_orders%ROWTYPE;
BEGIN
  SELECT * INTO v_order FROM public.premium_orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN false;
  END IF;
  IF v_order.status = 'paid' THEN
    RETURN true;
  END IF;
  IF p_amount < v_order.amount_xof THEN
    RAISE EXCEPTION 'Montant payé insuffisant';
  END IF;

  UPDATE public.premium_orders
  SET status = 'paid', saspay_reference = p_reference, paid_at = now()
  WHERE id = p_order_id;

  PERFORM set_config('app.trusted_rpc', 'true', true);
  UPDATE public.profiles SET is_premium = true, updated_at = now() WHERE id = v_order.user_id;
  RETURN true;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_premium_order_paid(uuid, text, numeric) FROM public, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_premium_order_paid(uuid, text, numeric) TO service_role;
