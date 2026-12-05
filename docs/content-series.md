# VoiceInvoice: "How we built it" content series

A series of short videos showing how VoiceInvoice works and how it was built. Each one is recorded on this computer with the showcase page: the real app runs inside a phone frame, with the episode title and steps beside it.

The steps shown on screen live in `showcase/episodes.js`. Edit that file to change wording, add episodes or reorder them.

## Before you record

1. **Start the showcase.** Double-click `showcase.cmd` in the project folder. Keep its windows open. It does two things:
   - opens http://localhost:8090;
   - runs the app from this computer's last build (http://localhost:8080), which loads in about 20 seconds.

   The live site can take over a minute on a slow connection, showing only the green VoiceInvoice screen. To use it anyway, open http://localhost:8090 without the `?app=...` part. After changing the app, rebuild it (`start-app.cmd` does this only when there is no build), or the phone shows the older version.
2. **Sign in inside the phone with email.** Google sign-in can't open inside the frame because Google blocks it. Sign-in inside the phone is separate from your normal browser tab, so you only do it once for the showcase.
3. **Use a demo shop, never real customers.** Videos are public. Make a demo account, for example "Mama Nkechi Provisions" with prefix MNP. Give it a few products (Rice ₦20,000 a bag, Milk ₦500 a tin, stock 2 so it shows as low), a couple of customers (Ada Obi, Chidi Okeke) and a week of invoices, some part-paid.
4. **Pick a layout** with **L**:
   - **Landscape (16:9)** for YouTube: steps on the left, phone on the right.
   - **Phone only (16:9)**: a big phone with a caption under it.
   - **Vertical (9:16)** for Reels, TikTok and Shorts: title on top, phone, caption below.

   **T** switches between a light and a dark background.
5. **Record.** Press **C** to hide the control bar. Record the browser in full screen (F11) with OBS, the Xbox Game Bar (Win + G) or the Snipping Tool's video mode.
6. **While recording:**
   - Press **→** (or click the text panel) to move to the next step as you do it in the phone.
   - After you tap inside the phone, keys go to the app. Click the background once before pressing keys again.
   - **R** reloads the app if it gets stuck. **?** lists every shortcut.

Links can open on a chosen episode and step, e.g. http://localhost:8090/#ep8/3. You can also add `?layout=vertical&theme=dark` to the address.

## The episodes

Each episode has:
- **Hook:** the first 3 seconds.
- **Show:** what happens in the phone.
- **Explain:** what was built and why.
- **Open:** files to put on screen for a moment, if you show code.

### 1. Invoices you can say out loud
- **Hook:** "This trader just made an invoice without typing a word."
- **Show:** Speak → say the sale → items appear → Generate → share on WhatsApp.
- **Explain:** who it's for: anyone who sells goods, of any kind: shop owners, sales reps, distributors, online sellers and market traders. They're busy, often offline, and more at ease talking than typing. This is the whole series in one minute.
- **Open:** nothing. Keep this one about the product.

### 2. Planning before any code
- **Hook:** "Before writing any code, we found 16 problems in the plan."
- **Show:** `docs/decisions.md` scrolling past.
- **Explain:** voice can't work offline, so typing is the offline fallback. Money is stored in kobo, so ₦0.10 + ₦0.20 never goes wrong. Payments are a list of part-payments, not one "amount paid" box. Writing every decision down keeps later changes honest.
- **Open:** `docs/decisions.md`.

### 3. Offline first: a database in the browser
- **Hook:** "No internet? It still works."
- **Show:** turn Wi-Fi off, make an invoice, turn Wi-Fi on, and watch the sync line on home.
- **Explain:** SQLite runs inside the browser (WebAssembly). Every change also goes into an upload queue (an "outbox"), which uploads oldest first when online. On a new phone, signing in brings everything back. On the server, each shop can only read its own rows (row-level security).
- **Open:** `app/lib/core/sync/`, `supabase/migrations/`.

