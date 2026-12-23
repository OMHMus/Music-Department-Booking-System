# Music-Department-Booking-System

## Foyer display board (`display.html`)

A live, full-screen board for the TV in the Music Department foyer: today's Break and Lunch for every room, who is booked (first name + surname initial, or band name), closures, free Music Tech seats, and a QR code to the booking site. It switches to the next school day once lunch has finished.

* **Data:** calls the `display_board()` function in Supabase (`supabase/migrations/20261004_foyer_display.sql`) every 30 seconds. RLS on `bookings` is unchanged; the screen proves itself with a secret key that lives only in the TV's URL, never in this repo.
* **Open on the TV:** `display.html?key=<screen key>`. Options: `&refresh=30` (seconds), `&book=<booking site URL>`, `&night=0` (turn off evening dimming). Preview with sample data: `display.html?demo=1`.
* **Add / revoke a screen:** see the notes at the top of the migration. Check a screen is alive: `select name, last_seen from display_screens;`
* **Looks after itself:** keeps showing the last data (with an "Offline" warning) if the network drops, backs off and retries, reloads itself at 03:00 daily and after 30 minutes without data, keeps the screen awake, dims outside 07:30–17:30, and nudges the layout a few pixels every 5 minutes to avoid burn-in.
* **Session times** are in `SESS` in `display.html` and must match `SN` in `index.html`.

## Band invitation emails (`supabase/functions/band-invite-email`)

When a band leader invites someone, the booking site asks this Supabase Edge Function to email them: "*[pupil] is inviting you to join the band [band]*", with either "log in and open My bands" (they have an account) or "create an account with this school email" (they don't). The database function `band_invite_email()` checks the caller leads the band and the invite is still open, and limits re-sending to once every 10 minutes (`supabase/migrations/20261004_band_invite_list_and_email.sql`).

* **Email service:** [Brevo](https://www.brevo.com) (free plan, 300 emails a day). Set these secrets in Supabase → Edge Functions → Secrets: `BREVO_API_KEY` and `BREVO_SENDER_EMAIL` (a sender address verified in Brevo). Optional: `SITE_URL`.
* **Until those are set**, invites still work: pupils chosen from the list see the invitation in My bands, and email invites open the leader's own email app with the same message ready to send.
* **Redeploy after editing:** the deployed function must match `index.ts` in this folder.

## Kit inventory and gig kit lists (`kit.html`) – staff only

What the department owns, what state it is in, and what to take to each gig. **No pupil-facing part, ever:** don't link to it from `index.html` or `display.html`. The page file itself is public like the rest of the site, but it holds no data. Every `kit_` table refuses anyone whose profile isn't `role = 'staff'` (`supabase/migrations/20261222_kit_inventory.sql`).

* **Set up once:** run that migration, then `20261223_kit_repairs.sql`, in Supabase → SQL Editor, then open `kit.html` and log in with a staff account from the booking site.
* **Equipment** is recorded by *kind* ("Vocal microphone"), which is how lists match need to stock. Rows can be pasted from Excel, and everything exports to CSV. Condition changes keep a dated history.
* **Repairs** lists only equipment that is damaged, needs attention or has some of a batch unusable. Staff add a fix status and comments, signed and dated by the database and not editable afterwards. *Fixed* sets the equipment back to Good and takes it off the list.
* **Kit list** = players + ensembles + tech set-ups + changes for that gig, minus what the venue has. If acts play in turn, it takes the most any one act needs instead of adding them up. Kit that is broken, missing or on loan isn't counted, nor is kit needed by another gig on the same date.
* **Staff access** is given on the Staff tab. It is the same staff role as the booking site.
* `assets/vendor/supabase-2.45.4.js` is the unmodified browser build from npm (`@supabase/supabase-js`, MIT).
