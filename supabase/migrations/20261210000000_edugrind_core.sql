create extension if not exists pgcrypto;

create table public.institutions (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  institution_type text not null check (institution_type in ('university', 'tvet_college', 'other')),
  website text,
  description text,
  logo_url text,
  province text,
  status text not null default 'active' check (status in ('active', 'inactive')),
  created_at timestamptz not null default now()
);

create table public.campuses (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  name text not null,
  address text,
  province text
);

create table public.faculties (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  name text not null,
  description text
);

create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  subject_code text unique,
  subject_category text,
  created_at timestamptz not null default now()
);

create table public.programmes (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id),
  faculty_id uuid references public.faculties(id),
  name text not null,
  qualification_type text,
  nqf_level integer,
  duration_years numeric(3,1),
  description text,
  minimum_aps numeric(8,2),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.programme_subject_requirements (
  id uuid primary key default gen_random_uuid(),
  programme_id uuid not null references public.programmes(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  minimum_percentage numeric(5,2) check (minimum_percentage between 0 and 100),
  requirement_type text not null default 'required'
    check (requirement_type in ('required', 'alternative', 'recommended')),
  notes text
);

create table public.scoring_methodologies (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id),
  name text not null,
  academic_year integer not null,
  version integer not null default 1,
  status text not null default 'draft'
    check (status in ('draft', 'verified', 'published', 'archived')),
  selection_method text not null default 'all'
    check (selection_method in ('all', 'best_n')),
  subjects_to_count integer check (subjects_to_count is null or subjects_to_count > 0),
  configuration jsonb not null default '{}'::jsonb,
  effective_from date,
  effective_to date,
  created_at timestamptz not null default now(),
  unique (institution_id, academic_year, version)
);

create table public.aps_score_bands (
  id uuid primary key default gen_random_uuid(),
  methodology_id uuid not null references public.scoring_methodologies(id) on delete cascade,
  subject_id uuid references public.subjects(id),
  minimum_percentage numeric(5,2) not null check (minimum_percentage >= 0),
  maximum_percentage numeric(5,2) not null check (maximum_percentage <= 100),
  points numeric(6,2) not null check (points >= 0),
  check (minimum_percentage <= maximum_percentage)
);

create index idx_aps_bands_methodology on public.aps_score_bands(methodology_id);

create table public.methodology_subject_rules (
  id uuid primary key default gen_random_uuid(),
  methodology_id uuid not null references public.scoring_methodologies(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  treatment text not null check (treatment in ('include', 'exclude', 'required')),
  priority integer not null default 0,
  weight numeric(6,3) not null default 1,
  configuration jsonb not null default '{}'::jsonb,
  unique (methodology_id, subject_id)
);

create table public.programme_methodology_assignments (
  id uuid primary key default gen_random_uuid(),
  programme_id uuid not null references public.programmes(id) on delete cascade,
  methodology_id uuid not null references public.scoring_methodologies(id),
  academic_year integer not null,
  overrides jsonb not null default '{}'::jsonb,
  unique (programme_id, academic_year)
);

create table public.methodology_conditions (
  id uuid primary key default gen_random_uuid(),
  methodology_id uuid not null references public.scoring_methodologies(id) on delete cascade,
  rule_type text not null,
  configuration jsonb not null,
  description text
);

create table public.student_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  first_name text,
  last_name text,
  created_at timestamptz not null default now()
);

create table public.student_results (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  percentage numeric(5,2) not null check (percentage between 0 and 100),
  academic_year integer,
  created_at timestamptz not null default now(),
  unique (student_id, subject_id, academic_year)
);

create table public.aps_calculations (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.student_profiles(id),
  programme_id uuid not null references public.programmes(id),
  methodology_id uuid not null references public.scoring_methodologies(id),
  methodology_version integer not null,
  academic_year integer not null,
  aps_score numeric(8,2),
  eligible boolean,
  input_snapshot jsonb not null,
  result_snapshot jsonb not null,
  created_at timestamptz not null default now()
);

