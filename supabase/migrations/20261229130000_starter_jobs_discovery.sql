create table if not exists public.starter_jobs (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  company text not null,
  location text,
  country text not null default 'South Africa',
  is_remote boolean not null default false,
  remote_scope text,
  job_type text not null,
  experience_text text not null,
  description text,
  requirements text,
  application_url text,
  source_url text not null,
  source_domain text,
  closing_date date not null,
  salary_text text,
  review_status text not null default 'pending'
    check (review_status in ('pending', 'approved', 'rejected')),
  is_active boolean not null default true,
  discovered_at timestamptz not null default now(),
  last_verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (source_url, title, company)
);

create table if not exists public.jobs_discovery_jobs (
  id uuid primary key default gen_random_uuid(),
  run_id text not null unique,
  source_url text not null,
  page_title text,
  discovery_date date not null default current_date,
  status text not null default 'queued'
    check (status in ('queued', 'completed', 'failed')),
  attempts integer not null default 0,
  result_count integer not null default 0,
  last_error text,
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  unique (source_url, discovery_date)
);

create index if not exists idx_starter_jobs_public
  on public.starter_jobs(closing_date, review_status, is_active);
create index if not exists idx_starter_jobs_search
  on public.starter_jobs using gin (
    to_tsvector('english', coalesce(title, '') || ' ' || coalesce(company, '') || ' ' || coalesce(job_type, ''))
  );
create index if not exists idx_jobs_discovery_jobs_pending
  on public.jobs_discovery_jobs(status, attempts, created_at);

alter table public.starter_jobs enable row level security;
alter table public.jobs_discovery_jobs enable row level security;

drop policy if exists "Public can read approved starter jobs" on public.starter_jobs;
create policy "Public can read approved starter jobs"
  on public.starter_jobs for select to anon, authenticated
  using (
    review_status = 'approved'
    and is_active = true
    and closing_date > current_date
  );

drop policy if exists "Admins manage starter jobs" on public.starter_jobs;
create policy "Admins manage starter jobs"
  on public.starter_jobs for all to authenticated
  using (public.is_app_admin())
  with check (public.is_app_admin());

drop policy if exists "Admins read jobs discovery jobs" on public.jobs_discovery_jobs;
create policy "Admins read jobs discovery jobs"
  on public.jobs_discovery_jobs for select to authenticated
  using (public.is_app_admin());

grant select on table public.starter_jobs to anon, authenticated;
grant select, insert, update, delete on table public.starter_jobs to authenticated;
grant select on table public.jobs_discovery_jobs to authenticated;
grant select, insert, update, delete on table public.starter_jobs to service_role;
grant select, insert, update, delete on table public.jobs_discovery_jobs to service_role;
