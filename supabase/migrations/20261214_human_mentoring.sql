-- Human mentoring: learners ask a human mentor when the AI tutor isn't enough.
CREATE TABLE IF NOT EXISTS public.mentor_requests (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  learner_id       uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject          text NOT NULL,
  question_id      uuid REFERENCES public.questions(id) ON DELETE SET NULL,
  language         text NOT NULL DEFAULT 'bn' CHECK (language IN ('bn', 'en')),
  context          jsonb NOT NULL DEFAULT '{}'::jsonb,   -- { myAttempt, hintsSeen }
  status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'claimed', 'answered', 'closed')),
  claimed_by_email text,
  claimed_by_name  text,                                 -- shown to learner ("Mentor Rafi"); never the email
  claimed_at       timestamptz,
  answered_at      timestamptz,
  learner_rating   smallint CHECK (learner_rating BETWEEN 1 AND 5),
  learner_comment  text,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS mentor_requests_learner_idx ON public.mentor_requests (learner_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS mentor_requests_queue_idx ON public.mentor_requests (status, created_at);

CREATE TABLE IF NOT EXISTS public.mentor_messages (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  request_id   uuid NOT NULL REFERENCES public.mentor_requests(id) ON DELETE CASCADE,
  author_type  text NOT NULL CHECK (author_type IN ('learner', 'mentor')),
  author_name  text NOT NULL,
  author_email text,                                     -- mentors only, for audit; not returned to learners
  body         text NOT NULL,
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS mentor_messages_request_idx ON public.mentor_messages (request_id, created_at);

-- Accessed only through ai-service.
ALTER TABLE public.mentor_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_messages ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mentor_requests, public.mentor_messages FROM anon, authenticated;
