-- Profile photos, verification certificate and product stock.
-- Mirrors app schema v2 (app/lib/core/database/tables.dart).

alter table products add column stock_quantity numeric(12, 3)
  check (stock_quantity is null or stock_quantity >= 0);

-- Storage object paths ("<business_id>/<file_id>") in the business-files bucket.
alter table businesses add column certificate_image_path text;

-- Private bucket: storefront photos and certificates of ownership.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'business-files', 'business-files', false, 5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

-- Objects live under a folder named after the business id; only that
-- business's owner can read or write them.
create policy business_files_owner on storage.objects for all
  using (
    bucket_id = 'business-files'
    and owns_business(((storage.foldername(name))[1])::uuid)
  )
  with check (
    bucket_id = 'business-files'
    and owns_business(((storage.foldername(name))[1])::uuid)
  );
