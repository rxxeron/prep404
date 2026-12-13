-- admin panel support: a record of every staff broadcast (the in-app notifications themselves live per learner).
SET search_path = progress, public;
CREATE TABLE broadcasts (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title         text NOT NULL CHECK (length(title) BETWEEN 1 AND 120),
  body          text NOT NULL CHECK (length(body) BETWEEN 1 AND 1000),
  target_route  text CHECK (target_route IS NULL OR target_route ~ '^/[A-Za-z0-9/_-]*$'),
  external_url  text CHECK (external_url IS NULL OR external_url ~ '^https://'),
  sent_by       uuid NOT NULL,
  recipients    integer NOT NULL CHECK (recipients >= 0),
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX broadcasts_recent ON broadcasts (created_at DESC);
