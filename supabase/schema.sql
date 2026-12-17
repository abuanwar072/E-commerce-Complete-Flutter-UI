create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  avatar_url text not null default '',
  is_verified boolean not null default false,
  role text not null default 'buyer'
    check (role in ('buyer', 'supervisor', 'admin')),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.listings (
  id text primary key,
  title text not null,
  category text not null,
  location text not null,
  country_code text not null default 'YE'
    check (country_code in ('YE', 'SA')),
  city text not null default '',
  price bigint not null check (price >= 0),
  currency text not null default 'YER'
    check (currency in ('YER', 'SAR')),
  condition text not null default 'used'
    check (condition in ('new', 'used')),
  phone_number text not null default '',
  whatsapp_number text not null default '',
  image_url text not null default '',
  image_urls text[] not null default '{}',
  description text not null default '',
  is_featured boolean not null default false,
  created_by uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'sold')),
  created_at timestamptz not null default now()
);

alter table public.profiles
  add column if not exists full_name text not null default '';
alter table public.profiles
  add column if not exists avatar_url text not null default '';
alter table public.profiles
  add column if not exists is_verified boolean not null default false;
alter table public.listings
  add column if not exists image_urls text[] not null default '{}';
alter table public.listings
  add column if not exists country_code text not null default 'YE'
    check (country_code in ('YE', 'SA'));
alter table public.listings
  add column if not exists city text not null default '';
alter table public.listings
  add column if not exists currency text not null default 'YER'
    check (currency in ('YER', 'SAR'));
alter table public.listings
  add column if not exists condition text not null default 'used'
    check (condition in ('new', 'used'));
alter table public.listings
  add column if not exists phone_number text not null default '';
alter table public.listings
  add column if not exists whatsapp_number text not null default '';
update public.listings
set city = location
where city = '';
update public.listings
set country_code = 'SA',
    currency = 'SAR'
where country_code = 'YE'
  and city in (
    'الرياض', 'جدة', 'مكة', 'مكة المكرمة', 'المدينة', 'المدينة المنورة',
    'الدمام', 'الخبر',
    'الطائف', 'أبها', 'تبوك', 'بريدة', 'القصيم', 'حائل', 'جازان', 'نجران',
    'ينبع', 'الأحساء', 'الجبيل', 'عرعر', 'سكاكا', 'الباحة'
  );
update public.listings set city = 'مكة المكرمة' where city = 'مكة';
update public.listings set city = 'المدينة المنورة' where city = 'المدينة';
update public.listings
set currency = case when country_code = 'SA' then 'SAR' else 'YER' end
where currency not in ('YER', 'SAR');
alter table public.listings
  drop constraint if exists listings_currency_check;
alter table public.listings
  add constraint listings_currency_check
  check (currency in ('YER', 'SAR'));
alter table public.listings
  drop constraint if exists listings_country_currency_check;
alter table public.listings
  add constraint listings_country_currency_check
  check (
    (country_code = 'YE' and currency = 'YER')
    or (country_code = 'SA' and currency = 'SAR')
  );
alter table public.listings
  drop constraint if exists listings_status_check;
alter table public.listings
  add constraint listings_status_check
  check (status in ('pending', 'approved', 'rejected', 'sold'));

-- Legacy commerce tables are retained for existing installations only.
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  total bigint not null check (total >= 0),
  status text not null default 'قيد المراجعة',
  created_at timestamptz not null default now()
);

