// The episodes shown beside the phone. Edit freely: each step is one line
// on screen (keep them short), chips are the tech shown under "Under the
// hood". Order here is the order of the series.
window.EPISODES = [
  {
    title: 'Say it. It’s invoiced.',
    subtitle: 'Say what you sold. The app writes the invoice.',
    steps: [
      'Tap Speak',
      'Say what you sold, and who bought it',
      'The items, prices and customer fill in',
      'Generate: numbered and totalled',
      'Sent to the customer on WhatsApp',
    ],
    chips: ['Flutter web', 'Supabase', 'Groq Whisper', 'Works offline'],
  },
  {
    title: 'Planning before any code',
    subtitle: 'We read the brief and listed every gap before building.',
    steps: [
      'The brief: voice-first, offline-first, for low-literacy traders',
      '16 gaps found, like voice with no internet',
      'Money stored in kobo, never as decimals',
      'Payments kept as a ledger, so part-payments just work',
      'Every choice written down in decisions.md',
    ],
    chips: ['docs/decisions.md', 'Plan first', 'NGN in kobo'],
  },
  {
    title: 'Offline first: a database in the browser',
    subtitle: 'Everything saves on the phone first, then backs up when online.',
    steps: [
      'Turn the internet off',
      'Create an invoice: it still works',
      'Each change waits in an upload queue',
      'Internet back: the queue uploads, oldest first',
      'New phone? Sign in and everything comes back',
    ],
    chips: ['SQLite (WebAssembly)', 'drift', 'Outbox sync', 'Row-level security'],
  },
  {
    title: 'Signing in and setting up the shop',
    subtitle: 'Phone code, Google or email, then the business profile.',
    steps: [
      'Sign in with a phone code, Google or email',
      'Set up the business: name, phone, invoice code',
      'Add how customers pay you: bank and account',
      'Accept the terms once, at setup',
      'The profile stays read-only until you tap edit',
    ],
    chips: ['Supabase Auth', 'Twilio Verify', 'Google OAuth', 'Brevo email'],
  },
  {
    title: 'Products, customers and the invoice builder',
    subtitle: 'Every tap saves at once, so a phone call never loses a draft.',
    steps: [
      'Add a product with its price and stock',
      'Add a customer: they get a code like CUS-0001',
      'Build an invoice: it saves as you go',
      'Same product again? The quantity goes up',
      'Generate: number MNP-2026-0001, stock goes down',
    ],
    chips: ['Autosave drafts', 'PREFIX-YEAR-NNNN', 'Stock tracking'],
  },
  {
    title: 'Receipts, PDF, QR and sharing',
    subtitle: 'A receipt the customer can keep, print or forward.',
    steps: [
      'Open the invoice: a receipt-style page',
      'The QR code holds the invoice summary',
      'Make a PDF on the phone, even offline',
      'Share on WhatsApp or print',
    ],
    chips: ['pdf + printing', 'qr_flutter', '₦ font fallback'],
  },
  {
    title: 'Getting paid: who owes you',
    subtitle: 'Record part-payments and chase debts politely.',
    steps: [
      'Record a part-payment on an invoice',
      'Paid, part-paid and unpaid are worked out, never stored',
      'Who owes you: biggest debts first',
      'Overdue after 7 days',
      'Remind: a ready WhatsApp message with your bank details',
    ],
    chips: ['Payments ledger', 'wa.me links', 'Reminder log'],
  },
  {
    title: 'Teaching it Nigerian English',
    subtitle: 'From phone dictation to a free speech model that hears “bags”, not “bucks”.',
    steps: [
      'First try: the browser’s own dictation',
      'Problem: “bags” heard as “bucks”, ₦ as R',
      'Fix: record audio and send it to Whisper on Groq',
      'Saved product names help it hear right',
      'A second model picks out items, prices and the customer',
      'No internet? Typing still works',
    ],
    chips: ['MediaRecorder', 'whisper-large-v3', 'Edge Function', 'JSON schema'],
  },
  {
    title: 'Daily reports, worked out on the phone',
    subtitle: 'Each evening, a short note on the day’s sales and debts.',
    steps: [
      'Tap the bell on the home screen',
      'Today so far: a sticky note in today’s colour',
      'Past days: one note each',
      'Tap a note to open the full report',
      'All figures come from the phone, no AI needed',
    ],
    chips: ['On-device figures', 'Notifications API', 'Weekday colours'],
  },
  {
    title: 'Reports and export',
    subtitle: 'How the week went, as a PDF or a spreadsheet.',
    steps: [
      'Open Reports from the home screen',
      'This week compared with the same days last week',
      'Sales by day, best sellers, top customers',
      'Download a PDF to share',
      'Or a spreadsheet of every invoice for Excel',
    ],
    chips: ['CSV + BOM', 'Formula-injection guard', 'A4 PDF'],
  },
  {
    title: 'Security and your account',
    subtitle: 'Small checks that keep each trader’s data their own.',
    steps: [
      'Each shop only sees its own rows',
      'A gotcha: the gateway accepted the public key',
      'Fix: every function checks for a real signed-in user',
      'Forgot password and change email by email link',
      'Delete account removes everything, after a clear warning',
    ],
    chips: ['RLS', 'verify_jwt', 'Secrets stay on the server'],
  },
  {
    title: 'Designing from feedback, shipping every day',
    subtitle: 'Tested on real phones and changed after every round of notes.',
    steps: [
      'Clean look: white, black, one green for actions',
      'Big tap targets and short words',
      'Feedback in, small changes out, again and again',
      'Tests run before every release',
      'Live on Vercel at one stable link',
    ],
    chips: ['DM Sans', 'Material Symbols', 'Widget tests', 'Vercel'],
  },
];
