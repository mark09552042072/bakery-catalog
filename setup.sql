-- =====================================================================
--  Neighborhood bakery / cafe catalog  -  Supabase setup
--  Run this ONCE in Supabase -> SQL Editor -> New query -> Run.
--  It is safe to run again (it will not duplicate or wipe your data).
-- =====================================================================
--  What visitors can do : read products and settings (nothing else)
--  What admins can do   : add / edit / delete products, change the
--                         holiday theme, upload / delete product photos
--  An "admin" is a user listed in the `admins` table (see STEP 6).
--  Just being logged in is NOT enough, so even if somebody manages to
--  sign up, they still cannot change anything.
-- =====================================================================


-- ---------------------------------------------------------------------
-- STEP 1 - Tables
-- ---------------------------------------------------------------------

create table if not exists public.products (
  id           uuid primary key default gen_random_uuid(),
  title        text not null check (char_length(title) between 1 and 120),
  price        numeric(10,2) not null check (price >= 0),
  category     text not null check (char_length(category) between 1 and 40),
  description  text not null default '' check (char_length(description) <= 600),
  image_url    text,                          -- public URL shown on the storefront
  image_path   text,                          -- path inside the bucket (used to delete the file)
  in_stock     boolean not null default true, -- false = "Sold Out"
  is_seasonal  boolean not null default false,-- shows the holiday badge when a theme is on
  is_featured  boolean not null default false,-- shows in the "Fresh today" strip at the top
  created_at   timestamptz not null default now()
);

-- Upgrade for shops created before the "Fresh today" strip existed (safe to run again).
alter table public.products add column if not exists is_featured boolean not null default false;

-- Exactly ONE row (id = 1) holds the shop-wide settings.
create table if not exists public.settings (
  id             int primary key default 1 check (id = 1),
  holiday_theme  text not null default 'none'
                 check (holiday_theme in ('none','christmas','valentines','new_year','halloween')),
  holiday_promo  text not null default '' check (char_length(holiday_promo) <= 200),
  updated_at     timestamptz not null default now()
);
-- Upgrade: editable tagline + replaceable banner picture (safe to run again).
alter table public.settings add column if not exists tagline     text not null default '' check (char_length(tagline) <= 120);
alter table public.settings add column if not exists banner_url  text;
alter table public.settings add column if not exists banner_path text;

insert into public.settings (id) values (1) on conflict (id) do nothing;

-- Upgrade for shops set up before Halloween existed (does nothing harmful if already current).
alter table public.settings drop constraint if exists settings_holiday_theme_check;
alter table public.settings add  constraint settings_holiday_theme_check
  check (holiday_theme in ('none','christmas','valentines','new_year','halloween'));

-- Who is allowed to manage the shop (filled in at STEP 6).
create table if not exists public.admins (
  user_id uuid primary key references auth.users (id) on delete cascade
);


-- ---------------------------------------------------------------------
-- STEP 2 - Helper: "is the current user an admin?"
-- ---------------------------------------------------------------------

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admins a where a.user_id = auth.uid());
$$;

revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;


-- ---------------------------------------------------------------------
-- STEP 3 - Row Level Security (RLS) for the tables
-- ---------------------------------------------------------------------

alter table public.products enable row level security;
alter table public.settings enable row level security;
alter table public.admins   enable row level security;  -- no policies = nobody can read it directly

-- products: everyone can read, only admins can write
drop policy if exists "products are public"     on public.products;
drop policy if exists "admin inserts products"  on public.products;
drop policy if exists "admin updates products"  on public.products;
drop policy if exists "admin deletes products"  on public.products;

create policy "products are public"
  on public.products for select to anon, authenticated using (true);

create policy "admin inserts products"
  on public.products for insert to authenticated with check (public.is_admin());

create policy "admin updates products"
  on public.products for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "admin deletes products"
  on public.products for delete to authenticated using (public.is_admin());

