-- Peer community: study circles, weekly leaderboards, 1v1 challenges between circle-mates.
CREATE TABLE IF NOT EXISTS public.study_circles (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug        text NOT NULL UNIQUE,
  name        text NOT NULL,
  name_bn     text,
  track       text NOT NULL CHECK (track IN ('engineering','medical','du_science','du_business','du_arts','private_university','hsc')),
  level_band  text NOT NULL CHECK (level_band IN ('foundation','core','advanced')),
  description text NOT NULL DEFAULT '',
  is_active   boolean NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.study_circle_members (
  circle_id uuid NOT NULL REFERENCES public.study_circles(id) ON DELETE CASCADE,
  user_id   uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  joined_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (circle_id, user_id)
);
CREATE INDEX IF NOT EXISTS study_circle_members_user_idx ON public.study_circle_members (user_id);

CREATE TABLE IF NOT EXISTS public.peer_challenges (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  circle_id    uuid NOT NULL REFERENCES public.study_circles(id) ON DELETE CASCADE,
  from_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  to_user_id   uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  room_code    text NOT NULL,                     -- private room on battle-service
  status       text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','declined')),
  expires_at   timestamptz NOT NULL DEFAULT now() + interval '85 seconds', -- live: battle room closes at 90 s
  responded_at timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now(),
  CHECK (from_user_id <> to_user_id)
);
CREATE INDEX IF NOT EXISTS peer_challenges_to_idx ON public.peer_challenges (to_user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS peer_challenges_from_idx ON public.peer_challenges (from_user_id, created_at DESC);

-- Service-only access.
ALTER TABLE public.study_circles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.study_circle_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.peer_challenges ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.study_circles, public.study_circle_members, public.peer_challenges FROM anon, authenticated;

-- Starter circles (one per track x band for the main tracks).
INSERT INTO public.study_circles (slug, name, name_bn, track, level_band, description) VALUES
  ('engineering-foundation', 'Engineering · Foundation', 'ইঞ্জিনিয়ারিং · ভিত্তি', 'engineering', 'foundation', 'Building the basics for BUET, CUET, KUET, RUET'),
  ('engineering-core',       'Engineering · Core',       'ইঞ্জিনিয়ারিং · মূল',   'engineering', 'core',       'Steady practice for engineering admission'),
  ('engineering-advanced',   'Engineering · Advanced',   'ইঞ্জিনিয়ারিং · অ্যাডভান্সড', 'engineering', 'advanced', 'Top-rank push for BUET'),
  ('medical-foundation',     'Medical · Foundation',     'মেডিকেল · ভিত্তি',      'medical', 'foundation', 'Biology and chemistry basics for MBBS'),
  ('medical-core',           'Medical · Core',           'মেডিকেল · মূল',         'medical', 'core', 'Daily MCQ rhythm for medical admission'),
  ('medical-advanced',       'Medical · Advanced',       'মেডিকেল · অ্যাডভান্সড',  'medical', 'advanced', 'Top-merit medical prep'),
  ('du-science-core',        'DU Science (A unit) · Core','ঢাবি বিজ্ঞান · মূল',   'du_science', 'core', 'Dhaka University science unit'),
  ('du-business-core',       'DU Business (C unit) · Core','ঢাবি ব্যবসা · মূল',  'du_business', 'core', 'Dhaka University business unit'),
  ('hsc-core',               'HSC Board Prep · Core',    'এইচএসসি · মূল',          'hsc', 'core', 'HSC syllabus practice for all groups')
ON CONFLICT (slug) DO NOTHING;
