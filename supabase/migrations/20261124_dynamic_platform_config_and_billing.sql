-- Dynamic Platform Remote Config, University Theme Metadata, Hiking Roadmap Templates, and Billing Service Schema

-- 1. App Remote Configuration & Dynamic Dashboard Layout / Banners / Feature Flags
CREATE TABLE IF NOT EXISTS public.app_remote_config (
  config_key varchar(80) PRIMARY KEY,
  config_value jsonb NOT NULL,
  description text,
  updated_by_email text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.app_remote_config (config_key, config_value, description) VALUES
  (
    'platform_settings',
    '{"minSupportedVersion": "1.0.0", "latestVersion": "1.0.0", "maintenanceMode": false, "maintenanceMessage": "", "checkoutMode": "sandbox"}'::jsonb,
    'Global mobile client version gate, maintenance mode, and billing checkout mode'
  ),
  (
    'feature_flags',
    '{"enableAiMentor": true, "enable1v1Battle": true, "enablePrintableOmr": true, "enableBkashCheckout": true, "enableNagadCheckout": true, "enableCardCheckout": true, "enableDashboardPromos": true}'::jsonb,
    'Dynamic feature toggles evaluated by Flutter at runtime'
  ),
  (
    'dashboard_layout',
    '{"sections": [{"id": "hero_journey", "enabled": true, "order": 1}, {"id": "promo_banners", "enabled": true, "order": 2}, {"id": "target_universities", "enabled": true, "order": 3}, {"id": "today_live_test", "enabled": true, "order": 4}, {"id": "quick_actions", "enabled": true, "order": 5}, {"id": "section_patterns", "enabled": true, "order": 6}, {"id": "pvp_battle_banner", "enabled": true, "order": 7}], "promotionalBanners": [{"id": "spring_2027_season", "title": "Spring 2027 Admission Season Pass", "subtitle": "Unlock all Private University Model Tests, Bhaiya AI Mentor & Printable OMR Packs", "badge": "SPRING 2027", "actionRoute": "/upgrade", "gradientHex": ["#542747", "#7A3667", "#FF7A36"], "isActive": true}]}'::jsonb,
    'Server-driven dashboard section ordering and promotional banners'
  ),
  (
    'ai_starter_prompts',
    '[{"label": "Physics: Projectile Motion", "prompt": "ভাইয়া, প্রাসের গতিতে সর্বাধিক উচ্চতা ও আনুভূমিক পাল্লার সূত্র দুটি সহজভাবে বুঝিয়ে দাও।"}, {"label": "Higher Math: Differentiation", "prompt": "Explain the chain rule of differentiation with a university admission MCQ shortcut."}, {"label": "Chemistry: pH Calculation", "prompt": "ভাইয়া, দুর্বল এসিডের pH নির্ণয়ের সহজ শর্টকাট টেকনিক কী?"}, {"label": "Admission Strategy", "prompt": "Give me a 30-day high-yield study strategy for BRACU and NSU CSE admission."}]'::jsonb,
    'Dynamic starter prompts displayed in Bhaiya AI Mentor chat'
  )
ON CONFLICT (config_key) DO NOTHING;

-- 2. Dynamic University Theme & UI Metadata Columns
ALTER TABLE public.universities
  ADD COLUMN IF NOT EXISTS theme_gradient_hex text[] NOT NULL DEFAULT ARRAY['#542747', '#7A3667', '#FF7A36'];

ALTER TABLE public.universities
  ADD COLUMN IF NOT EXISTS accent_color_hex varchar(16) NOT NULL DEFAULT '#FF7A36';

ALTER TABLE public.universities
  ADD COLUMN IF NOT EXISTS default_department_label varchar(160) NOT NULL DEFAULT 'Faculty of Engineering & Sciences';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#542747', '#7A3667', '#FF7A36'],
  accent_color_hex = '#FF7A36',
  default_department_label = 'CSE & Data Science (SECS)'
WHERE UPPER(code) IN ('BRACU', 'BRAC');

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#1B365D', '#2C5E9E', '#3B82F6'],
  accent_color_hex = '#3B82F6',
  default_department_label = 'Electrical & Computer Eng (SEPS)'
WHERE UPPER(code) = 'NSU';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#003865', '#1A5F7A', '#FF7A36'],
  accent_color_hex = '#FF7A36',
  default_department_label = 'Science & Technology (FST)'
WHERE UPPER(code) = 'AIUB';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#0D3B2E', '#1B6B52', '#FFD166'],
  accent_color_hex = '#10B981',
  default_department_label = 'Faculty of Engineering (FE)'
WHERE UPPER(code) = 'AUST';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#6B1D2F', '#9E2A2B', '#FF7A36'],
  accent_color_hex = '#FF7A36',
  default_department_label = 'Faculty of Sciences & Engineering'
WHERE UPPER(code) = 'EWU';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#993300', '#CC5500', '#FFD166'],
  accent_color_hex = '#FF7A36',
  default_department_label = 'School of Science & Engineering'
WHERE UPPER(code) = 'UIU';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#1E293B', '#334155', '#3B82F6'],
  accent_color_hex = '#3B82F6',
  default_department_label = 'School of Engineering, Tech & Sciences (SETS)'
WHERE UPPER(code) = 'IUB';

UPDATE public.universities SET
  theme_gradient_hex = ARRAY['#3C2050', '#5E3A7D', '#FF7A36'],
  accent_color_hex = '#FF7A36',
  default_department_label = 'School of Engineering & Architecture'
WHERE UPPER(code) = 'UAP';

-- 3. Server-Driven Hiking Trail Milestone Templates
CREATE TABLE IF NOT EXISTS public.roadmap_milestone_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  university_id uuid REFERENCES public.universities(id) ON DELETE CASCADE,
  track_category varchar(50) NOT NULL DEFAULT 'all',
  node_order smallint NOT NULL,
  node_role varchar(20) NOT NULL DEFAULT 'camp' CHECK (node_role IN ('basecamp', 'camp', 'summit')),
  label varchar(80) NOT NULL,
  subtitle_template varchar(200) NOT NULL, -- supports {university}
  x_percent double precision NOT NULL CHECK (x_percent BETWEEN 0 AND 100),
  y_percent double precision NOT NULL CHECK (y_percent BETWEEN 0 AND 100),
  unlock_condition varchar(240) NOT NULL,
  covered_topics text[] NOT NULL DEFAULT ARRAY[]::text[],
  min_progress_to_unlock smallint NOT NULL DEFAULT 0 CHECK (min_progress_to_unlock BETWEEN 0 AND 100),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_roadmap_milestone_default_order
  ON public.roadmap_milestone_templates (COALESCE(university_id, '00000000-0000-0000-0000-000000000000'::uuid), track_category, node_order);

INSERT INTO public.roadmap_milestone_templates (
  university_id, track_category, node_order, node_role, label, subtitle_template,
  x_percent, y_percent, unlock_condition, covered_topics, min_progress_to_unlock
) VALUES
  (NULL, 'all', 1, 'basecamp', 'Basecamp', 'English Comprehension & Grammar', 15, 82, 'Active — Complete your first foundation drill', ARRAY['Reading Comprehension', 'Sentence Correction', 'Vocabulary & Syntax'], 0),
  (NULL, 'all', 2, 'camp', 'Camp 02', 'Core Mathematics & Functions', 62, 55, 'Unlocks after Basecamp mastery (25%+)', ARRAY['Calculus & Coordinate Geometry', 'Matrices & Determinants', 'Algebra'], 20),
  (NULL, 'all', 3, 'camp', 'Camp 03', '{university} Specialized Sciences Drill', 22, 32, 'Unlocks after Camp 02 mastery (50%+)', ARRAY['Physics Fundamentals', 'Analytical Reasoning', 'High-Yield Syllabus Topics'], 45),
  (NULL, 'all', 4, 'camp', 'Camp 04', 'Time Pressure & Section Conquest', 70, 18, 'Unlocks after Camp 03 mastery (75%+)', ARRAY['Negative Marking Management', 'Rapid Speed Techniques'], 70),
  (NULL, 'all', 5, 'summit', 'The Summit', '{university} Full Model Test Mastery', 50, 5, 'Unlocks after conquering all checkpoint camps (90%+)', ARRAY['Full-Length Exam Hall Simulation', 'Merit List Rank Qualification'], 90)
ON CONFLICT DO NOTHING;

-- 4. Dynamic Subscription Plans, User Subscriptions & Payment Transactions
CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug varchar(50) UNIQUE NOT NULL,
  tier varchar(30) NOT NULL CHECK (tier IN ('free', 'pro', 'elite')),
  name varchar(120) NOT NULL,
  tagline varchar(240) NOT NULL DEFAULT '',
  price_bdt int NOT NULL CHECK (price_bdt >= 0),
  original_price_bdt int,
  billing_period varchar(30) NOT NULL CHECK (billing_period IN ('forever', 'monthly', 'season')),
  duration_days int NOT NULL DEFAULT 30 CHECK (duration_days >= 0),
  badge_text varchar(60),
  features jsonb NOT NULL DEFAULT '[]'::jsonb,
  entitlements jsonb NOT NULL DEFAULT '{}'::jsonb,
  sort_order int NOT NULL DEFAULT 100,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.subscription_plans (
  slug, tier, name, tagline, price_bdt, original_price_bdt, billing_period, duration_days, badge_text, features, entitlements, sort_order
) VALUES
  (
    'free', 'free', 'Free Starter Plan', 'Essential daily practice and community leaderboards',
    0, NULL, 'forever', 0, 'STARTER',
    '["1 Daily Live Exam Attempt / Day", "Basic Question Bank Access", "Public Campus Leaderboards", "3 Bhaiya AI Doubts / Day"]'::jsonb,
    '{"unlimitedExams": false, "unlimitedAiMentor": false, "printableOmrPacks": false, "fullMistakeVault": false}'::jsonb,
    10
  ),
  (
    'pro_monthly', 'pro', 'Prep404 Pro Monthly', 'Full access to all private university model tests & Mistake Vault',
    499, 799, 'monthly', 30, 'POPULAR',
    '["Unlimited Model Tests & Past Papers", "FSRS-5 Spaced Repetition Mistake Vault", "50 Bhaiya AI Mentor Queries / Day", "Printable PDF OMR Practice Packs", "Detailed Section & Pacing Analytics"]'::jsonb,
    '{"unlimitedExams": true, "unlimitedAiMentor": true, "printableOmrPacks": true, "fullMistakeVault": true}'::jsonb,
    20
  ),
  (
    'pro_season', 'pro', 'Prep404 Pro Season Pass', 'Complete coverage through the entire admission season',
    1499, 2499, 'season', 180, 'BEST VALUE',
    '["Everything in Pro Monthly for 6 Months", "All 8 Private University Full Simulation Packs", "Unlimited Printable QR OMR Sheets", "Priority Mistake Vault & Weak Topic Drills", "Save 38% vs Monthly Billing"]'::jsonb,
    '{"unlimitedExams": true, "unlimitedAiMentor": true, "printableOmrPacks": true, "fullMistakeVault": true}'::jsonb,
    30
  ),
  (
    'elite_monthly', 'elite', 'Prep404 Elite Monthly', 'Maximum AI mentorship, custom roadmaps, and priority faculty support',
    899, 1299, 'monthly', 30, 'ELITE',
    '["Everything in Pro Monthly", "Unlimited Bhaiya AI Mentor & Step-by-Step Hints", "10/15/30/60-Day Adaptive Sprint Roadmaps", "Priority Faculty Question Report Verdicts", "1v1 Ranked Battle Arena Priority Queue"]'::jsonb,
    '{"unlimitedExams": true, "unlimitedAiMentor": true, "printableOmrPacks": true, "fullMistakeVault": true, "prioritySupport": true}'::jsonb,
    40
  ),
  (
    'elite_season', 'elite', 'Prep404 Elite Season Pass', 'Ultimate all-inclusive admission guarantee pass for the full cycle',
    2499, 3999, 'season', 180, 'ULTIMATE',
    '["Everything in Elite Monthly for 6 Months", "Unlimited AI Doubt Solving & Custom Variant Drills", "All University Admission Track Roadmaps Unlocked", "VIP Learner Support & Exam Script Dossier", "Save 44% for the Entire Admission Cycle"]'::jsonb,
    '{"unlimitedExams": true, "unlimitedAiMentor": true, "printableOmrPacks": true, "fullMistakeVault": true, "prioritySupport": true}'::jsonb,
    50
  )
ON CONFLICT (slug) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.user_subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  plan_slug varchar(50) NOT NULL REFERENCES public.subscription_plans(slug) ON UPDATE CASCADE,
  status varchar(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'cancelled', 'expired', 'pending')),
  payment_method varchar(30) NOT NULL DEFAULT 'bKash',
  amount_paid_bdt int NOT NULL DEFAULT 0,
  started_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  cancelled_at timestamptz,
  auto_renew boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_user_subscriptions_user_status
  ON public.user_subscriptions (user_id, status, created_at DESC);

