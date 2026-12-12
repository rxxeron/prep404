-- Exam integrity signals + per-answer timing (training data and fair ranking).
-- Records only THAT a learner left the exam and for how long; never which other app was used.

-- 1. Per-answer timing on the existing outcomes table
DO $$
BEGIN
  IF to_regclass('public.exam_submission_answers') IS NOT NULL THEN
    ALTER TABLE public.exam_submission_answers
      ADD COLUMN IF NOT EXISTS time_spent_ms integer CHECK (time_spent_ms IS NULL OR time_spent_ms >= 0),
      ADD COLUMN IF NOT EXISTS answer_changes smallint CHECK (answer_changes IS NULL OR answer_changes >= 0);
  END IF;
END $$;

-- 2. One row of integrity signals per submission
CREATE TABLE IF NOT EXISTS public.exam_attempt_signals (
  submission_id          uuid PRIMARY KEY REFERENCES public.exam_submissions(id) ON DELETE CASCADE,
  user_id                uuid NOT NULL,
  exam_id                uuid NOT NULL,
  platform               text CHECK (platform IN ('android', 'ios', 'web')),
  away_count             integer NOT NULL DEFAULT 0 CHECK (away_count >= 0),
  away_total_ms          integer NOT NULL DEFAULT 0 CHECK (away_total_ms >= 0),
  longest_away_ms        integer NOT NULL DEFAULT 0 CHECK (longest_away_ms >= 0),
  multi_window           boolean NOT NULL DEFAULT false,
  screen_capture_blocked integer NOT NULL DEFAULT 0 CHECK (screen_capture_blocked >= 0),
  integrity_score        smallint NOT NULL CHECK (integrity_score BETWEEN 0 AND 100),
  flagged                boolean NOT NULL DEFAULT false,
  reasons                text[] NOT NULL DEFAULT '{}',
  review_outcome         text CHECK (review_outcome IN ('cleared', 'warned', 'unranked')),
  reviewed_by            uuid,
  reviewed_at            timestamptz,
  created_at             timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS exam_attempt_signals_flagged_idx
  ON public.exam_attempt_signals (exam_id, created_at DESC) WHERE flagged AND review_outcome IS NULL;
CREATE INDEX IF NOT EXISTS exam_attempt_signals_user_idx
  ON public.exam_attempt_signals (user_id, created_at DESC);

-- Service role (exam-service) only; learners and anon cannot read or write.
ALTER TABLE public.exam_attempt_signals ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.exam_attempt_signals FROM anon, authenticated;
