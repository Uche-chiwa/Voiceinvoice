# VoiceInvoice: the build series

A series of short videos showing what VoiceInvoice does and how it was built, ending with the app installed on a phone.

## Who it's for

- **Sellers** (people who sell goods of any kind): they want to see the app make their life easier.
- **Builders and tech people** on LinkedIn: they want the behind-the-scenes decisions.

Every episode serves both: first the app doing something useful, then one honest look at how it was built.

## Format

- **Length:** 45–75 seconds.
- **Shape:** vertical 9:16. Record with the showcase in vertical mode (press L until the phone is centred with the title on top). This works on LinkedIn, TikTok, Instagram Reels and YouTube Shorts.
- **You, talking to camera,** tell the story. Cut to a screen recording of the real app (the showcase) whenever you show something working, with your voice carrying on over it. Captions on everything: most people watch with the sound off.
- **Scripts are written to be said out loud.** Learn the idea of each line rather than reading it word for word; it should sound like you explaining it to a friend.

## Filming yourself

- **Sound matters more than picture.** People forgive a soft picture but scroll past bad sound.
  - Film at your quietest time of day (early morning or late evening).
  - Keep the phone close: arm's length or nearer. A clip-on (lavalier) mic that plugs into the phone costs little and helps a lot.
  - Soft rooms sound better: curtains, a bed or clothes nearby soak up echo.
  - In the editor, CapCut's "Reduce noise" cleans up what's left.
- **Picture:** phone at eye level, held still (a stack of books works), vertical. Face a window for light; don't sit with the window behind you. Look at the lens, not the screen.
- **Takes:** film each beat separately, two or three times, and keep the best. Nobody needs to get 60 seconds right in one go.
- **App demos:** record them separately with the showcase, then cut them in. When you speak to the app, the "What I heard" box shows what it understood, so a noisy moment doesn't spoil the demo.

## Every episode has the same shape

| Time | Beat | Purpose |
|---|---|---|
| 0–3 s | **Hook** | One line that stops the scroll. |
| 3–10 s | **Problem** | The seller's pain, in their words. |
| 10–40 s | **Demo** | The app solving it, on screen. |
| 40–55 s | **Behind the build** | One decision, problem or fix. |
| 55–65 s | **Close** | What's next, and an invitation. |

## Posting plan

Two episodes a week, Tuesday and Friday mornings. That's about seven weeks for 13 episodes.

**Day 1** is the LinkedIn introduction post with Episode 1 attached as its video. After that, each episode gets a short post of its own; the script for each includes one.

## The episodes

| # | Title | The seller sees | Behind the build |
|---|---|---|---|
| 1 | Say it. It's invoiced. | Speak a sale, invoice sent on WhatsApp | Why voice, and who it's for |
| 2 | I planned before I coded | — | The gaps found in the brief; money in kobo |
| 3 | No network? No problem | Making invoices offline | The database inside the browser; the upload queue |
| 4 | Setting up your shop | Sign-in, shop details, bank account | Phone codes and emails, and what broke for a tester |
| 5 | Your products, your stock | Products, stock going down as you sell | Invoice numbers, drafts that never get lost |
| 6 | A receipt they can keep | PDF, QR code, sharing | Making PDFs on the phone, the missing ₦ sign |
| 7 | Who owes you? | Part-payments, debts, polite reminders | Why "paid" is worked out, never typed |
| 8 | It heard "bucks", not "bags" | Voice with Nigerian names and prices | From phone dictation to a free speech model |
| 9 | Your evening report | Daily reports as sticky notes | Figures worked out on the phone, no paid AI |
| 10 | How did this week go? | Reports, PDF and spreadsheet | Fair comparisons; a spreadsheet safety fix |
| 11 | Keeping your data yours | Account settings, delete account | The security hole we found in our own app |
| 12 | Designing from feedback | The app then and now | Tester feedback rounds, and the logo journey |
| 13 | Finale: on your home screen | Installing VoiceInvoice like an app | Building the last milestone |

Scripts live in this folder, one file per episode (`ep01-script.md`, ...). The steps the showcase shows beside the phone are in `showcase/episodes.js`; keep them in step with the scripts.

## Before recording any episode

1. Double-click `showcase.cmd`. Wait until the app shows in the phone.
2. Sign in to the **demo shop** inside the phone (never your real customers: videos are public).
3. Press L for the vertical layout, then C to hide the controls.
4. Open the episode you're recording with its number key (1 for Episode 1).
5. Record the screen. Press → at each beat so the caption under the phone changes with you.

### The demo shop

Set up once, used in every episode:

- **Shop:** Kemi's Home Goods, invoice code KHG.
- **Products:**
  - Detergent (carton), ₦18,000, stock 20
  - Standing fan, ₦45,000, stock 6
  - Phone charger, ₦3,500, stock 3 (shows as low stock)
  - Rice (50kg bag), ₦78,000, stock 10
- **Customers:** Mrs Bello, Chidi Okeke, Ada Obi.
- **History:** a week of invoices, a few part-paid, so "Who owes you" and Reports have something to show.