create table if not exists public.favorites (
  user_id uuid not null references public.profiles (id) on delete cascade,
  listing_id text not null references public.listings (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create table if not exists public.cart_items (
  user_id uuid not null references public.profiles (id) on delete cascade,
  listing_id text not null references public.listings (id) on delete cascade,
  quantity integer not null check (quantity > 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create table if not exists public.addresses (
  id text primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  label text not null,
  recipient text not null,
  phone text not null,
  details text not null,
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  listing_id text not null references public.listings (id) on delete cascade,
  buyer_id uuid not null references public.profiles (id) on delete cascade,
  seller_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (listing_id, buyer_id),
  check (buyer_id <> seller_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id)
    on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 2000),
  created_at timestamptz not null default now()
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  listing_id text not null references public.listings (id) on delete cascade,
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null check (char_length(btrim(reason)) between 2 and 120),
  details text not null default '',
  status text not null default 'open'
    check (status in ('open', 'reviewed', 'dismissed')),
  created_at timestamptz not null default now()
);

create table if not exists public.seller_reviews (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles (id) on delete cascade,
  reviewer_id uuid not null references public.profiles (id) on delete cascade,
  listing_id text not null references public.listings (id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now(),
  unique (seller_id, reviewer_id, listing_id)
);

create index if not exists listings_status_featured_created_idx
  on public.listings (status, is_featured desc, created_at desc);
create index if not exists listings_created_by_created_idx
  on public.listings (created_by, created_at desc);
create index if not exists orders_user_created_idx
  on public.orders (user_id, created_at desc);
create index if not exists conversations_participants_created_idx
  on public.conversations (buyer_id, seller_id, created_at desc);
create index if not exists messages_conversation_created_idx
  on public.messages (conversation_id, created_at);
create index if not exists reports_status_created_idx
  on public.reports (status, created_at desc);
create index if not exists listings_country_city_status_idx
  on public.listings (country_code, city, status);
create index if not exists seller_reviews_seller_created_idx
  on public.seller_reviews (seller_id, created_at desc);

create or replace function public.search_listings(
  search_text text default null,
  target_country_code text default null,
  target_city text default null,
  target_category text default null,
  min_price bigint default null,
  max_price bigint default null,
  target_condition text default null
)
returns setof public.listings
language sql
stable
set search_path = ''
as $$
  select l.*
  from public.listings l
  where l.status = 'approved'
    and (
      nullif(btrim(search_text), '') is null
      or l.title ilike '%' || btrim(search_text) || '%'
      or l.description ilike '%' || btrim(search_text) || '%'
    )
    and (target_country_code is null or l.country_code = target_country_code)
    and (target_city is null or l.city = target_city)
    and (
      target_category is null
      or l.category = target_category
      or (
        target_category in ('الإلكترونيات', 'الكترونيات')
        and l.category in ('هواتف', 'أجهزة كمبيوتر', 'الإلكترونيات', 'الكترونيات')
      )
      or (
        target_category in ('الأثاث والديكور', 'اثاث', 'أثاث')
        and l.category in ('الأثاث والديكور', 'اثاث', 'أثاث')
      )
    )
    and (min_price is null or l.price >= min_price)
    and (max_price is null or l.price <= max_price)
    and (target_condition is null or l.condition = target_condition)
  order by l.is_featured desc, l.created_at desc
  limit 250;
$$;

create or replace function public.get_public_seller_profile(
  target_seller_id uuid
)
returns table (
  full_name text,
  avatar_url text,
  is_verified boolean,
  average_rating numeric,
  review_count bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    coalesce(nullif(p.full_name, ''), 'بائع سوقك'),
    p.avatar_url,
    p.is_verified,
    coalesce(avg(r.rating), 0)::numeric,
    count(r.id)
  from public.profiles p
  left join public.seller_reviews r on r.seller_id = p.id
  where p.id = target_seller_id and p.is_active
  group by p.id, p.full_name, p.avatar_url, p.is_verified;
$$;

create or replace function public.mark_listing_sold(
  target_listing_id text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
begin
  if current_user_id is null or not public.is_active_user() then
    raise exception 'Active sign-in required';
  end if;

  update public.listings
  set status = 'sold'
  where id = target_listing_id
    and created_by = current_user_id
    and status = 'approved';

  if not found then
    raise exception 'Approved listing not found for current seller';
  end if;
end;
$$;

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, full_name, avatar_url)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'avatar_url', '')
  );
  return new;
end;
$$;

drop trigger if exists create_profile_after_signup on auth.users;
create trigger create_profile_after_signup
  after insert on auth.users
  for each row execute function public.create_profile_for_new_user();

create or replace function public.has_staff_role()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and is_active
      and role in ('admin', 'supervisor')
  );
$$;

create or replace function public.is_active_user()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and is_active
  );
$$;

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.orders enable row level security;
alter table public.favorites enable row level security;
alter table public.cart_items enable row level security;
alter table public.addresses enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.reports enable row level security;
alter table public.seller_reviews enable row level security;

grant select on public.profiles to authenticated;
grant update (full_name, avatar_url) on public.profiles to authenticated;
grant select on public.listings to anon, authenticated;
grant insert, update, delete on public.listings to authenticated;
grant select, insert on public.orders to authenticated;
grant select, insert, delete on public.favorites to authenticated;
grant select, insert, update, delete on public.cart_items to authenticated;
grant select, insert, update, delete on public.addresses to authenticated;
grant select on public.conversations to authenticated;
grant select, insert on public.messages to authenticated;
grant select, insert on public.reports to authenticated;
grant select on public.seller_reviews to anon, authenticated;
grant insert on public.seller_reviews to authenticated;

drop policy if exists "Users read own profile and staff read all" on public.profiles;
create policy "Users read own profile and staff read all"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()) or (select public.has_staff_role()));

