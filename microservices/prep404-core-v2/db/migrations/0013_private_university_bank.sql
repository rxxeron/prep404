-- 0013: question bank + exams shaped for PRIVATE UNIVERSITY admission tests (BRACU, NSU, IUB, EWU, AIUB ...).
--
-- Private-university tests differ from the public "unit" exams:
--   * the paper is split into named sections (English Language, Composition, Math, Analytical ...),
--     each with its own marks, negative marking and sometimes its own time limit;
--   * some sections apply only to some programs (drawing -> architecture, bio/chem -> pharmacy);
--   * English sections are passage-based (cloze tests, reading comprehension) and share a word box;
--   * content comes from model-test books and past papers, so each question keeps where it came from.
--
-- Shape of the data:
--   passages ............ shared reading text / cloze text / word box; questions.passage_id points here
--   question_sets ....... a source paper as printed (BRACU Model Test 01, NSU Spring 2024 past paper)
--   question_set_sections / question_set_items ... its sections and numbered questions, in order
--   blueprint_sections .. gains marks / negative / time / optional-for-track, so generated exams match the format
--   exam_sections ....... gains the same, so a published exam carries its own per-section rules
--   content.create_exam_from_set(...) ... turns a question set into a draft exam in one call

SET search_path = content, public;

-- 1. Question kinds used by private-university papers -----------------------------------------
ALTER TABLE questions DROP CONSTRAINT IF EXISTS questions_kind_check;
ALTER TABLE questions ADD CONSTRAINT questions_kind_check
  CHECK (kind IN ('mcq', 'written', 'spatial', 'drawing'));   -- written = composition / essay, drawing = architecture

-- 2. Passages (cloze texts, reading comprehension, shared word boxes) -------------------------
CREATE TABLE passages (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind         text NOT NULL CHECK (kind IN ('cloze', 'reading', 'word_box', 'data_table', 'figure')),
  title        text,
  instructions text,                                   -- "Fill in the blanks with the most suitable word from the box"
  body         text NOT NULL,                          -- Markdown + LaTeX; cloze blanks written as (1) ____
  word_box     text[] NOT NULL DEFAULT '{}',           -- shared choices for cloze sets
  subject_id   smallint REFERENCES subjects(id),
  created_by   uuid NOT NULL,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE TRIGGER passages_touch BEFORE UPDATE ON passages FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
ALTER TABLE questions ADD CONSTRAINT questions_passage_fk FOREIGN KEY (passage_id) REFERENCES passages(id);
ALTER TABLE questions ADD COLUMN passage_position smallint CHECK (passage_position BETWEEN 1 AND 50);   -- blank (3) in the cloze
CREATE INDEX questions_passage ON questions (passage_id, passage_position) WHERE passage_id IS NOT NULL;

-- 3. Where a question came from -------------------------------------------------------------
ALTER TABLE question_sources
  ADD COLUMN source_kind text NOT NULL DEFAULT 'past_paper'
    CHECK (source_kind IN ('past_paper', 'model_test', 'book', 'original')),
  ADD COLUMN session     text CHECK (session IN ('spring', 'summer', 'fall')),   -- private unis admit per semester
  ADD COLUMN question_no smallint CHECK (question_no BETWEEN 1 AND 500);

-- 4. Question sets: a paper exactly as printed ----------------------------------------------
CREATE TABLE question_sets (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code              text NOT NULL UNIQUE CHECK (code ~ '^[a-z0-9][a-z0-9_-]{1,62}$'),   -- 'bracu-mt-01', 'nsu-2024-spring'
  title             text NOT NULL,
  institution_code  text NOT NULL,
  source_kind       text NOT NULL CHECK (source_kind IN ('past_paper', 'model_test', 'book', 'original')),
  exam_year         smallint CHECK (exam_year BETWEEN 1970 AND 2100),
  session           text CHECK (session IN ('spring', 'summer', 'fall')),
  edition           text,                                 -- '7th Edition, June 2025'
  blueprint_code    text REFERENCES blueprints(code),     -- the format this paper follows
  status            text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'ready', 'retired')),
  created_by        uuid NOT NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX question_sets_institution ON question_sets (institution_code, source_kind, exam_year);
CREATE TRIGGER question_sets_touch BEFORE UPDATE ON question_sets FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE TABLE question_set_sections (
  set_id        uuid NOT NULL REFERENCES question_sets(id) ON DELETE CASCADE,
  position      smallint NOT NULL CHECK (position BETWEEN 1 AND 12),
  code          text NOT NULL CHECK (code ~ '^[a-z0-9_]{1,40}$'),   -- 'english_language', 'drawing'
  title         text NOT NULL,                                     -- 'Section A : English Language'
  subject_id    smallint REFERENCES subjects(id),
  PRIMARY KEY (set_id, position),
  UNIQUE (set_id, code)
);
CREATE TABLE question_set_items (
  set_id        uuid NOT NULL REFERENCES question_sets(id) ON DELETE CASCADE,
  position      smallint NOT NULL CHECK (position >= 1),     -- printed question number across the paper
  section_pos   smallint NOT NULL,
  question_id   uuid NOT NULL REFERENCES questions(id),
  PRIMARY KEY (set_id, position),
  UNIQUE (set_id, question_id),
  FOREIGN KEY (set_id, section_pos) REFERENCES question_set_sections(set_id, position)
);
CREATE INDEX question_set_items_question ON question_set_items (question_id);

