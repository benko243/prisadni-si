-- Prisadni si – databáza (Supabase / PostgreSQL)
-- Jedna tabuľka "docs" so stĺpcom "col" (profiles, rides, bookings, ...) a JSON dátami.
-- Bezpečnosť riešia pravidlá Row Level Security (RLS) a triggery nižšie.

create table if not exists public.docs (
  col text not null,
  id text not null,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (col, id)
);
alter table public.docs enable row level security;

create table if not exists public.admins (
  uid uuid primary key references auth.users(id) on delete cascade
);
alter table public.admins enable row level security;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where uid = auth.uid())
$$;

create or replace function public.am_i_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_admin()
$$;

create or replace function public.ride_driver(rid text) returns text
language sql stable security definer set search_path = public as $$
  select data->>'driver' from public.docs where col = 'rides' and id = rid
$$;

-- zmazanie vlastného účtu (GDPR) – zmaže aj všetky jeho dokumenty (on delete cascade)
create or replace function public.delete_me() returns void
language sql security definer set search_path = public as $$
  delete from auth.users where id = auth.uid()
$$;
revoke execute on function public.delete_me() from anon;

-- vlastník dokumentu sa nedá zmeniť
create or replace function public.docs_guard() returns trigger
language plpgsql as $$
begin
  new.owner := old.owner;
  new.col := old.col;
  new.id := old.id;
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists docs_guard on public.docs;
create trigger docs_guard before update on public.docs
for each row execute function public.docs_guard();

-- overenie študenta: školský e-mail = overený hneď, súkromný = čaká na schválenie ISIC.
-- Používateľ si stav overenia nemôže zmeniť sám, mení ho len správca.
create or replace function public.profile_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare em text; v text;
begin
  if new.col <> 'profiles' then return new; end if;
  if public.is_admin() then return new; end if;
  if tg_op = 'UPDATE' then
    v := old.data->>'verified';
  else
    select email into em from auth.users where id = auth.uid();
    v := case when em ~* '@(gmail|googlemail|yahoo|azet|centrum|zoznam|post|atlas|outlook|hotmail|icloud|seznam|pobox|proton|protonmail|live|msn|me|email|gmx|mail)\.'
              then 'isic-pending' else 'email' end;
  end if;
  new.data := jsonb_set(new.data, '{verified}', to_jsonb(v));
  return new;
end $$;
drop trigger if exists profile_guard on public.docs;
create trigger profile_guard before insert or update on public.docs
for each row execute function public.profile_guard();

-- ČÍTANIE
drop policy if exists docs_read on public.docs;
create policy docs_read on public.docs for select using (
  col in ('profiles', 'rides', 'reviews', 'delays')
  or (auth.uid() is not null and col in ('bookings', 'blocks'))
  or (col in ('messages', 'notifs') and (owner = auth.uid() or data->>'to' = auth.uid()::text))
  or (col = 'privates' and owner = auth.uid())
  or (col in ('reports', 'verif') and (owner = auth.uid() or public.is_admin()))
);

-- ZÁPIS NOVÝCH
drop policy if exists docs_insert on public.docs;
create policy docs_insert on public.docs for insert with check (
  auth.uid() is not null and owner = auth.uid() and (
       (col in ('profiles', 'privates', 'reports', 'verif') and id = auth.uid()::text)
    or (col = 'rides'    and data->>'driver' = auth.uid()::text)
    or (col = 'bookings' and data->>'user'   = auth.uid()::text)
    or (col = 'messages' and data->>'from'   = auth.uid()::text)
    or (col = 'reviews'  and data->>'by'     = auth.uid()::text)
    or (col = 'blocks'   and data->>'driver' = auth.uid()::text)
    or (col = 'delays'   and public.ride_driver(data->>'ride') = auth.uid()::text)
    or  col = 'notifs'
  )
);

-- ÚPRAVY
drop policy if exists docs_update on public.docs;
create policy docs_update on public.docs for update using (
     owner = auth.uid()
  or (col = 'bookings' and public.ride_driver(data->>'ride') = auth.uid()::text)
  or (col in ('messages', 'notifs') and data->>'to' = auth.uid()::text)
  or (col in ('profiles', 'reports') and public.is_admin())
) with check (true);

-- MAZANIE
drop policy if exists docs_delete on public.docs;
create policy docs_delete on public.docs for delete using (
     owner = auth.uid()
  or public.is_admin()
  or (col = 'delays' and public.ride_driver(data->>'ride') = auth.uid()::text)
);

-- živé aktualizácie (realtime)
do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; end $$;

-- prístup cez Data API (nové tabuľky nemajú automatické oprávnenia)
grant usage on schema public to anon, authenticated;
grant select on public.docs to anon;
grant select, insert, update, delete on public.docs to authenticated;
grant execute on function public.am_i_admin() to authenticated;
grant execute on function public.delete_me() to authenticated;
grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.ride_driver(text) to anon, authenticated;
