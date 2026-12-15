create extension if not exists pgcrypto;

create table if not exists public.career_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  description text,
  icon text,
  display_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.careers (
  id uuid primary key default gen_random_uuid(),
  category_id uuid references public.career_categories(id) on delete set null,
  title text not null,
  slug text not null unique,
  short_description text,
  overview text,
  responsibilities jsonb not null default '[]'::jsonb,
  work_environment text,
  career_level text,
  qualification_notes text,
  registration_notes text,
  featured_image text,
  status text not null default 'draft' check (status in ('draft', 'published', 'archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.qualification_careers (
  id uuid primary key default gen_random_uuid(),
  qualification_id uuid not null references public.qualifications(id) on delete cascade,
  career_id uuid not null references public.careers(id) on delete cascade,
  relationship_type text not null default 'related',
  suitability_level text not null default 'conditional',
  additional_requirements text,
  mapping_notes text,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified', 'verified', 'rejected')),
  created_at timestamptz not null default now(),
  unique (qualification_id, career_id)
);

create table if not exists public.career_skills (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  skill_type text,
  created_at timestamptz not null default now()
);

create table if not exists public.career_skill_links (
  id uuid primary key default gen_random_uuid(),
  career_id uuid not null references public.careers(id) on delete cascade,
  skill_id uuid not null references public.career_skills(id) on delete cascade,
  importance text,
  description text,
  unique (career_id, skill_id)
);

create table if not exists public.career_subjects (
  id uuid primary key default gen_random_uuid(),
  subject_name text not null unique,
  subject_description text
);

create table if not exists public.career_subject_links (
  id uuid primary key default gen_random_uuid(),
  career_id uuid not null references public.careers(id) on delete cascade,
  subject_id uuid not null references public.career_subjects(id) on delete cascade,
  requirement_type text not null default 'helpful',
  explanation text,
  unique (career_id, subject_id)
);

create table if not exists public.career_employment_sectors (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text
);

create table if not exists public.career_career_sectors (
  id uuid primary key default gen_random_uuid(),
  career_id uuid not null references public.careers(id) on delete cascade,
  sector_id uuid not null references public.career_employment_sectors(id) on delete cascade,
  employment_context text,
  unique (career_id, sector_id)
);

create table if not exists public.career_pathway_steps (
  id uuid primary key default gen_random_uuid(),
  career_id uuid not null references public.careers(id) on delete cascade,
  step_number integer not null,
  stage text not null,
  title text not null,
  description text,
  qualification_id uuid references public.qualifications(id) on delete set null,
  duration_notes text,
  requirements jsonb not null default '[]'::jsonb
);

create table if not exists public.career_sources (
  id uuid primary key default gen_random_uuid(),
  organisation text not null,
  source_title text not null,
  source_url text,
  source_type text,
  publication_date date,
  accessed_at timestamptz not null default now()
);

create table if not exists public.career_evidence (
  id uuid primary key default gen_random_uuid(),
  career_id uuid references public.careers(id) on delete cascade,
  qualification_career_id uuid references public.qualification_careers(id) on delete cascade,
  source_id uuid not null references public.career_sources(id) on delete cascade,
  claim_type text,
  evidence_notes text,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified', 'verified', 'rejected')),
  verified_at timestamptz
);

create table if not exists public.student_career_saves (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  career_id uuid not null references public.careers(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (student_id, career_id)
);

create table if not exists public.student_career_plans (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  plan_name text not null default 'My Career Plan',
  education_stage text,
  career_goal text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.student_career_plan_items (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.student_career_plans(id) on delete cascade,
  item_type text not null check (item_type in ('career', 'qualification', 'milestone', 'skill')),
  career_id uuid references public.careers(id) on delete set null,
  qualification_id uuid references public.qualifications(id) on delete set null,
  title text,
  notes text,
  completed boolean not null default false,
  display_order integer not null default 0
);

create index if not exists idx_careers_status_category on public.careers(status, category_id);
create index if not exists idx_careers_title on public.careers(title);
create index if not exists idx_qualification_careers_qualification on public.qualification_careers(qualification_id);
create index if not exists idx_qualification_careers_career on public.qualification_careers(career_id);
create index if not exists idx_career_pathway_career on public.career_pathway_steps(career_id, step_number);
create index if not exists idx_student_career_saves_student on public.student_career_saves(student_id);
create index if not exists idx_student_career_plans_student on public.student_career_plans(student_id);

alter table public.career_categories enable row level security;
alter table public.careers enable row level security;
alter table public.qualification_careers enable row level security;
alter table public.career_skills enable row level security;
alter table public.career_skill_links enable row level security;
alter table public.career_subjects enable row level security;
alter table public.career_subject_links enable row level security;
alter table public.career_employment_sectors enable row level security;
alter table public.career_career_sectors enable row level security;
alter table public.career_pathway_steps enable row level security;
alter table public.career_sources enable row level security;
alter table public.career_evidence enable row level security;
alter table public.student_career_saves enable row level security;
alter table public.student_career_plans enable row level security;
alter table public.student_career_plan_items enable row level security;

drop policy if exists "Public can read career categories" on public.career_categories;
create policy "Public can read career categories"
  on public.career_categories for select to anon, authenticated
  using (is_active = true);

drop policy if exists "Public can read published careers" on public.careers;
create policy "Public can read published careers"
  on public.careers for select to anon, authenticated
  using (status = 'published');

drop policy if exists "Public can read career relationships" on public.qualification_careers;
create policy "Public can read career relationships"
  on public.qualification_careers for select to anon, authenticated
  using (verification_status in ('verified', 'unverified'));

do $$
declare
  policy_table text;
  policy_name text;
begin
  foreach policy_table in array array[
    'career_skills','career_skill_links','career_subjects','career_subject_links',
    'career_employment_sectors','career_career_sectors','career_pathway_steps',
    'career_sources','career_evidence'
  ] loop
    policy_name := 'Public can read ' || policy_table;
    execute format('drop policy if exists %I on public.%I', policy_name, policy_table);
    execute format(
      'create policy %I on public.%I for select to anon, authenticated using (true)',
      policy_name, policy_table
    );
  end loop;
end $$;

drop policy if exists "View own career saves" on public.student_career_saves;
create policy "View own career saves"
  on public.student_career_saves for select to authenticated
  using (student_id = auth.uid());
drop policy if exists "Add own career saves" on public.student_career_saves;
create policy "Add own career saves"
  on public.student_career_saves for insert to authenticated
  with check (student_id = auth.uid());
drop policy if exists "Remove own career saves" on public.student_career_saves;
create policy "Remove own career saves"
  on public.student_career_saves for delete to authenticated
  using (student_id = auth.uid());

drop policy if exists "View own career plans" on public.student_career_plans;
create policy "View own career plans"
  on public.student_career_plans for select to authenticated
  using (student_id = auth.uid());
drop policy if exists "Manage own career plans" on public.student_career_plans;
create policy "Manage own career plans"
  on public.student_career_plans for all to authenticated
  using (student_id = auth.uid())
  with check (student_id = auth.uid());

drop policy if exists "Manage own career plan items" on public.student_career_plan_items;
create policy "Manage own career plan items"
  on public.student_career_plan_items for all to authenticated
  using (
    exists (
      select 1 from public.student_career_plans p
      where p.id = plan_id and p.student_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.student_career_plans p
      where p.id = plan_id and p.student_id = auth.uid()
    )
  );

insert into public.career_categories (name, slug, description, icon, display_order)
values
  ('Accounting and Finance', 'accounting-finance', 'Careers in money, auditing, taxation and financial planning.', 'finance', 1),
  ('Business and Management', 'business-management', 'Careers in operations, strategy, organisations and management.', 'business', 2),
  ('Information Technology', 'information-technology', 'Careers in software, data, networks and information systems.', 'technology', 3),
  ('Engineering', 'engineering', 'Careers in civil, electrical, mechanical and chemical engineering.', 'engineering', 4),
  ('Healthcare', 'healthcare', 'Careers supporting health, patient care and wellbeing.', 'health', 5),
  ('Education', 'education', 'Careers in teaching, learning support and educational leadership.', 'education', 6),
  ('Law and Public Service', 'law-public-service', 'Careers in legal services, policy, public administration and governance.', 'law', 7),
  ('Science and Research', 'science-research', 'Careers in scientific investigation, laboratory work and research.', 'science', 8),
  ('Creative and Media', 'creative-media', 'Careers in design, communication, media and the arts.', 'creative', 9),
  ('Agriculture and Environment', 'agriculture-environment', 'Careers in farming, conservation and environmental systems.', 'nature', 10),
  ('Hospitality and Tourism', 'hospitality-tourism', 'Careers in hotels, tourism, travel and food service.', 'hospitality', 11),
  ('Trades and Logistics', 'trades-logistics', 'Careers in technical trades, logistics and supply chains.', 'trades', 12)
on conflict (slug) do update set
  name = excluded.name,
  description = excluded.description,
  icon = excluded.icon,
  display_order = excluded.display_order,
  is_active = true;

insert into public.careers (
  category_id, title, slug, short_description, overview, responsibilities,
  work_environment, career_level, qualification_notes, registration_notes, status
)
select
  c.id,
  v.title,
  v.slug,
  v.short_description,
  v.overview,
  v.responsibilities::jsonb,
  v.work_environment,
  'Entry to senior',
  v.qualification_notes,
  v.registration_notes,
  'published'
from (
  values
    ('accounting-finance', 'Accountant', 'accountant', 'Prepare and examine financial records, reports and systems.', 'Accountants help organisations record, understand and report financial information. Registration requirements depend on the role and professional pathway.', '["Prepare financial statements","Review and reconcile records","Assist with budgeting and tax","Explain financial results"]', 'Offices, professional firms and organisations across sectors.', 'A formal accounting qualification plus professional experience may be required for certain registration statuses.'),
    ('accounting-finance', 'Financial Analyst', 'financial-analyst', 'Interpret financial data to support forecasts and decisions.', 'Financial analysts assess performance, business plans and investment information. Employers may value additional professional or postgraduate study.', '["Analyse financial statements","Build forecasts","Evaluate investment options","Present recommendations"]', 'Banks, investment firms, corporates and government.', 'Relevant finance or economics qualifications may be helpful; confirm role-specific requirements.'),
    ('business-management', 'Business Analyst', 'business-analyst', 'Identify business needs and recommend practical improvements.', 'Business analysts translate organisational problems into requirements and workable solutions across processes and technology.', '["Interview stakeholders","Analyse processes","Document requirements","Support solution implementation"]', 'Consulting, public sector, finance and technology organisations.', 'A business, commerce or information systems qualification is commonly relevant.'),
    ('business-management', 'Human Resources Officer', 'human-resources-officer', 'Support recruitment, employee relations and organisational development.', 'HR officers help organisations recruit, support and retain employees while applying employment policies and procedures.', '["Coordinate recruitment","Maintain employee records","Support workplace wellbeing","Advise on HR processes"]', 'Public and private organisations of all sizes.', 'Professional HR registration or membership may be useful but depends on the employer and role.'),
    ('information-technology', 'Software Developer', 'software-developer', 'Design, build, test and maintain software applications.', 'Software developers turn requirements into reliable applications and systems. Strong portfolios and practical experience can complement formal study.', '["Design software features","Write and test code","Fix defects","Review and document solutions"]', 'Technology teams, consultancies, startups and organisations in every sector.', 'A relevant IT, computer science or software qualification is useful. Programming skill and portfolio evidence may also be required.'),
    ('information-technology', 'Systems Analyst', 'systems-analyst', 'Connect organisational needs with effective information systems.', 'Systems analysts investigate requirements and help organisations select or improve technology solutions.', '["Study current systems","Document requirements","Evaluate technology options","Support implementation"]', 'IT departments, consultancies and public organisations.', 'An information systems or computer science qualification may provide a relevant foundation.'),
    ('information-technology', 'Data Analyst', 'data-analyst', 'Collect, clean and interpret data for decision-making.', 'Data analysts organise data and communicate patterns that help organisations plan and improve performance.', '["Prepare data","Create reports","Identify patterns","Present findings"]', 'Finance, retail, healthcare, government and technology organisations.', 'Statistics, computing or analytics study may be relevant; confirm tool and qualification requirements.'),
    ('engineering', 'Civil Engineer', 'civil-engineer', 'Plan and design infrastructure such as roads, buildings and water systems.', 'Civil engineers apply engineering principles to infrastructure projects. Professional pathways and registration have specific requirements.', '["Design infrastructure","Prepare specifications","Inspect construction","Manage project risk"]', 'Construction, mining, consulting, municipalities and government.', 'An accredited engineering qualification and professional registration pathway may be required.'),
    ('engineering', 'Electrical Engineer', 'electrical-engineer', 'Design, maintain and improve electrical systems and equipment.', 'Electrical engineers work with power, electronics, controls and electrical infrastructure across multiple industries.', '["Design electrical systems","Test equipment","Manage installations","Improve reliability"]', 'Utilities, manufacturing, mining, construction and consulting.', 'An accredited engineering qualification and professional registration are important for many roles.'),
    ('healthcare', 'Registered Nurse', 'registered-nurse', 'Provide patient care, health education and clinical support.', 'Registered nurses work in multidisciplinary health teams and deliver care in hospitals, clinics and communities.', '["Assess patient needs","Deliver clinical care","Educate patients","Maintain records"]', 'Hospitals, clinics, community health and private practice.', 'Requires an approved nursing qualification and registration with the relevant South African professional body.'),
    ('healthcare', 'Pharmacist', 'pharmacist', 'Dispense medicines and advise patients and healthcare teams.', 'Pharmacists ensure medicines are used safely and effectively. The profession has regulated education and registration requirements.', '["Dispense medicine","Counsel patients","Check interactions","Maintain pharmacy records"]', 'Community and hospital pharmacies, industry and healthcare services.', 'A recognised pharmacy degree, internship and professional registration are required.'),
    ('education', 'Teacher', 'teacher', 'Plan and deliver learning for learners in schools or other education settings.', 'Teachers support academic and personal development, assess progress and adapt lessons to learner needs.', '["Plan lessons","Teach subjects","Assess progress","Communicate with caregivers"]', 'Schools, colleges and specialist education organisations.', 'A recognised teaching qualification and professional registration requirements apply.'),
    ('law-public-service', 'Legal Advisor', 'legal-advisor', 'Interpret law and provide practical legal guidance to organisations or people.', 'Legal advisors analyse rules, contracts and disputes and explain options to clients or organisations.', '["Review contracts","Research legal issues","Prepare advice","Support negotiations"]', 'Law firms, corporates, government and public-interest organisations.', 'Additional study and professional admission requirements depend on the intended legal role.'),
    ('science-research', 'Laboratory Technician', 'laboratory-technician', 'Prepare and test samples while maintaining accurate laboratory procedures.', 'Laboratory technicians support scientific, medical or industrial work through controlled testing and accurate records.', '["Prepare samples","Operate equipment","Record results","Follow safety procedures"]', 'Testing laboratories, universities, healthcare and industry.', 'A relevant science or laboratory qualification is usually required.'),
    ('agriculture-environment', 'Agricultural Scientist', 'agricultural-scientist', 'Research and improve crop, animal and agricultural systems.', 'Agricultural scientists investigate sustainable production, plant health, animal systems and resource use.', '["Conduct field research","Analyse results","Advise producers","Improve farming systems"]', 'Research institutes, universities, farms and government.', 'A relevant agricultural science qualification may lead to further professional or postgraduate study.'),
    ('trades-logistics', 'Electrician', 'electrician', 'Install, inspect and repair electrical equipment and systems.', 'Electricians work with power systems and equipment in homes, industry and infrastructure projects.', '["Install electrical systems","Diagnose faults","Test safety","Complete repairs"]', 'Construction, manufacturing, maintenance and facilities.', 'Trade training, workplace learning and trade-test or registration requirements may apply.')
) as v(category_slug, title, slug, short_description, overview, responsibilities, work_environment, qualification_notes, registration_notes)
join public.career_categories c on c.slug = v.category_slug
on conflict (slug) do update set
  category_id = excluded.category_id,
  title = excluded.title,
  short_description = excluded.short_description,
  overview = excluded.overview,
  responsibilities = excluded.responsibilities,
  work_environment = excluded.work_environment,
  qualification_notes = excluded.qualification_notes,
  registration_notes = excluded.registration_notes,
  status = 'published',
  updated_at = now();

insert into public.qualification_careers (
  qualification_id, career_id, relationship_type, suitability_level,
  mapping_notes, verification_status
)
select q.id, c.id,
  case
    when q.name ilike '%account%' or q.name ilike '%finance%' or q.name ilike '%commerce%' then 'direct'
    else 'related'
  end,
  case
    when q.name ilike '%account%' or q.name ilike '%finance%' then 'strong'
    else 'conditional'
  end,
  'Initial programme-career relationship. Confirm additional subjects, professional requirements and programme accreditation.',
  'unverified'
from public.qualifications q
join public.careers c
  on (
    (c.slug = 'accountant' and (q.name ilike '%account%' or q.name ilike '%commerce%'))
    or (c.slug = 'financial-analyst' and (q.name ilike '%finance%' or q.name ilike '%economics%'))
    or (c.slug = 'business-analyst' and (q.name ilike '%business%' or q.name ilike '%commerce%' or q.name ilike '%management%'))
    or (c.slug = 'human-resources-officer' and q.name ilike '%human resource%')
    or (c.slug = 'software-developer' and (q.name ilike '%computer%' or q.name ilike '%information technology%' or q.name ilike '%software%'))
    or (c.slug = 'systems-analyst' and (q.name ilike '%information system%' or q.name ilike '%information technology%'))
    or (c.slug = 'data-analyst' and (q.name ilike '%data%' or q.name ilike '%statistics%'))
    or (c.slug = 'civil-engineer' and q.name ilike '%civil engineering%')
    or (c.slug = 'electrical-engineer' and q.name ilike '%electrical engineering%')
    or (c.slug = 'registered-nurse' and q.name ilike '%nursing%')
    or (c.slug = 'pharmacist' and q.name ilike '%pharmacy%')
    or (c.slug = 'teacher' and q.name ilike '%education%')
    or (c.slug = 'legal-advisor' and q.name ilike '%law%')
    or (c.slug = 'laboratory-technician' and (q.name ilike '%science%' or q.name ilike '%laboratory%'))
    or (c.slug = 'agricultural-scientist' and q.name ilike '%agricultur%')
    or (c.slug = 'electrician' and q.name ilike '%electrical%')
  )
where q.is_active = true
on conflict (qualification_id, career_id) do update set
  relationship_type = excluded.relationship_type,
  suitability_level = excluded.suitability_level,
  mapping_notes = excluded.mapping_notes,
  verification_status = 'unverified';

grant select on table
  public.career_categories,
  public.careers,
  public.qualification_careers,
  public.career_skills,
  public.career_skill_links,
  public.career_subjects,
  public.career_subject_links,
  public.career_employment_sectors,
  public.career_career_sectors,
  public.career_pathway_steps,
  public.career_sources,
  public.career_evidence
  to anon, authenticated;

grant select, insert, update, delete on table
  public.student_career_saves,
  public.student_career_plans,
  public.student_career_plan_items
  to authenticated;

grant usage, select on all sequences in schema public to authenticated;
