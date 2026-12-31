-- Phone Stock | Supabase schema
-- Run in Supabase SQL Editor. Prices PRO are never exposed by the seller-facing view.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'seller' check (role in ('admin','seller')),
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  brand text not null default 'IPHONE',
  model text not null,
  variant text not null default 'NORMAL',
  storage text,
  battery_percent integer check (battery_percent between 0 and 100),
  color text,
  pro_price numeric(12,2) not null check (pro_price >= 0),
  sale_price numeric(12,2) not null check (sale_price >= 0),
  details text,
  stock integer check (stock is null or stock >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.product_technical_specs (
  id uuid primary key default gen_random_uuid(),
  model_key text not null unique,
  screen text,
  chip text,
  camera text,
  battery_reference text,
  connectivity text,
  description text,
  source text,
  updated_at timestamptz not null default now()
);

create or replace function public.current_user_is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin'); $$;

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.product_technical_specs enable row level security;

drop policy if exists "profile self read" on public.profiles;
create policy "profile self read" on public.profiles for select to authenticated using (id = auth.uid() or public.current_user_is_admin());
drop policy if exists "admin manage profiles" on public.profiles;
create policy "admin manage profiles" on public.profiles for update to authenticated using (public.current_user_is_admin()) with check (public.current_user_is_admin());

drop policy if exists "authenticated read active products" on public.products;
create policy "authenticated read active products" on public.products for select to authenticated using (active = true);
drop policy if exists "admin insert products" on public.products;
create policy "admin insert products" on public.products for insert to authenticated with check (public.current_user_is_admin());
drop policy if exists "admin update products" on public.products;
create policy "admin update products" on public.products for update to authenticated using (public.current_user_is_admin()) with check (public.current_user_is_admin());
drop policy if exists "admin delete products" on public.products;
create policy "admin delete products" on public.products for delete to authenticated using (public.current_user_is_admin());

-- Seller-safe view: deliberately excludes pro_price.
create or replace view public.products_catalog as
select id, brand, model, variant, storage, battery_percent, color,
       sale_price, details, stock, active, created_at, updated_at
from public.products where active = true;

-- Technical information is shared with authenticated sellers and admins.
drop policy if exists "authenticated read technical specs" on public.product_technical_specs;
create policy "authenticated read technical specs" on public.product_technical_specs for select to authenticated using (true);
drop policy if exists "admin insert technical specs" on public.product_technical_specs;
create policy "admin insert technical specs" on public.product_technical_specs for insert to authenticated with check (public.current_user_is_admin());
drop policy if exists "admin update technical specs" on public.product_technical_specs;
create policy "admin update technical specs" on public.product_technical_specs for update to authenticated using (public.current_user_is_admin()) with check (public.current_user_is_admin());
drop policy if exists "admin delete technical specs" on public.product_technical_specs;
create policy "admin delete technical specs" on public.product_technical_specs for delete to authenticated using (public.current_user_is_admin());

-- Remove direct table access so sellers cannot query pro_price via REST.
revoke all on public.products from anon, authenticated;
revoke all on public.product_technical_specs from anon, authenticated;
revoke all on public.profiles from anon, authenticated;
grant select on public.products_catalog to authenticated;
grant select on public.product_technical_specs to authenticated;
grant select on public.profiles to authenticated;

-- Admin-only read endpoint includes pro_price. SECURITY DEFINER + explicit role check.
create or replace function public.admin_products()
returns table (
  id uuid, brand text, model text, variant text, storage text,
  battery_percent integer, color text, pro_price numeric, sale_price numeric,
  details text, stock integer, active boolean
)
language plpgsql stable security definer set search_path = public
as $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  return query select p.id,p.brand,p.model,p.variant,p.storage,p.battery_percent,p.color,
    p.pro_price,p.sale_price,p.details,p.stock,p.active from public.products p order by p.created_at desc;
end; $$;
revoke all on function public.admin_products() from public, anon;
grant execute on function public.admin_products() to authenticated;

-- Admin-only product upsert endpoint.
create or replace function public.admin_save_product(
  p_id uuid default null, p_brand text default 'IPHONE', p_model text default null,
  p_variant text default 'NORMAL', p_storage text default null,
  p_battery_percent integer default null, p_color text default null,
  p_pro_price numeric default 0, p_sale_price numeric default 0,
  p_details text default null, p_stock integer default null, p_active boolean default true
) returns uuid language plpgsql security definer set search_path = public
as $$
declare saved_id uuid;
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if p_id is null then
    insert into public.products(brand,model,variant,storage,battery_percent,color,pro_price,sale_price,details,stock,active)
    values(upper(p_brand),p_model,upper(coalesce(p_variant,'NORMAL')),p_storage,p_battery_percent,upper(p_color),p_pro_price,p_sale_price,p_details,p_stock,p_active)
    returning id into saved_id;
  else
    update public.products set brand=upper(p_brand),model=p_model,variant=upper(coalesce(p_variant,'NORMAL')),
      storage=p_storage,battery_percent=p_battery_percent,color=upper(p_color),pro_price=p_pro_price,
      sale_price=p_sale_price,details=p_details,stock=p_stock,active=p_active,updated_at=now()
    where id=p_id returning id into saved_id;
  end if;
  return saved_id;
end; $$;
revoke all on function public.admin_save_product(uuid,text,text,text,text,integer,text,numeric,numeric,text,integer,boolean) from public, anon;
grant execute on function public.admin_save_product(uuid,text,text,text,text,integer,text,numeric,numeric,text,integer,boolean) to authenticated;

-- Admin-only technical-spec upsert.
create or replace function public.admin_save_technical_spec(
  p_model_key text, p_screen text default null, p_chip text default null,
  p_camera text default null, p_battery_reference text default null,
  p_connectivity text default null, p_description text default null, p_source text default null
) returns uuid language plpgsql security definer set search_path = public
as $$
declare saved_id uuid;
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  insert into public.product_technical_specs(model_key,screen,chip,camera,battery_reference,connectivity,description,source)
  values(p_model_key,p_screen,p_chip,p_camera,p_battery_reference,p_connectivity,p_description,p_source)
  on conflict(model_key) do update set screen=excluded.screen,chip=excluded.chip,camera=excluded.camera,
    battery_reference=excluded.battery_reference,connectivity=excluded.connectivity,
    description=excluded.description,source=excluded.source,updated_at=now()
  returning id into saved_id;
  return saved_id;
end; $$;
revoke all on function public.admin_save_technical_spec(text,text,text,text,text,text,text,text) from public, anon;
grant execute on function public.admin_save_technical_spec(text,text,text,text,text,text,text,text) to authenticated;

-- New users are sellers by default. Promote the first administrator manually in SQL Editor.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$ begin
  insert into public.profiles(id,full_name,role)
  values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''), 'seller')
  on conflict(id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();