drop policy if exists "Users update own public profile" on public.profiles;
create policy "Users update own public profile"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()) and (select public.is_active_user()))
  with check (id = (select auth.uid()) and (select public.is_active_user()));

drop policy if exists "Staff update profiles" on public.profiles;
create policy "Staff update profiles"
  on public.profiles for update to authenticated
  using ((select public.has_staff_role()))
  with check ((select public.has_staff_role()));

drop policy if exists "Approved listings are public" on public.listings;
create policy "Approved listings are public"
  on public.listings for select to anon, authenticated
  using (
    status in ('approved', 'sold')
    or created_by = (select auth.uid())
    or (select public.has_staff_role())
  );

drop policy if exists "Users submit pending listings" on public.listings;
create policy "Users submit pending listings"
  on public.listings for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and status = 'pending'
    and (select public.is_active_user())
  );

drop policy if exists "Staff manage listings" on public.listings;
create policy "Staff manage listings"
  on public.listings for update to authenticated
  using ((select public.has_staff_role()))
  with check ((select public.has_staff_role()));

drop policy if exists "Staff delete listings" on public.listings;
create policy "Staff delete listings"
  on public.listings for delete to authenticated
  using ((select public.has_staff_role()));

drop policy if exists "Owners update own listings" on public.listings;
create policy "Owners update own listings"
  on public.listings for update to authenticated
  using (
    created_by = (select auth.uid())
    and status in ('pending', 'approved')
    and (select public.is_active_user())
  )
  with check (
    created_by = (select auth.uid())
    and status = 'pending'
    and (select public.is_active_user())
  );

drop policy if exists "Owners delete own listings" on public.listings;
create policy "Owners delete own listings"
  on public.listings for delete to authenticated
  using (
    created_by = (select auth.uid())
    and (select public.is_active_user())
  );

drop policy if exists "Users read own orders and staff read all" on public.orders;
create policy "Users read own orders and staff read all"
  on public.orders for select to authenticated
  using (user_id = (select auth.uid()) or (select public.has_staff_role()));

drop policy if exists "Users create own orders" on public.orders;
create policy "Users create own orders"
  on public.orders for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and status = 'قيد المراجعة'
    and (select public.is_active_user())
  );

drop policy if exists "Staff update orders" on public.orders;
create policy "Staff update orders"
  on public.orders for update to authenticated
  using ((select public.has_staff_role()))
  with check ((select public.has_staff_role()));

drop policy if exists "Users manage own favorites" on public.favorites;
create policy "Users manage own favorites"
  on public.favorites for all to authenticated
  using (
    user_id = (select auth.uid())
    and (select public.is_active_user())
  )
  with check (
    user_id = (select auth.uid())
    and (select public.is_active_user())
  );

drop policy if exists "Users manage own cart" on public.cart_items;
create policy "Users manage own cart"
  on public.cart_items for all to authenticated
  using (
    user_id = (select auth.uid())
    and (select public.is_active_user())
  )
  with check (
    user_id = (select auth.uid())
    and (select public.is_active_user())
  );

drop policy if exists "Users manage own addresses" on public.addresses;
create policy "Users manage own addresses"
  on public.addresses for all to authenticated
  using (
    user_id = (select auth.uid())
    and (select public.is_active_user())
  )
  with check (
    user_id = (select auth.uid())
    and (select public.is_active_user())
  );

