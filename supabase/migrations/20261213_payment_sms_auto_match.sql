-- Non-merchant bKash/Nagad auto-verification.
-- A phone with the Prep404 wallet SIM forwards incoming "money received" SMS to
-- billing-service (/api/v1/billing/sms/ingest); payments with a matching TrxID are verified.

CREATE TABLE IF NOT EXISTS public.payment_sms_devices (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  label            text NOT NULL,
  wallet           text NOT NULL CHECK (wallet IN ('bKash', 'Nagad')),
  wallet_number    text NOT NULL,
  token_hash       text NOT NULL UNIQUE,          -- sha256 of the device token; the token is shown once
  is_active        boolean NOT NULL DEFAULT true,
  last_seen_at     timestamptz,
  battery_pct      smallint,
  last_balance_bdt numeric(12,2),
  created_at       timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.payment_sms_inbox (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  device_id              uuid NOT NULL REFERENCES public.payment_sms_devices(id),
  wallet                 text NOT NULL CHECK (wallet IN ('bKash', 'Nagad')),
  sender_number          text,
  amount_bdt             numeric(12,2) NOT NULL,
  trx_id                 text NOT NULL,
  balance_bdt            numeric(12,2),
  balance_chain_ok       boolean,                 -- false = balance doesn't add up: never auto-verify
  status                 text NOT NULL DEFAULT 'unmatched' CHECK (status IN ('unmatched', 'matched', 'ignored')),
  matched_transaction_id uuid UNIQUE REFERENCES public.payment_transactions(id),
  matched_at             timestamptz,
  received_at            timestamptz NOT NULL DEFAULT now(),
  raw_text               text NOT NULL,
  created_at             timestamptz NOT NULL DEFAULT now(),
  UNIQUE (wallet, trx_id)
);

CREATE INDEX IF NOT EXISTS payment_sms_inbox_unmatched_idx
  ON public.payment_sms_inbox (wallet, received_at DESC) WHERE matched_transaction_id IS NULL;
CREATE INDEX IF NOT EXISTS payment_sms_inbox_trx_upper_idx
  ON public.payment_sms_inbox (wallet, upper(trx_id));

-- Service-only tables: no client access through PostgREST.
ALTER TABLE public.payment_sms_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_sms_inbox ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.payment_sms_devices, public.payment_sms_inbox FROM anon, authenticated;
