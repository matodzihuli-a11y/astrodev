alter table public.application_dates
  add column if not exists review_status text not null default 'pending'
    check (review_status in ('pending', 'approved', 'rejected')),
  add column if not exists discovery_method text,
  add column if not exists source_domain text,
  add column if not exists discovered_at timestamptz not null default now();

create table if not exists public.application_date_discovery_jobs (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid references public.institutions(id) on delete cascade,
  institution_name text not null,
  source_url text not null,
  page_title text,
  run_id text,
  discovery_date date not null default current_date,
  status text not null default 'queued'
    check (status in ('queued', 'completed', 'failed')),
  result_count integer not null default 0,
  attempts integer not null default 0,
  last_error text,
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  unique (institution_id, source_url, discovery_date)
);

create index if not exists idx_application_dates_review
  on public.application_dates(review_status, is_active, closes);
create index if not exists idx_application_date_jobs_status
  on public.application_date_discovery_jobs(status, attempts, created_at);

alter table public.application_date_discovery_jobs enable row level security;

update public.application_dates
set review_status = 'approved'
where name = 'NSFAS applications'
  and review_status = 'pending';

drop policy if exists "Public can read active application dates" on public.application_dates;
drop policy if exists "Public reads approved active application dates" on public.application_dates;
create policy "Public reads approved active application dates"
  on public.application_dates for select
  to anon, authenticated
  using (is_active = true and review_status = 'approved');

drop policy if exists "Admins manage application dates" on public.application_dates;
create policy "Admins manage application dates"
  on public.application_dates for all
  to authenticated
  using (public.is_app_admin())
  with check (public.is_app_admin());

drop policy if exists "Admins manage application date discovery jobs" on public.application_date_discovery_jobs;
create policy "Admins manage application date discovery jobs"
  on public.application_date_discovery_jobs for all
  to authenticated
  using (public.is_app_admin())
  with check (public.is_app_admin());

grant select on table public.application_dates to anon, authenticated;
grant select, insert, update, delete on table public.application_dates to authenticated;
grant select, insert, update, delete on table public.application_date_discovery_jobs to authenticated;
