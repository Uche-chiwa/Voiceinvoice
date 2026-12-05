-- VoiceInvoice initial schema. Mirrors app/lib/core/database/tables.dart.
-- All ids are client-generated UUIDs (offline-first); money is integer kobo.

create type invoice_status as enum ('draft', 'generated', 'shared', 'archived');
create type item_source as enum ('manual', 'voice');
create type payment_method as enum ('cash', 'bankTransfer', 'pos', 'mobileMoney');

create or replace function set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- Businesses ---------------------------------------------------------------
create table businesses (
  id uuid primary key,
  owner_id uuid not null references auth.users (id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  phone text not null,
  invoice_prefix text not null check (invoice_prefix ~ '^[A-Z0-9]{2,6}$'),
  logo_path text,
  address text,
  category text,
  registration_number text,
  storefront_image_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index businesses_owner_idx on businesses (owner_id);

-- Customers ----------------------------------------------------------------
create table customers (
  id uuid primary key,
  business_id uuid not null references businesses (id) on delete cascade,
  name text not null,
  phone text,
  reference_number text,
  is_walk_in boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index customers_business_idx on customers (business_id);
create index customers_phone_idx on customers (business_id, phone);

-- Products -----------------------------------------------------------------
create table products (
  id uuid primary key,
  business_id uuid not null references businesses (id) on delete cascade,
  name text not null,
  default_price_kobo bigint not null check (default_price_kobo >= 0),
  unit text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index products_business_idx on products (business_id);
create index products_name_idx on products (business_id, name);

-- Invoices -----------------------------------------------------------------
create table invoices (
  id uuid primary key,
  business_id uuid not null references businesses (id) on delete cascade,
  customer_id uuid references customers (id),
  invoice_number text,
  status invoice_status not null default 'draft',
  total_kobo bigint not null default 0 check (total_kobo >= 0),
  issued_at timestamptz,
  pdf_path text,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (business_id, invoice_number)
);
create index invoices_business_idx on invoices (business_id);
create index invoices_customer_idx on invoices (customer_id);

create table invoice_items (
  id uuid primary key,
  invoice_id uuid not null references invoices (id) on delete cascade,
  product_id uuid references products (id),
  description text not null,
  quantity numeric(12, 3) not null check (quantity > 0),
  unit text,
  unit_price_kobo bigint not null check (unit_price_kobo >= 0),
  position integer not null,
  source item_source not null default 'manual',
  confidence real check (confidence between 0 and 1),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index invoice_items_invoice_idx on invoice_items (invoice_id);
create index invoice_items_product_idx on invoice_items (product_id);

-- Payments (ledger; status is derived) -------------------------------------
create table payments (
  id uuid primary key,
  invoice_id uuid not null references invoices (id) on delete cascade,
  amount_kobo bigint not null check (amount_kobo > 0),
  method payment_method not null,
  paid_at timestamptz not null,
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index payments_invoice_idx on payments (invoice_id);

-- Activity log (event stream for the AI business layer) ---------------------
create table activity_logs (
  id uuid primary key,
  business_id uuid not null references businesses (id) on delete cascade,
  type text not null,
  entity_type text not null,
  entity_id uuid not null,
  payload jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index activity_logs_business_idx on activity_logs (business_id, created_at desc);

-- updated_at triggers --------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array[
    'businesses', 'customers', 'products', 'invoices',
    'invoice_items', 'payments', 'activity_logs'
  ] loop
    execute format(
      'create trigger %I_updated_at before update on %I
       for each row execute function set_updated_at()', t, t);
  end loop;
end;
$$;

-- Row level security: a user only sees their own business's data ------------
create or replace function owns_business(bid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from businesses where id = bid and owner_id = auth.uid()
  );
$$;

create or replace function owns_invoice(iid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from invoices i
    join businesses b on b.id = i.business_id
    where i.id = iid and b.owner_id = auth.uid()
  );
$$;

alter table businesses enable row level security;
alter table customers enable row level security;
alter table products enable row level security;
alter table invoices enable row level security;
alter table invoice_items enable row level security;
alter table payments enable row level security;
alter table activity_logs enable row level security;

create policy businesses_owner on businesses for all
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

create policy customers_owner on customers for all
  using (owns_business(business_id)) with check (owns_business(business_id));
create policy products_owner on products for all
  using (owns_business(business_id)) with check (owns_business(business_id));
create policy invoices_owner on invoices for all
  using (owns_business(business_id)) with check (owns_business(business_id));
create policy activity_logs_owner on activity_logs for all
  using (owns_business(business_id)) with check (owns_business(business_id));

create policy invoice_items_owner on invoice_items for all
  using (owns_invoice(invoice_id)) with check (owns_invoice(invoice_id));
create policy payments_owner on payments for all
  using (owns_invoice(invoice_id)) with check (owns_invoice(invoice_id));
