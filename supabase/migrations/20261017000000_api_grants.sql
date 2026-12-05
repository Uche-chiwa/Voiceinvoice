-- Newer Supabase projects don't grant the Data API roles access to new
-- tables automatically. Signed-in users ("authenticated") get table access;
-- row level security still limits each user to their own business's rows.
-- Signed-out visitors ("anon") get nothing.

grant usage on schema public to authenticated;

grant select, insert, update, delete
  on businesses, customers, products, invoices, invoice_items, payments,
     activity_logs
  to authenticated;

grant execute on function owns_business(uuid), owns_invoice(uuid)
  to authenticated;

-- Tables added by future migrations get the same access.
alter default privileges in schema public
  grant select, insert, update, delete on tables to authenticated;

-- Explicitly keep signed-out visitors out.
revoke all on businesses, customers, products, invoices, invoice_items,
  payments, activity_logs from anon;
