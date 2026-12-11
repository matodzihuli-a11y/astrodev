create table if not exists public.funding_opportunities (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  provider text not null,
  qualification_levels text,
  application_opens date,
  application_closes date,
  source_url text not null,
  application_url text,
  status text not null default 'closed'
    check (status in ('open', 'closed', 'unknown')),
  last_verified date,
  is_active boolean not null default true
);

alter table public.funding_opportunities enable row level security;

drop policy if exists "Public can read active funding opportunities"
  on public.funding_opportunities;

create policy "Public can read active funding opportunities"
  on public.funding_opportunities
  for select
  to anon, authenticated
  using (is_active = true);

insert into public.funding_opportunities
  (name, provider, qualification_levels, application_opens, application_closes,
   source_url, application_url, status, last_verified, is_active)
select
  'NSFAS funding application - 2027 academic year',
  'National Student Financial Aid Scheme',
  'University and public TVET students',
  date '2026-09-18',
  date '2026-10-31',
  'https://www.nsfas.org.za/content/how-to-apply.html',
  'https://my.nsfas.org.za/',
  'closed',
  date '2026-12-09',
  true
where not exists (
  select 1
  from public.funding_opportunities
  where name = 'NSFAS funding application - 2027 academic year'
);

create table if not exists public.application_dates (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid references public.institutions(id) on delete cascade,
  name text not null,
  academic_year integer,
  opens date,
  closes date,
  status text not null default 'unknown'
    check (status in ('open', 'closed', 'unknown')),
  source_url text,
  last_verified date,
  is_active boolean not null default true
);

alter table public.application_dates enable row level security;

drop policy if exists "Public can read active application dates"
  on public.application_dates;

create policy "Public can read active application dates"
  on public.application_dates
  for select
  to anon, authenticated
  using (is_active = true);

insert into public.application_dates
  (name, academic_year, opens, closes, status, source_url, last_verified, is_active)
select
  'NSFAS applications',
  2027,
  date '2026-09-18',
  date '2026-10-31',
  'closed',
  'https://www.nsfas.org.za/content/how-to-apply.html',
  date '2026-12-09',
  true
where not exists (
  select 1
  from public.application_dates
  where name = 'NSFAS applications'
);