### 4. Signing in and setting up the shop
- **Hook:** "Three ways in, and a shop profile in under a minute."
- **Show:** the log-in options, business setup, the bank picker, the read-only profile with its edit pencil.
- **Explain:** phone codes are sent by SMS through Twilio, and emails go through Brevo. Terms are accepted once, at setup.
- **Open:** `app/lib/features/auth/`, `app/lib/features/business/`.

### 5. Products, customers and the invoice builder
- **Hook:** "A phone call came in mid-invoice. Nothing was lost."
- **Show:** add a product and a customer, build an invoice, leave and come back, Generate.
- **Explain:** every edit saves at once. Numbers look like MNP-2026-0001 and restart each year. Stock goes down when an invoice is generated, and only by the difference if it's edited later.
- **Open:** `app/lib/features/invoices/data/invoice_repository.dart`.

### 6. Receipts, PDF, QR and sharing
- **Hook:** "From sale to WhatsApp receipt in two taps."
- **Show:** open an invoice, the QR code, the PDF, sharing.
- **Explain:** the PDF is made on the phone, so it works offline. The font has no ₦ sign, so a small extra font supplies it.
- **Open:** the invoice PDF code under `app/lib/features/invoices/`.

### 7. Getting paid: who owes you
- **Hook:** "Ada still owes ₦30,000. Here's how the app reminds her nicely."
- **Show:** record a part-payment, open Who owes you, send a Remind message.
- **Explain:** paid, part-paid and unpaid are worked out from payments, never typed in. Debts count as overdue after 7 days. Reminders are sent through WhatsApp links, so they cost nothing.
- **Open:** `app/lib/features/reminders/`.

### 8. Teaching it Nigerian English
- **Hook:** "The phone heard 'bags' as 'bucks'. Here's how we fixed it for free."
- **Show:** speak a list with Nigerian prices and names. Show "What I heard" and the items it picked.
- **Explain:**
  - The first version used the phone's own dictation, which misheard local speech.
  - Now the app records audio and sends it to Whisper on Groq (free tier), with the shop's product names as hints.
  - A second model picks out items and prices.
  - The Groq key stays on the server, inside a Supabase Edge Function.
- **Open:** `supabase/functions/voice-transcribe/index.ts`.

### 9. Daily reports, worked out on the phone
- **Hook:** "Every evening, your shop writes you a note."
- **Show:** the bell, today's sticky note, past days, opening a note.
- **Explain:** the figures come from the phone's own records, so no paid AI is needed. Each weekday has its own shade of the brand green.
- **Open:** `app/lib/features/notifications/presentation/report_note.dart`.

### 10. Reports and export
- **Hook:** "How did this week compare with last week? One tap."
- **Show:** Reports: switch periods, tap chart bars, download the PDF and the spreadsheet, open the spreadsheet in Excel.
- **Explain:**
  - "This week so far" is compared with the same days last week, which is fairer than a whole week.
  - The spreadsheet starts with a marker that makes Excel read ₦ and names correctly.
  - Any name starting with "=" is made safe, so it can't run as a formula.
- **Open:** `app/lib/features/reports/`.

### 11. Security and your account
- **Hook:** "We found a hole in our own app before anyone else did."
- **Show:** Settings → Account: change password, then the delete warning (don't confirm it).
- **Explain:**
  - The server gateway let through requests carrying only the app's public key.
  - The fix: each function now checks it's a real signed-in user.
  - Deleting an account removes the shop's files and rows on the server and on the phone.
- **Open:** `supabase/functions/delete-account/index.ts`.

### 12. Designing from feedback, shipping every day
- **Hook:** "Round after round of small changes. Here's what they taught us."
- **Show:** walk through home, the header, the profile. Optionally show old screenshots beside the new ones.
- **Explain:** a white and black look with one green for actions, big tap targets and short words. Every change ships only after the tests pass, then goes live on Vercel at one stable link.
- **Open:** `app/lib/core/theme/app_theme.dart`, the `app/test/` folder.

## Ideas for later episodes
- An app installed from the home screen, with notifications when the app is closed.
- Expenses and profit.
- A link the customer can open to see their invoice.
