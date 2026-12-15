-- Forms kiln tracker: Supabase schema, access rules and realtime.
-- Run once in the Supabase SQL editor (or through the Supabase connector).

-- Who counts as an admin (the studio owner). Add her login email here.
create table if not exists public.admins (
  email text primary key
);
alter table public.admins enable row level security; -- no policies: only is_admin() reads it

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')));
$$;
grant execute on function public.is_admin() to anon, authenticated;

-- Members
create table if not exists public.members (
  id text primary key,
  name text not null,
  email text,
  status text not null default 'active' check (status in ('active', 'frozen', 'canceled', 'admin')),
  created_at timestamptz not null default now()
);
alter table public.members enable row level security;
drop policy if exists "admin full access" on public.members;
create policy "admin full access" on public.members for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Signed-out visitors may read names and statuses only, never emails.
revoke select on public.members from anon;
grant select (id, name, status) on public.members to anon;
drop policy if exists "public names" on public.members;
create policy "public names" on public.members for select to anon using (true);

-- Public list of members without emails, for the members screen.
create or replace view public.member_directory with (security_invoker = true) as
  select id, name, status from public.members;
grant select on public.member_directory to anon, authenticated;

-- Kiln loads (one row per save; the app groups them by member and date)
create table if not exists public.loads (
  id text primary key,
  member_id text not null references public.members(id) on delete cascade,
  date date not null,
  small integer not null default 0,   -- under 5 inch
  medium integer not null default 0,  -- 5 to 10 inch
  large integer not null default 0,   -- 10 to 15 inch
  custom jsonb not null default '[]'::jsonb, -- custom-priced pieces: [{price, note}]
  price_small numeric not null default 5,
  price_medium numeric not null default 10,
  price_large numeric not null default 15,
  amount numeric not null default 0,
  charged boolean not null default false,       -- the owner charged the member's card
  charged_on date,
  receipt_sent boolean not null default false,  -- the receipt email was sent
  receipt_sent_on date,
  deleted_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists loads_member_date on public.loads (member_id, date);
alter table public.loads enable row level security;
drop policy if exists "read live loads" on public.loads;
create policy "read live loads" on public.loads for select to anon, authenticated
  using (deleted_at is null or public.is_admin());
drop policy if exists "admin writes" on public.loads;
create policy "admin writes" on public.loads for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Prices (readable by everyone, changed by the admin)
create table if not exists public.settings (
  id integer primary key default 1 check (id = 1),
  price_small numeric not null default 5,
  price_medium numeric not null default 10,
  price_large numeric not null default 15
);
insert into public.settings (id) values (1) on conflict (id) do nothing;
alter table public.settings enable row level security;
drop policy if exists "everyone reads prices" on public.settings;
create policy "everyone reads prices" on public.settings for select to anon, authenticated using (true);
drop policy if exists "admin changes prices" on public.settings;
create policy "admin changes prices" on public.settings for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Admin-only settings (the tablet PIN that locks the admin screens)
create table if not exists public.admin_settings (
  id integer primary key default 1 check (id = 1),
  pin_hash text
);
alter table public.admin_settings enable row level security;
drop policy if exists "admin only" on public.admin_settings;
create policy "admin only" on public.admin_settings for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Table privileges (newer Supabase projects don't grant these by default)
grant usage on schema public to anon, authenticated;
grant select on public.loads, public.settings to anon, authenticated;
grant select, insert, update, delete on public.members, public.loads, public.admin_settings to authenticated;
grant update on public.settings to authenticated;

-- Live updates between devices
do $$ begin
  alter publication supabase_realtime add table public.members, public.loads, public.settings;
exception when others then null; end $$;