drop policy if exists "Participants read conversations"
  on public.conversations;
create policy "Participants read conversations"
  on public.conversations for select to authenticated
  using (
    (select auth.uid()) in (buyer_id, seller_id)
    and (select public.is_active_user())
  );

drop policy if exists "Participants read conversation messages"
  on public.messages;
create policy "Participants read conversation messages"
  on public.messages for select to authenticated
  using (
    exists (
      select 1
      from public.conversations c
      where c.id = conversation_id
        and (select auth.uid()) in (c.buyer_id, c.seller_id)
    )
    and (select public.is_active_user())
  );

drop policy if exists "Participants send conversation messages"
  on public.messages;
create policy "Participants send conversation messages"
  on public.messages for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and (select public.is_active_user())
    and exists (
      select 1
      from public.conversations c
      where c.id = conversation_id
        and (select auth.uid()) in (c.buyer_id, c.seller_id)
    )
  );

drop policy if exists "Users create reports for active listings" on public.reports;
create policy "Users create reports for active listings"
  on public.reports for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and status = 'open'
    and (select public.is_active_user())
    and exists (
      select 1 from public.listings l
      where l.id = listing_id and l.status = 'approved'
    )
  );

drop policy if exists "Staff read reports" on public.reports;
create policy "Staff read reports"
  on public.reports for select to authenticated
  using ((select public.has_staff_role()));

drop policy if exists "Public read seller reviews" on public.seller_reviews;
create policy "Public read seller reviews"
  on public.seller_reviews for select to anon, authenticated
  using (true);

drop policy if exists "Users review other sellers" on public.seller_reviews;
create policy "Users review other sellers"
  on public.seller_reviews for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and seller_id <> (select auth.uid())
    and (select public.is_active_user())
    and exists (
      select 1
      from public.listings l
      where l.id = listing_id
        and l.created_by = seller_id
        and l.status in ('approved', 'sold')
    )
  );

create or replace function public.get_or_create_conversation(
  target_listing_id text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  target_seller_id uuid;
  conversation_id uuid;
begin
  if current_user_id is null or not public.is_active_user() then
    raise exception 'Active sign-in required';
  end if;

  select l.created_by
  into target_seller_id
  from public.listings l
  where l.id = target_listing_id
    and l.status = 'approved';

  if target_seller_id is null then
    raise exception 'Approved listing not found';
  end if;
  if target_seller_id = current_user_id then
    raise exception 'Cannot message your own listing';
  end if;

  insert into public.conversations (listing_id, buyer_id, seller_id)
  values (target_listing_id, current_user_id, target_seller_id)
  on conflict (listing_id, buyer_id)
    do update set buyer_id = excluded.buyer_id
  returning id into conversation_id;

  return conversation_id;
end;
$$;

create or replace function public.set_profile_active(
  target_user_id uuid,
  active boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_staff_role() then
    raise exception 'Staff access required';
  end if;
  update public.profiles
  set is_active = active
  where id = target_user_id;
end;
$$;

create or replace function public.moderate_listing(
  target_listing_id text,
  target_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_staff_role() then
    raise exception 'Staff access required';
  end if;
  if target_status not in ('approved', 'rejected') then
    raise exception 'Invalid listing status';
  end if;
  update public.listings
  set status = target_status
  where id = target_listing_id;
end;
$$;

create or replace function public.set_listing_featured(
  target_listing_id text,
  featured boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_staff_role() then
    raise exception 'Staff access required';
  end if;
  update public.listings
  set is_featured = featured
  where id = target_listing_id;
  if not found then
    raise exception 'Listing not found';
  end if;
end;
$$;

create or replace function public.set_report_status(
  target_report_id uuid,
  target_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_staff_role() then
    raise exception 'Staff access required';
  end if;
  if target_status not in ('reviewed', 'dismissed') then
    raise exception 'Invalid report status';
  end if;
  update public.reports
  set status = target_status
  where id = target_report_id;
  if not found then
    raise exception 'Report not found';
  end if;
end;
$$;

drop function if exists public.create_order_from_cart();
drop function if exists public.set_order_status(uuid, text);
revoke all on function public.set_profile_active(uuid, boolean) from public;
revoke all on function public.moderate_listing(text, text) from public;
revoke all on function public.set_listing_featured(text, boolean) from public;
revoke all on function public.set_report_status(uuid, text) from public;
revoke all on function public.get_or_create_conversation(text) from public;
grant execute on function public.set_profile_active(uuid, boolean) to authenticated;
grant execute on function public.moderate_listing(text, text) to authenticated;
grant execute on function public.set_listing_featured(text, boolean)
  to authenticated;
grant execute on function public.set_report_status(uuid, text)
  to authenticated;
grant execute on function public.get_or_create_conversation(text)
  to authenticated;
grant execute on function public.search_listings(
  text, text, text, text, bigint, bigint, text
) to anon, authenticated;
grant execute on function public.get_public_seller_profile(uuid)
  to anon, authenticated;
grant execute on function public.mark_listing_sold(text) to authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end;
$$;

insert into storage.buckets (id, name, public)
values ('listing-images', 'listing-images', true)
on conflict (id) do nothing;

drop policy if exists "Authenticated users upload listing images"
  on storage.objects;
create policy "Authenticated users upload listing images"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'listing-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_active_user())
  );

drop policy if exists "Listing images are public" on storage.objects;
create policy "Listing images are public"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'listing-images');

drop policy if exists "Owners delete listing images" on storage.objects;
create policy "Owners delete listing images"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'listing-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_active_user())
  );

drop policy if exists "Users delete their listing images"
  on storage.objects;
create policy "Users delete their listing images"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'listing-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_active_user())
  );

drop policy if exists "Staff delete listing images" on storage.objects;
create policy "Staff delete listing images"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'listing-images'
    and (select public.has_staff_role())
  );

