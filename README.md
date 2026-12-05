# VoiceInvoice

**Say what you sold. VoiceInvoice writes the invoice.**

A voice-first, offline-first invoicing app for anyone who sells goods: shop owners, sales reps, distributors, online sellers and market traders in Nigeria. The seller speaks a sale in Nigerian English or Pidgin, for example *"Two cartons of detergent, eighteen thousand each, and one standing fan, forty-five thousand, for Mrs Bello"*. The app picks out the items, prices and customer, numbers and totals the invoice, and sends it on WhatsApp.

**Live (in testing):** https://voiceinvoice-uche14.vercel.app

## What it does

- **Voice invoices.** The app records the sale, transcribes it with Whisper (via Groq), and extracts items, quantities, prices and the customer with a language model using a strict JSON schema. Saved product names are passed as hints, so local items and accents are heard correctly. Typing works as a fallback, including with no internet.
- **Works offline.** Every change is saved on the device first, in SQLite running in the browser (WebAssembly), then uploaded in order when the network returns. Signing in on a new device restores everything.
- **Invoices and receipts.**
  - Invoices autosave as drafts and are numbered `PREFIX-YEAR-NNNN`.
  - Stock goes down as items are sold.
  - Receipts come as an on-device PDF with a QR code, shared to WhatsApp or printed.
- **Getting paid.**
  - Part-payments are recorded as a ledger, and paid, part-paid and unpaid are worked out from it, never typed in.
  - "Who owes you" lists debts and flags overdue ones.
  - Reminders go out as ready-written WhatsApp messages that include the seller's bank details.
- **Reports.**
  - Daily reports, shown as sticky notes.
  - Weekly and monthly figures compared like-for-like with the period before, with a sales chart, best sellers and top customers.
  - PDF and CSV export. Spreadsheet cells are guarded against formula injection.
- **Accounts.** Sign in with a phone code, Google or email. Forgot password, change email or password, and delete account, which removes the seller's data on the server and on the device.

## How it's built

| Part | Technology |
|---|---|
| App | Flutter (web first; Android and iOS from the same code), Riverpod, go_router |
| On-device data | drift + SQLite compiled to WebAssembly, with an outbox queue for sync |
| Backend | Supabase: Postgres with row-level security, Auth, Storage, Edge Functions (Deno/TypeScript) |
| Voice | Groq `whisper-large-v3` for speech and a language model for item extraction, called only from an Edge Function |
| Email | Brevo SMTP for sign-in and password emails |
| Hosting | Vercel |

Design choices worth knowing:
- **Money is stored as whole kobo,** never as decimals.
- **Secret keys live only in Edge Function secrets.** The app ships only Supabase's public key, and every function checks that the caller is a real signed-in user.

Every product decision, and the reason for it, is logged in [`docs/decisions.md`](docs/decisions.md) (55 entries so far).

## Repository layout

```
app/        Flutter app (package voice_invoice)
  lib/core/       shared: database, sync, router, theme, money, auth
  lib/features/   one folder per feature: invoices, voice, payments, reports, ...
  test/           unit and widget tests (146)
supabase/   Postgres migrations and Edge Functions
            (voice-transcribe, delete-account; voice-parse and ai-summary are dormant)
docs/       decisions.md, the build series plan and scripts
brand/      logo files and the script that generates them
showcase/   a phone-frame page for recording demos of the live app
```

## Running it

You need Flutter stable (3.47+) and a Supabase project.

```powershell
cd app
flutter pub get
dart run build_runner build                       # drift code generation
copy env.example.json env.json                    # then fill in your Supabase URL and public key
flutter build web --dart-define-from-file=env.json
dart run tool/serve_web.dart                      # http://localhost:8080
```

On Windows, `start-app.cmd` does the serving step for you.

- Without `env.json`, sign-in shows "not connected".
- `web/sqlite3.wasm` and `web/drift_worker.js` must match the pinned `sqlite3` (3.5.2) and `drift` versions.

**Checks:**

```powershell
flutter analyze
flutter test
```

**Backend:** apply the files in `supabase/migrations/` in order, either with the Supabase CLI (`supabase db push`) or by pasting them into the SQL Editor. Then deploy the Edge Functions and set their secrets (for example `GROQ_API_KEY`) in the Supabase dashboard.