-- settings: everyone can read, only admins can change (no delete for anyone)
drop policy if exists "settings are public"     on public.settings;
drop policy if exists "admin inserts settings"  on public.settings;
drop policy if exists "admin updates settings"  on public.settings;

create policy "settings are public"
  on public.settings for select to anon, authenticated using (true);

create policy "admin inserts settings"
  on public.settings for insert to authenticated with check (public.is_admin());

create policy "admin updates settings"
  on public.settings for update to authenticated
  using (public.is_admin()) with check (public.is_admin());


-- ---------------------------------------------------------------------
-- STEP 4 - Storage bucket for product photos
--          Public bucket (photos load fast without logging in),
--          max 2 MB per file, images only.
-- ---------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-images', 'product-images', true, 2097152,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public             = true,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "product images are public"   on storage.objects;
drop policy if exists "admin uploads product images" on storage.objects;
drop policy if exists "admin updates product images" on storage.objects;
drop policy if exists "admin deletes product images" on storage.objects;

create policy "product images are public"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'product-images');

create policy "admin uploads product images"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'product-images' and public.is_admin());

create policy "admin updates product images"
  on storage.objects for update to authenticated
  using (bucket_id = 'product-images' and public.is_admin())
  with check (bucket_id = 'product-images' and public.is_admin());

create policy "admin deletes product images"
  on storage.objects for delete to authenticated
  using (bucket_id = 'product-images' and public.is_admin());


-- ---------------------------------------------------------------------
-- STEP 5 - Realtime (so a theme change shows up for all visitors live)
-- ---------------------------------------------------------------------

do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime'
                   and schemaname = 'public' and tablename = 'settings') then
    alter publication supabase_realtime add table public.settings;
  end if;

  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime'
                   and schemaname = 'public' and tablename = 'products') then
    alter publication supabase_realtime add table public.products;
  end if;
end $$;


-- ---------------------------------------------------------------------
-- OPTIONAL - a few demo products (only inserted if the table is empty).
--            Delete them from the Admin panel when you are ready.
-- ---------------------------------------------------------------------

insert into public.products (title, price, category, description, in_stock, is_seasonal, is_featured)
select * from (values
  ('Ube Cheese Pandesal (6 pcs)', 60,  'Pastries', 'Soft, purple and gooey with melted cheese. Baked fresh every morning.', true,  false, false),
  ('Butter Croissant',            85,  'Pastries', 'Flaky layers, golden butter, crisp outside and tender inside.',         true,  false, true),
  ('Chocolate Moist Cake (8")',   650, 'Cakes',    'Rich dark chocolate cake with fudge frosting. Good for 8-10 people.',  true,  true, true),
  ('Leche Flan Slice',            95,  'Cakes',    'Silky caramel custard, made the traditional way.',                      false, false, false),
  ('Iced Spanish Latte',          140, 'Drinks',   'Espresso, milk and sweet condensed milk over ice.',                     true,  false, true),
  ('Hot Calamansi Tea',           90,  'Drinks',   'Fresh calamansi with honey. Warm and zingy.',                           true,  true, false)
) as demo(title, price, category, description, in_stock, is_seasonal, is_featured)
where not exists (select 1 from public.products);


-- ---------------------------------------------------------------------
-- STEP 6 - Make YOUR account the admin   (do this after creating the user)
--
--   1. Supabase dashboard -> Authentication -> Users -> "Add user"
--      -> "Create new user". Type the owner's email + a strong password
--      and tick "Auto Confirm User".
--   2. Authentication -> Sign In / Providers -> Email: turn OFF
--      "Allow new users to sign up" (nobody else needs an account).
--   3. Change the email below to the SAME email, then select ONLY the
--      statement below and press Run.
-- ---------------------------------------------------------------------

insert into public.admins (user_id)
select id from auth.users where email = 'owner@example.com'
on conflict do nothing;

-- To check: this should return one row with your email.
-- select u.email from public.admins a join auth.users u on u.id = a.user_id;
