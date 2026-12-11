create table if not exists public.qualifications (
  id uuid primary key default gen_random_uuid(),
  saqa_id text unique,
  name text not null,
  qualification_type text,
  field_of_study text,
  nqf_level integer,
  nqf_level_label text,
  minimum_credits integer,
  duration_years numeric(3,1),
  minimum_aps numeric(8,2),
  saqa_status text not null default 'active',
  registration_start date,
  registration_end date,
  saqa_url text,
  source_url text,
  is_active boolean not null default true,
  last_synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.qualifications
  add column if not exists field_of_study text;

create table if not exists public.institution_qualification_offerings (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  qualification_id uuid not null references public.qualifications(id) on delete cascade,
  campus_id uuid references public.campuses(id) on delete set null,
  source_url text,
  first_seen_at timestamptz not null default now(),
  last_verified_at timestamptz,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (institution_id, qualification_id, campus_id)
);

create table if not exists public.qualification_sync_runs (
  id uuid primary key default gen_random_uuid(),
  source text not null default 'SAQA',
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  status text not null default 'running'
    check (status in ('running', 'succeeded', 'failed')),
  qualifications_seen integer not null default 0,
  qualifications_added integer not null default 0,
  qualifications_removed integer not null default 0,
  offerings_seen integer,
  offerings_removed integer,
  error_message text
);

alter table public.programmes add column if not exists source_url text;
alter table public.student_shortlists add column if not exists qualification_id uuid references public.qualifications(id) on delete set null;
alter table public.student_shortlists alter column programme_id drop not null;
create unique index if not exists uq_student_shortlists_user_qualification
  on public.student_shortlists(user_id, qualification_id)
  where qualification_id is not null;

insert into public.qualifications (
  saqa_id, name, qualification_type, nqf_level, duration_years, minimum_aps,
  source_url, is_active, last_synced_at
)
select
  nullif(concat('legacy-', md5(concat(p.id::text))), ''),
  p.name,
  p.qualification_type,
  p.nqf_level,
  p.duration_years,
  p.minimum_aps,
  p.source_url,
  p.is_active,
  now()
from public.programmes p
where p.is_active = true
on conflict (saqa_id) do update set
  name = excluded.name,
  qualification_type = excluded.qualification_type,
  nqf_level = excluded.nqf_level,
  duration_years = excluded.duration_years,
  minimum_aps = excluded.minimum_aps,
  source_url = excluded.source_url,
  updated_at = now();

insert into public.institution_qualification_offerings (
  institution_id, qualification_id, source_url, last_verified_at
)
select
  p.institution_id,
  q.id,
  p.source_url,
  now()
from public.programmes p
join public.qualifications q
  on q.name = p.name
 and coalesce(q.qualification_type, '') = coalesce(p.qualification_type, '')
where p.is_active = true
on conflict (institution_id, qualification_id, campus_id) do update set
  is_active = true,
  source_url = excluded.source_url,
  last_verified_at = excluded.last_verified_at,
  updated_at = now();

create index if not exists idx_qualifications_active_name
  on public.qualifications(is_active, name);
create index if not exists idx_offerings_qualification_active
  on public.institution_qualification_offerings(qualification_id, is_active);
create index if not exists idx_offerings_institution_active
  on public.institution_qualification_offerings(institution_id, is_active);

alter table public.qualifications enable row level security;
alter table public.institution_qualification_offerings enable row level security;
alter table public.qualification_sync_runs enable row level security;

drop policy if exists "Public can read active qualifications" on public.qualifications;
create policy "Public can read active qualifications"
  on public.qualifications for select to anon, authenticated
  using (is_active = true);

drop policy if exists "Public can read active qualification offerings" on public.institution_qualification_offerings;
create policy "Public can read active qualification offerings"
  on public.institution_qualification_offerings for select to anon, authenticated
  using (is_active = true);

