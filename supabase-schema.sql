-- Juba ServeLink database setup
-- Run once in Supabase SQL Editor. Never expose the service_role key in frontend code.

create table if not exists public.providers (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null,
  whatsapp text,
  service_category text not null,
  description text not null,
  experience_years integer not null default 0 check (experience_years between 0 and 60),
  service_areas text[] not null default '{}',
  status text not null default 'pending' check (status in ('pending','approved','rejected','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.service_requests (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null,
  phone text not null,
  email text,
  service_category text not null,
  description text not null,
  neighbourhood text not null,
  preferred_contact text not null default 'phone',
  status text not null default 'new' check (status in ('new','contacted','matched','completed','cancelled')),
  created_at timestamptz not null default now()
);

create index if not exists providers_status_category_idx on public.providers(status, service_category);
create index if not exists service_requests_created_at_idx on public.service_requests(created_at desc);

alter table public.providers enable row level security;
alter table public.service_requests enable row level security;

-- Anyone may view approved provider listings only.
drop policy if exists "Public can view approved providers" on public.providers;
create policy "Public can view approved providers" on public.providers
for select using (status = 'approved');

-- A signed-in provider may view and update only their own profile.
drop policy if exists "Providers can view own profile" on public.providers;
create policy "Providers can view own profile" on public.providers
for select to authenticated using (auth.uid() = id);
drop policy if exists "Providers can update own profile" on public.providers;
create policy "Providers can update own profile" on public.providers
for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

-- Public customers can submit a request; public visitors cannot read requests.
drop policy if exists "Anyone can submit service requests" on public.service_requests;
create policy "Anyone can submit service requests" on public.service_requests
for insert to anon, authenticated with check (true);

-- Create a provider record automatically from signup metadata, including when email
-- confirmation is enabled and no browser session is returned.
create or replace function public.handle_new_provider()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.raw_user_meta_data ? 'service_category' then
    insert into public.providers (
      id, full_name, phone, whatsapp, service_category, description,
      experience_years, service_areas, status
    ) values (
      new.id,
      coalesce(new.raw_user_meta_data->>'full_name',''),
      coalesce(new.raw_user_meta_data->>'phone',''),
      nullif(new.raw_user_meta_data->>'whatsapp',''),
      coalesce(new.raw_user_meta_data->>'service_category',''),
      coalesce(new.raw_user_meta_data->>'description',''),
      coalesce((new.raw_user_meta_data->>'experience_years')::integer,0),
      coalesce(array(select jsonb_array_elements_text(coalesce(new.raw_user_meta_data->'service_areas','[]'::jsonb))), '{}'),
      'pending'
    ) on conflict (id) do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_provider on auth.users;
create trigger on_auth_user_created_provider
after insert on auth.users
for each row execute procedure public.handle_new_provider();

-- IMPORTANT: Approve providers manually in the Supabase dashboard after verification.


-- ADMIN DASHBOARD EXTENSION. Run this updated file in the Supabase SQL Editor.
-- Create an Auth user for the first administrator, then grant it access as described in README.md.
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.admin_users a where a.user_id = (select auth.uid()));
$$;
grant execute on function public.is_admin() to anon, authenticated;

create table if not exists public.service_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text not null default '',
  created_at timestamptz not null default now()
);
create table if not exists public.service_areas (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.admin_activity_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.admin_users(user_id) on delete cascade,
  action text not null,
  details text not null default '',
  created_at timestamptz not null default now()
);

insert into public.service_categories(name,description) values
 ('Electrical services','Electrical wiring, solar installation and repairs'),
 ('Plumbing','Water systems, pipes and drainage'),
 ('Automotive / Mechanics','Vehicle repair and mechanical services'),
 ('Construction / Masonry','Building, masonry and construction'),
 ('Painting / Carpentry','Painting, furniture and woodwork'),
 ('Cleaning','Home and office cleaning'),
 ('Delivery / Moving','Local delivery and moving'),
 ('Technology / Computer repair','Computer, IT and networking support'),
 ('Appliance repair','Household appliance maintenance'),
 ('Creative services','Graphic design, photography and printing'),
 ('Other services','Other local professional services')
on conflict(name) do nothing;

insert into public.service_areas(name) values
 ('Munuki'),('Gudele'),('Jebel'),('Kator'),('Tongpiny'),('Hai Cinema'),
 ('Custom'),('Atlabara'),('Shirkat'),('Mia Saba'),('Mauna'),('Hai Kuwait'),
 ('Hai Malakal'),('Malakia'),('Jabrona'),('Konyokonyo'),('Newsite'),
 ('Gumbo Shirkat'),('Hai Referendum'),('Hai Thura'),('Logologo'),('Buoba')
on conflict(name) do nothing;

alter table public.admin_users enable row level security;
alter table public.service_categories enable row level security;
alter table public.service_areas enable row level security;
alter table public.admin_activity_logs enable row level security;

drop policy if exists "Admins can view their own admin record" on public.admin_users;
create policy "Admins can view their own admin record" on public.admin_users
for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "Public can read categories" on public.service_categories;
create policy "Public can read categories" on public.service_categories
for select to anon, authenticated using (true);
drop policy if exists "Admins manage categories" on public.service_categories;
create policy "Admins manage categories" on public.service_categories
for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Public can read service areas" on public.service_areas;
create policy "Public can read service areas" on public.service_areas
for select to anon, authenticated using (true);
drop policy if exists "Admins manage service areas" on public.service_areas;
create policy "Admins manage service areas" on public.service_areas
for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Admins read activity logs" on public.admin_activity_logs;
create policy "Admins read activity logs" on public.admin_activity_logs
for select to authenticated using (public.is_admin());
drop policy if exists "Admins write activity logs" on public.admin_activity_logs;
create policy "Admins write activity logs" on public.admin_activity_logs
for insert to authenticated with check (public.is_admin() and admin_id = (select auth.uid()));

-- Replace the old provider policies so providers cannot approve themselves.
drop policy if exists "Public can view approved providers" on public.providers;
drop policy if exists "Providers can view own profile" on public.providers;
drop policy if exists "Providers can update own profile" on public.providers;
drop policy if exists "Public and owners view eligible provider records" on public.providers;
create policy "Public and owners view eligible provider records" on public.providers
for select to anon, authenticated using (status = 'approved' or id = (select auth.uid()) or public.is_admin());
drop policy if exists "Admins manage providers" on public.providers;
create policy "Admins manage providers" on public.providers
for all to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "Providers update own non-admin fields" on public.providers;
create policy "Providers update own non-admin fields" on public.providers
for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

create or replace function public.prevent_provider_privilege_changes()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_admin() and (
    new.status is distinct from old.status or
    new.id is distinct from old.id or
    new.full_name is distinct from old.full_name or
    new.phone is distinct from old.phone or
    new.whatsapp is distinct from old.whatsapp or
    new.service_category is distinct from old.service_category or
    new.experience_years is distinct from old.experience_years or
    new.service_areas is distinct from old.service_areas
  ) then
    raise exception 'Provider approval and identity details can only be changed by an administrator.';
  end if;
  new.updated_at = now();
  return new;
end;
$$;
drop trigger if exists protect_provider_privilege_changes on public.providers;
create trigger protect_provider_privilege_changes before update on public.providers
for each row execute procedure public.prevent_provider_privilege_changes();

-- Customer requests stay private; administrators alone can read and update them.
drop policy if exists "Admins manage service requests" on public.service_requests;
create policy "Admins manage service requests" on public.service_requests
for all to authenticated using (public.is_admin()) with check (public.is_admin());
