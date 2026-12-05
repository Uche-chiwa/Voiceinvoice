-- How customers pay a business by transfer (printed on debt reminders).
-- Mirrors app schema v4 (app/lib/core/database/tables.dart).
alter table businesses add column if not exists bank_name text;
alter table businesses add column if not exists account_number text;
alter table businesses add column if not exists account_name text;
