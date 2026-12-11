-- Allow SSLCommerz hosted-checkout payments (bKash/Nagad/Rocket/cards via one gateway).
ALTER TABLE public.payment_transactions
  DROP CONSTRAINT IF EXISTS payment_transactions_payment_method_check;
ALTER TABLE public.payment_transactions
  ADD CONSTRAINT payment_transactions_payment_method_check
  CHECK (payment_method IN ('bKash', 'Nagad', 'Card', 'Free', 'SSLCommerz'));

-- A gateway transaction id can only pay for one invoice.
CREATE UNIQUE INDEX IF NOT EXISTS uq_payment_transactions_gateway_trx
  ON public.payment_transactions (provider_trx_id)
  WHERE payment_method = 'SSLCommerz' AND status = 'verified';