create table if not exists public.service_catalog (
  id text primary key,
  title text not null,
  description text not null,
  price numeric(12,2) not null check (price >= 0),
  currency text not null default 'USD',
  kind text not null check (kind in ('listing_boost', 'subscription', 'verification')),
  duration_days integer not null check (duration_days > 0),
  is_active boolean not null default true
);

create table if not exists public.payment_orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  listing_id text references public.listings (id) on delete set null,
  service_id text not null references public.service_catalog (id),
  provider text not null,
  currency text not null,
  amount numeric(12,2) not null check (amount >= 0),
  status text not null default 'pending'
    check (status in ('pending', 'paid', 'failed', 'refunded', 'cancelled')),
  provider_reference text,
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  updated_at timestamptz not null default now()
);

create table if not exists public.listing_boosts (
  id uuid primary key default gen_random_uuid(),
  listing_id text not null references public.listings (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  payment_order_id uuid references public.payment_orders (id),
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null,
  unique (listing_id)
);

create index if not exists payment_orders_user_created_idx
  on public.payment_orders (user_id, created_at desc);
create index if not exists listing_boosts_active_idx
  on public.listing_boosts (listing_id, ends_at);

alter table public.service_catalog enable row level security;
alter table public.payment_orders enable row level security;
alter table public.listing_boosts enable row level security;

grant select on public.service_catalog to anon, authenticated;
grant select, insert on public.payment_orders to authenticated;
grant select on public.listing_boosts to anon, authenticated;

drop policy if exists "Public service catalog" on public.service_catalog;
create policy "Public service catalog"
  on public.service_catalog for select
  using (is_active);

drop policy if exists "Users read own payment orders" on public.payment_orders;
create policy "Users read own payment orders"
  on public.payment_orders for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select public.has_staff_role())
  );

drop policy if exists "Users create own payment orders" on public.payment_orders;
create policy "Users create own payment orders"
  on public.payment_orders for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and status = 'pending'
    and (select public.is_active_user())
  );

drop policy if exists "Active public listing boosts" on public.listing_boosts;
create policy "Active public listing boosts"
  on public.listing_boosts for select
  using (ends_at > now());

insert into public.service_catalog
  (id, title, description, price, currency, kind, duration_days)
