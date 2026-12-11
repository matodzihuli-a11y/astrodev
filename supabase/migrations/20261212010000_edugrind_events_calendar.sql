create table if not exists public.events_calendar (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid references public.institutions(id) on delete set null,
  institution_name text not null,
  institution_type text not null
    check (institution_type in ('university', 'tvet_college')),
  event_type text not null
    check (event_type in ('Open Day', 'Application close', 'Orientation', 'Holidays')),
  title text not null,
  description text,
  start_date date not null,
  end_date date not null,
  academic_year integer,
  source_url text,
  is_verified boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_date >= start_date)
);

create index if not exists idx_events_calendar_dates
  on public.events_calendar(start_date, end_date);
create index if not exists idx_events_calendar_filters
  on public.events_calendar(institution_type, event_type, is_active);

alter table public.events_calendar enable row level security;

drop policy if exists "Public can read active calendar events"
  on public.events_calendar;

create policy "Public can read active calendar events"
  on public.events_calendar
  for select
  to anon, authenticated
  using (is_active = true);

insert into public.events_calendar
  (institution_name, institution_type, event_type, title, description,
   start_date, end_date, academic_year, source_url, is_verified)
values
  ('University of Cape Town', 'university', 'Application close',
   'UCT 2027 undergraduate applications close',
   'Deadline for 2027 undergraduate applications. Confirm programme-specific dates on the official UCT site.',
   '2026-07-31', '2026-07-31', 2027,
   'https://uct.ac.za/admissions/undergraduate-admissions', false),
  ('University of the Witwatersrand', 'university', 'Application close',
   'Wits 2027 undergraduate applications close',
   'Deadline for 2027 undergraduate applications. Confirm programme and quota details with Wits.',
   '2026-09-30', '2026-09-30', 2027,
   'https://www.wits.ac.za/applications/', false),
  ('University of Johannesburg', 'university', 'Application close',
   'UJ 2027 undergraduate applications close',
   'Deadline for 2027 undergraduate applications. Some programmes may close earlier.',
   '2026-10-31', '2026-10-31', 2027,
   'https://www.uj.ac.za/admission-aid/', false),
  ('University of Pretoria', 'university', 'Application close',
   'UP 2027 undergraduate applications close',
   'Deadline for 2027 undergraduate applications. Check faculty-specific closing dates before applying.',
   '2026-09-30', '2026-09-30', 2027,
   'https://www.up.ac.za/admission-and-registration', false),
  ('Stellenbosch University', 'university', 'Application close',
   'Stellenbosch 2027 undergraduate applications close',
   'Deadline for 2027 undergraduate applications. Programme-specific dates may differ.',
   '2026-07-31', '2026-07-31', 2027,
   'https://www.sun.ac.za/english/maties/undergraduate', false),
  ('University of South Africa', 'university', 'Application close',
   'Unisa 2027 applications close',
   'Applications for undergraduate qualifications for the 2027 academic year. Confirm the final closing date with Unisa.',
   '2026-10-31', '2026-10-31', 2027,
   'https://www.unisa.ac.za/sites/corporate/default/Apply-for-admission', false),
  ('University of Cape Town', 'university', 'Open Day',
   'UCT Open Day',
   'Explore UCT faculties, programmes and campus services. Confirm the next scheduled date with UCT.',
   '2027-03-06', '2027-03-06', 2027,
   'https://uct.ac.za/admissions/undergraduate-admissions', false),
  ('University of Johannesburg', 'university', 'Open Day',
   'UJ Open Day',
   'Discover UJ programmes and application support. Confirm the published open-day date before travelling.',
   '2027-05-08', '2027-05-08', 2027,
   'https://www.uj.ac.za/admission-aid/', false),
  ('University of Pretoria', 'university', 'Orientation',
   'UP 2027 first-year orientation',
   'Typical first-year orientation period. The university may publish a more specific timetable closer to registration.',
   '2027-01-18', '2027-01-22', 2027,
   'https://www.up.ac.za/admission-and-registration', false),
  ('University of the Witwatersrand', 'university', 'Orientation',
   'Wits 2027 student orientation',
   'Typical first-year orientation period. Confirm programme and faculty schedules with Wits.',
   '2027-01-18', '2027-01-22', 2027,
   'https://www.wits.ac.za/students/', false),
  ('Northlink TVET College', 'tvet_college', 'Application close',
   'Northlink 2027 applications close',
   'TVET application deadline for the 2027 academic year. Dates vary by campus and programme.',
   '2026-11-30', '2026-11-30', 2027,
   'https://www.northlink.co.za/admissions/', false),
  ('False Bay TVET College', 'tvet_college', 'Application close',
   'False Bay TVET 2027 applications close',
   'TVET application deadline for the 2027 academic year. Dates vary by campus and programme.',
   '2026-11-30', '2026-11-30', 2027,
   'https://falsebaycollege.co.za/apply/', false),
  ('Boland TVET College', 'tvet_college', 'Application close',
   'Boland TVET 2027 applications close',
   'TVET application deadline for the 2027 academic year. Dates vary by campus and programme.',
   '2026-11-30', '2026-11-30', 2027,
   'https://bolandcollege.com/admissions/', false),
  ('South African public TVET colleges', 'tvet_college', 'Open Day',
   'Public TVET college open days',
   'Individual TVET colleges host open days throughout the year. Check the selected college website for campus dates.',
   '2027-05-15', '2027-05-15', 2027,
   'https://www.dhet.gov.za/SitePages/TVETColleges.aspx', false),
  ('South African public TVET colleges', 'tvet_college', 'Holidays',
   'Public TVET college holiday period',
   'Indicative institutional break. Colleges publish formal term and recess calendars independently.',
   '2027-06-28', '2027-07-16', 2027,
   'https://www.dhet.gov.za/SitePages/TVETColleges.aspx', false),
  ('South African universities', 'university', 'Holidays',
   'Winter recess',
   'Indicative university recess period. Exact term and recess dates differ by institution.',
   '2027-06-28', '2027-07-16', 2027,
   'https://www.dhet.gov.za/SitePages/Universities.aspx', false)
on conflict do nothing;
