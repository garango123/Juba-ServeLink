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