-- 5. Section rules on formats (blueprints) and on exams ------------------------------------
ALTER TABLE blueprint_sections
  ADD COLUMN title              text,
  ADD COLUMN marks_per_correct  numeric(4,2),                  -- NULL = use the exam default
  ADD COLUMN negative_mark      numeric(4,2) CHECK (negative_mark >= 0),
  ADD COLUMN time_limit_sec     integer CHECK (time_limit_sec BETWEEN 60 AND 18000),
  ADD COLUMN only_for_tracks    text[];                         -- e.g. {'architecture'}; NULL = everyone

ALTER TABLE exam_sections
  ADD COLUMN code               text,
  ADD COLUMN marks_per_correct  numeric(4,2),
  ADD COLUMN negative_mark      numeric(4,2) CHECK (negative_mark >= 0),
  ADD COLUMN time_limit_sec     integer CHECK (time_limit_sec BETWEEN 60 AND 18000),
  ADD COLUMN only_for_tracks    text[];

ALTER TABLE exams ADD COLUMN question_set_id uuid REFERENCES question_sets(id);
CREATE INDEX exams_question_set ON exams (question_set_id) WHERE question_set_id IS NOT NULL;

-- 6. Make an exam from a question set in one step --------------------------------------------
-- Copies the set's sections (with the blueprint's per-section rules when it has them) and its
-- questions, pinned to their approved versions. Returns the new draft exam's id.
-- Fails if any question in the set has no approved version, so learners never see a draft.
CREATE FUNCTION create_exam_from_set(
  p_set_id uuid, p_slug text, p_category_slug text, p_duration_sec integer, p_created_by uuid,
  p_title text DEFAULT NULL
) RETURNS uuid LANGUAGE plpgsql SET search_path = content, public AS $$
DECLARE
  s       question_sets%ROWTYPE;
  exam_id uuid;
  missing integer;
BEGIN
  SELECT * INTO s FROM question_sets WHERE id = p_set_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'question set % not found', p_set_id USING ERRCODE = 'no_data_found';
  END IF;

  SELECT count(*) INTO missing
    FROM question_set_items i JOIN questions q ON q.id = i.question_id
   WHERE i.set_id = p_set_id AND q.approved_version IS NULL;
  IF missing > 0 THEN
    RAISE EXCEPTION '% question(s) in set % are not approved yet', missing, s.code USING ERRCODE = 'check_violation';
  END IF;

  INSERT INTO exams (slug, title, category_slug, institution_code, duration_sec, question_set_id, created_by)
  VALUES (p_slug, coalesce(p_title, s.title), p_category_slug, s.institution_code, p_duration_sec, s.id, p_created_by)
  RETURNING id INTO exam_id;

  INSERT INTO exam_sections (exam_id, position, title, code, marks_per_correct, negative_mark, time_limit_sec, only_for_tracks)
  SELECT exam_id, ss.position, ss.title, ss.code, bs.marks_per_correct, bs.negative_mark, bs.time_limit_sec, bs.only_for_tracks
    FROM question_set_sections ss
    LEFT JOIN blueprint_sections bs ON bs.blueprint_code = s.blueprint_code AND bs.subject_id = ss.subject_id
   WHERE ss.set_id = p_set_id;

  INSERT INTO exam_items (exam_id, position, section_pos, question_id, version)
  SELECT exam_id, i.position, i.section_pos, i.question_id, q.approved_version
    FROM question_set_items i JOIN questions q ON q.id = i.question_id
   WHERE i.set_id = p_set_id;

  RETURN exam_id;
END $$;


-- 7. Subject-wise practice and learner insights -----------------------------------------------
-- assessment: a practice session can now draw from a whole subject
ALTER TABLE assessment.practice_sessions DROP CONSTRAINT IF EXISTS practice_sessions_mode_check;
ALTER TABLE assessment.practice_sessions ADD CONSTRAINT practice_sessions_mode_check CHECK (mode IN ('topic', 'subject', 'vault', 'mixed'));
ALTER TABLE assessment.practice_sessions ADD COLUMN subject_code text;

-- progress: which subject each topic belongs to (filled from question.approved events) so mastery rolls up per subject
CREATE TABLE progress.topic_subjects (
  topic_id      integer PRIMARY KEY,
  subject_code  text NOT NULL
);
CREATE INDEX topic_subjects_subject ON progress.topic_subjects (subject_code);