create table public.aps_calculation_items (
  id uuid primary key default gen_random_uuid(),
  calculation_id uuid not null references public.aps_calculations(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  percentage numeric(5,2) not null,
  points numeric(8,2),
  included boolean not null,
  exclusion_reason text
);

create table public.institution_documents (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  document_name text not null,
  document_type text,
  storage_path text not null,
  academic_year integer,
  uploaded_at timestamptz not null default now()
);

create table public.methodology_sources (
  id uuid primary key default gen_random_uuid(),
  methodology_id uuid not null references public.scoring_methodologies(id) on delete cascade,
  document_id uuid references public.institution_documents(id),
  source_url text,
  page_reference text,
  verified_at timestamptz,
  verified_by uuid references auth.users(id)
);

create table public.methodology_audit_logs (
  id uuid primary key default gen_random_uuid(),
  methodology_id uuid not null references public.scoring_methodologies(id),
  action text not null,
  changed_by uuid references auth.users(id),
  change_details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table public.app_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_app_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.app_admins
    where user_id = auth.uid()
  );
$$;

create index idx_institutions_type on public.institutions(institution_type);
create index idx_programmes_institution on public.programmes(institution_id);
create index idx_methodologies_institution_year on public.scoring_methodologies(institution_id, academic_year);
create index idx_student_results_student on public.student_results(student_id);
create index idx_calculations_student on public.aps_calculations(student_id);

alter table public.institutions enable row level security;
alter table public.campuses enable row level security;
alter table public.faculties enable row level security;
alter table public.subjects enable row level security;
alter table public.programmes enable row level security;
alter table public.programme_subject_requirements enable row level security;
alter table public.scoring_methodologies enable row level security;
alter table public.aps_score_bands enable row level security;
alter table public.methodology_subject_rules enable row level security;
alter table public.programme_methodology_assignments enable row level security;
alter table public.methodology_conditions enable row level security;
alter table public.student_profiles enable row level security;
alter table public.student_results enable row level security;
alter table public.aps_calculations enable row level security;
alter table public.aps_calculation_items enable row level security;
alter table public.institution_documents enable row level security;
alter table public.methodology_sources enable row level security;
alter table public.methodology_audit_logs enable row level security;
alter table public.app_admins enable row level security;

create policy "Public can read active institutions"
on public.institutions for select to anon, authenticated
using (status = 'active');

create policy "Public can read institution campuses"
on public.campuses for select to anon, authenticated
using (exists (
  select 1 from public.institutions i
  where i.id = campuses.institution_id and i.status = 'active'
));

create policy "Public can read faculties"
on public.faculties for select to anon, authenticated
using (exists (
  select 1 from public.institutions i
  where i.id = faculties.institution_id and i.status = 'active'
));

create policy "Public can read subjects"
on public.subjects for select to anon, authenticated
using (true);

create policy "Public can read active programmes"
on public.programmes for select to anon, authenticated
using (is_active = true);

create policy "Public can read programme requirements"
on public.programme_subject_requirements for select to anon, authenticated
using (exists (
  select 1 from public.programmes p
  where p.id = programme_subject_requirements.programme_id and p.is_active = true
));

create policy "Public can read published methodologies"
on public.scoring_methodologies for select to anon, authenticated
using (status = 'published');

create policy "Public can read published methodology bands"
on public.aps_score_bands for select to anon, authenticated
using (exists (
  select 1 from public.scoring_methodologies m
  where m.id = aps_score_bands.methodology_id and m.status = 'published'
));

create policy "Public can read published methodology rules"
on public.methodology_subject_rules for select to anon, authenticated
using (exists (
  select 1 from public.scoring_methodologies m
  where m.id = methodology_subject_rules.methodology_id and m.status = 'published'
));

create policy "Public can read programme methodology assignments"
on public.programme_methodology_assignments for select to anon, authenticated
using (exists (
  select 1 from public.programmes p
  where p.id = programme_methodology_assignments.programme_id and p.is_active = true
));

create policy "Public can read published methodology conditions"
on public.methodology_conditions for select to anon, authenticated
using (exists (
  select 1 from public.scoring_methodologies m
  where m.id = methodology_conditions.methodology_id and m.status = 'published'
));

create policy "Students read own profile"
on public.student_profiles for select to authenticated
using (user_id = auth.uid());

create policy "Students insert own profile"
on public.student_profiles for insert to authenticated
with check (user_id = auth.uid());

create policy "Students update own profile"
on public.student_profiles for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "Students manage own results"
on public.student_results for all to authenticated
using (exists (
  select 1 from public.student_profiles p
  where p.id = student_results.student_id and p.user_id = auth.uid()
))
with check (exists (
  select 1 from public.student_profiles p
  where p.id = student_results.student_id and p.user_id = auth.uid()
));

create policy "Students read own calculations"
on public.aps_calculations for select to authenticated
using (exists (
  select 1 from public.student_profiles p
  where p.id = aps_calculations.student_id and p.user_id = auth.uid()
));

create policy "Students read own calculation items"
on public.aps_calculation_items for select to authenticated
using (exists (
  select 1
  from public.aps_calculations c
  join public.student_profiles p on p.id = c.student_id
  where c.id = aps_calculation_items.calculation_id and p.user_id = auth.uid()
));

create policy "Admins manage institution data"
on public.institutions for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage campuses"
on public.campuses for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage faculties"
on public.faculties for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage programmes"
on public.programmes for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage subjects"
on public.subjects for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage programme requirements"
on public.programme_subject_requirements for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage methodologies"
on public.scoring_methodologies for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage scoring bands"
on public.aps_score_bands for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage subject rules"
on public.methodology_subject_rules for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage assignments"
on public.programme_methodology_assignments for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage methodology conditions"
on public.methodology_conditions for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage institution documents"
on public.institution_documents for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins manage methodology sources"
on public.methodology_sources for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create policy "Admins read audit logs"
on public.methodology_audit_logs for select to authenticated
using (public.is_app_admin());

create policy "Admins manage app admins"
on public.app_admins for all to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());

create or replace function public.validate_methodology_bands()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if exists (
    select 1
    from public.aps_score_bands b
    where b.methodology_id = coalesce(new.methodology_id, old.methodology_id)
      and b.id <> coalesce(new.id, '00000000-0000-0000-0000-000000000000')
      and b.subject_id is not distinct from new.subject_id
      and b.minimum_percentage < new.maximum_percentage
      and b.maximum_percentage > new.minimum_percentage
  ) then
    raise exception 'Overlapping APS score bands';
  end if;
  return new;
end;
$$;

create trigger validate_aps_score_band
before insert or update on public.aps_score_bands
for each row execute function public.validate_methodology_bands();