values
  ('listing-boost-7', 'تمييز إعلان لمدة 7 أيام', 'ظهور أعلى في نتائج البحث والتصفح', 19.00, 'SAR', 'listing_boost', 7),
  ('listing-boost-30', 'تمييز إعلان لمدة 30 يوماً', 'أعلى ظهور وحالة مميزة لمدة شهر', 49.00, 'SAR', 'listing_boost', 30),
  ('seller-verified', 'شارة بائع موثوق', 'تحقق هوية البائعين والخدمات', 29.00, 'SAR', 'verification', 365),
  ('seller-pro-month', 'باقة البائع الاحترافية', 'إعلانات إضافية وأدوات إدارة وتحليلات شهرية', 79.00, 'SAR', 'subscription', 30)
on conflict (id) do update set
  title = excluded.title,
  description = excluded.description,
  price = excluded.price,
  currency = excluded.currency,
  kind = excluded.kind,
  duration_days = excluded.duration_days,
  is_active = true;

create or replace function public.create_service_payment(
  target_service_id text,
  target_listing_id text default null,
  target_provider text default 'checkout'
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  service_row public.service_catalog%rowtype;
  created_payment_id uuid;
begin
  if current_user_id is null or not public.is_active_user() then
    raise exception 'Active sign-in required';
  end if;

  select * into service_row
  from public.service_catalog
  where id = target_service_id and is_active;
  if not found then
    raise exception 'Service unavailable';
  end if;

  if target_listing_id is not null then
    if not exists (
      select 1 from public.listings
      where id = target_listing_id
        and created_by = current_user_id
        and status = 'approved'
    ) then
      raise exception 'Only approved owned listings can be boosted';
    end if;
  end if;

  if target_provider not in (
    'checkout', 'stripe', 'paypal', 'apple_pay', 'google_pay',
    'cryptocurrency', 'stc_pay', 'onecash', 'jeeb', 'flousak', 'cash_krimee'
  ) then
    raise exception 'Invalid payment provider';
  end if;

  insert into public.payment_orders (
    user_id, listing_id, service_id, provider, currency, amount
  ) values (
    current_user_id, target_listing_id, target_service_id,
    target_provider, service_row.currency, service_row.price
  ) returning id into created_payment_id;

  return created_payment_id;
end;
$$;

revoke all on function public.create_service_payment(text, text, text) from public;
grant execute on function public.create_service_payment(text, text, text)
  to authenticated;

create or replace function public.activate_paid_service(
  target_payment_id uuid,
  provider_reference text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  payment_row public.payment_orders%rowtype;
  service_row public.service_catalog%rowtype;
begin
  if not public.has_staff_role() then
    raise exception 'Staff access required';
  end if;

  select * into payment_row
  from public.payment_orders
  where id = target_payment_id
  for update;
  if not found then
    raise exception 'Payment order not found';
  end if;

  select * into service_row
  from public.service_catalog
  where id = payment_row.service_id;

  update public.payment_orders
  set status = 'paid',
      provider_reference = coalesce(provider_reference, payment_row.provider_reference),
      paid_at = now(),
      updated_at = now()
  where id = target_payment_id;

  if service_row.kind = 'listing_boost' and payment_row.listing_id is not null then
    insert into public.listing_boosts (
      listing_id, user_id, payment_order_id, starts_at, ends_at
    ) values (
      payment_row.listing_id, payment_row.user_id, target_payment_id,
      now(), now() + make_interval(days => service_row.duration_days)
    )
    on conflict (listing_id) do update set
      ends_at = greatest(public.listing_boosts.ends_at, now())
        + make_interval(days => service_row.duration_days),
      payment_order_id = target_payment_id,
      starts_at = now();

    update public.listings
    set is_featured = true
    where id = payment_row.listing_id;
  end if;
end;
$$;

revoke all on function public.activate_paid_service(uuid, text) from public;
grant execute on function public.activate_paid_service(uuid, text)
  to authenticated;

create or replace function public.cancel_service_payment(
  target_payment_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
begin
  if current_user_id is null or not public.is_active_user() then
    raise exception 'Active sign-in required';
  end if;

  update public.payment_orders
  set status = 'cancelled',
      updated_at = now()
  where id = target_payment_id
    and user_id = current_user_id
    and status = 'pending';

  if not found then
    raise exception 'Pending payment order not found';
  end if;
end;
$$;

revoke all on function public.cancel_service_payment(uuid) from public;
grant execute on function public.cancel_service_payment(uuid) to authenticated;