CREATE TABLE IF NOT EXISTS public.payment_transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  invoice_number varchar(40) UNIQUE NOT NULL,
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  subscription_id uuid REFERENCES public.user_subscriptions(id) ON DELETE SET NULL,
  plan_slug varchar(50) NOT NULL REFERENCES public.subscription_plans(slug) ON UPDATE CASCADE,
  amount_bdt int NOT NULL CHECK (amount_bdt >= 0),
  payment_method varchar(30) NOT NULL CHECK (payment_method IN ('bKash', 'Nagad', 'Card', 'Free')),
  payer_account varchar(40),
  provider_trx_id varchar(80),
  status varchar(24) NOT NULL DEFAULT 'verified' CHECK (status IN ('pending', 'verified', 'failed', 'refunded')),
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payment_transactions_user
  ON public.payment_transactions (user_id, created_at DESC);

-- 5. Row-Level Security & Least-Privilege API Grants
ALTER TABLE public.app_remote_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.roadmap_milestone_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_transactions ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.app_remote_config, public.roadmap_milestone_templates, public.subscription_plans, public.user_subscriptions, public.payment_transactions FROM PUBLIC;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'prep404_api_role') THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON
      public.app_remote_config,
      public.roadmap_milestone_templates,
      public.subscription_plans,
      public.user_subscriptions,
      public.payment_transactions
    TO prep404_api_role;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    GRANT SELECT ON public.app_remote_config, public.roadmap_milestone_templates, public.subscription_plans TO anon;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    GRANT SELECT ON public.app_remote_config, public.roadmap_milestone_templates, public.subscription_plans TO authenticated;
    GRANT SELECT ON public.user_subscriptions, public.payment_transactions TO authenticated;
  END IF;
END $$;

DROP POLICY IF EXISTS "Remote config readable by all" ON public.app_remote_config;
CREATE POLICY "Remote config readable by all"
  ON public.app_remote_config FOR SELECT USING (true);

DROP POLICY IF EXISTS "Active roadmap templates readable by all" ON public.roadmap_milestone_templates;
CREATE POLICY "Active roadmap templates readable by all"
  ON public.roadmap_milestone_templates FOR SELECT USING (is_active = true);

DROP POLICY IF EXISTS "Active subscription plans readable by all" ON public.subscription_plans;
CREATE POLICY "Active subscription plans readable by all"
  ON public.subscription_plans FOR SELECT USING (is_active = true);

DROP POLICY IF EXISTS "Users can view own subscriptions" ON public.user_subscriptions;
CREATE POLICY "Users can view own subscriptions"
  ON public.user_subscriptions FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view own payment transactions" ON public.payment_transactions;
CREATE POLICY "Users can view own payment transactions"
  ON public.payment_transactions FOR SELECT USING (auth.uid() = user_id);
