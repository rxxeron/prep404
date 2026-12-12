-- Access Pass applications from the landing site (prep404.com/access-pass).
-- The public form inserts with the anon key; nobody but service_role can read.
-- Never asks about income: eligibility is confirmed by the partner school/madrasa/NGO.

create table if not exists public.access_pass_applications (
  id            uuid primary key default gen_random_uuid(),
  created_at    timestamptz not null default now(),
  full_name     text not null check (char_length(full_name) between 2 and 120),
  institution   text not null check (char_length(institution) between 2 and 160),
  partner_code  text check (partner_code is null or char_length(partner_code) <= 40),
  phone         text not null check (phone ~ '^01[3-9][0-9]{8}$'),
  note          text check (note is null or char_length(note) <= 500),
  consent       boolean not null check (consent),
  lang          text not null default 'en' check (lang in ('en', 'bn')),
  status        text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  reviewed_at   timestamptz,
  reviewed_by   uuid
);

create index if not exists access_pass_applications_status_idx
  on public.access_pass_applications (status, created_at desc);

alter table public.access_pass_applications enable row level security;

-- Table-level grants: anon may only INSERT the public columns. No select/update/delete.
revoke all on public.access_pass_applications from anon, authenticated;
grant insert (full_name, institution, partner_code, phone, note, consent, lang)
  on public.access_pass_applications to anon, authenticated;

drop policy if exists "access_pass_insert_public" on public.access_pass_applications;
create policy "access_pass_insert_public"
  on public.access_pass_applications
  for insert
  to anon, authenticated
  with check (status = 'pending' and reviewed_at is null and reviewed_by is null);
