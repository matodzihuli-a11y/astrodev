create table if not exists public.student_career_assessments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  assessment_version text not null,
  answers jsonb not null,
  constraints jsonb not null default '{}'::jsonb,
  profile_scores jsonb not null,
  confidence_score numeric not null,
  completed_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.student_career_recommendations (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.student_career_assessments(id) on delete cascade,
  career_id uuid not null references public.careers(id) on delete cascade,
  rank integer not null,
  match_score numeric not null,
  reasons jsonb not null default '[]'::jsonb,
  unique (assessment_id, career_id),
  unique (assessment_id, rank)
);

create index if not exists idx_student_career_assessments_student
  on public.student_career_assessments(student_id, completed_at desc);
create index if not exists idx_student_career_recommendations_assessment
  on public.student_career_recommendations(assessment_id, rank);

alter table public.student_career_assessments enable row level security;
alter table public.student_career_recommendations enable row level security;

drop policy if exists "Manage own career assessments" on public.student_career_assessments;
create policy "Manage own career assessments"
  on public.student_career_assessments for all to authenticated
  using (student_id = auth.uid())
  with check (student_id = auth.uid());

drop policy if exists "Manage own career recommendations" on public.student_career_recommendations;
create policy "Manage own career recommendations"
  on public.student_career_recommendations for all to authenticated
  using (
    exists (
      select 1
      from public.student_career_assessments assessment
      where assessment.id = assessment_id
        and assessment.student_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1
      from public.student_career_assessments assessment
      where assessment.id = assessment_id
        and assessment.student_id = auth.uid()
    )
  );
