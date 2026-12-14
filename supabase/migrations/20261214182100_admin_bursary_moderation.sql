alter table public.bursaries enable row level security;

drop policy if exists "Public reads approved active bursaries" on public.bursaries;
create policy "Public reads approved active bursaries"
on public.bursaries for select
to anon, authenticated
using (is_active = true and review_status = 'approved');

drop policy if exists "Admins manage bursaries" on public.bursaries;
create policy "Admins manage bursaries"
on public.bursaries for all
to authenticated
using (public.is_app_admin())
with check (public.is_app_admin());
