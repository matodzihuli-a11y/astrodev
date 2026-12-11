create table if not exists public.student_shortlists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  programme_id uuid not null references public.programmes(id) on delete cascade,
  added_at timestamptz not null default now(),
  notes text,
  unique (user_id, programme_id)
);

create index if not exists idx_shortlists_user
  on public.student_shortlists(user_id);

alter table public.student_shortlists enable row level security;

drop policy if exists "View own shortlist" on public.student_shortlists;
create policy "View own shortlist"
  on public.student_shortlists
  for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "Add to own shortlist" on public.student_shortlists;
create policy "Add to own shortlist"
  on public.student_shortlists
  for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "Remove own shortlist" on public.student_shortlists;
create policy "Remove own shortlist"
  on public.student_shortlists
  for delete
  to authenticated
  using (user_id = auth.uid());
