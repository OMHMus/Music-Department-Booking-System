# Sexey's Music: brand rules for the practice room booking system

These rules cover every client-facing part of the system: the booking site (`index.html`), the foyer TV board (`display.html`), the band invitation email (`supabase/functions/band-invite-email`) and anything new. They apply the **Sexey's Music Brand Rules** (December 2026) to this app. Where this file says nothing, follow those rules, then the Sexey's School Brand Guidelines (May 2021). If the code and this file disagree, change one of them so they match.

**Status:** Music Black was provisionally approved by the Head on 9 December 2026. SLT and marketing approval is still to follow.

---

## 1. Identity

| Element | Rule |
|---|---|
| Names | **Sexey's Music** (the sub-brand), **Sexey's School** (the school). Never "Sexeys". Page title: "Practice room booking". |
| Tone | Plain, warm and specific. British English, sentence case, 24-hour times with an en dash: `11:05–11:25`. |
| Signature element | The **gold stave**: five fine, evenly spaced Gold lines, wide and shallow. Used once per screen, under the page title in the Music Black band. No notes or clefs on it, never through the logo, never near lines meant for writing on. |

## 2. Logo

The final Sexey's Music logo artwork is not ready yet (it must come from the school's master files). Until it is, the app uses the **Sexey's School** crest and wordmark from `/assets`, as one lockup on white, top right of the header.

- `crest.png` + `wordmark.png` together: site header (54px / 38px tall), TV board footer.
- Never use the crest on its own, recolour it, or put it on Music Black (the white-wordmark version isn't available yet).
- Never retype the wordmark in a font.
- When the Music logo artwork arrives, swap it into the same places.

## 3. Colour

Every colour is a CSS custom property on `:root`. Use the variable, never a raw hex (emails are the only exception).

| Token | Value | Use |
|---|---|---|
| `--black` | `#1D1D1B` Music Black | The header band, primary buttons, selected and own bookings, badges, headings. |
| `--gold` | `#CDAC72` Gold | The stave, rules under black strips, free-slot borders, the active tab underline, focus rings on inputs, label text on Music Black. |
| `--grey` | `#575756` Text Grey | All body text. |
| `--gold-20` | `#F5EEE3` | Page background (light mode). |
| `--gold-40` | `#EBDEC7` | Borders and dividers. |
| `--black-80/60/20` | `#4A4A48` / `#777776` / `#D2D2D1` | Dark-mode lines, form field borders, hatching on closed or booked slots. |
| `--hl-green` / `--hl-red` | `#AFCA0A` / `#E4003A` | Campaign highlights, used only as dots, left borders and the destructive button outline. **Never as text colour.** |

Colours to avoid: maroon or the School red, purples and blues (Boarding), teal (Sixth Form).

**Contrast:** white on Music Black 16.9:1; Gold on Music Black 7.8:1; Music Black on white 16.9:1; Text Grey on white 7.2:1; Text Grey on Gold 20% 6.3:1. **Gold on white is 2.2:1: never use it for text.**

**Dark mode** (`prefers-color-scheme: dark`): page Music Black, panels `#2A2A28`, text Black 20%, selected and own bookings and primary buttons turn Gold with Music Black text.

## 4. Typography

No web fonts. The school's own typefaces, with fallbacks:

| Token | Stack | Use |
|---|---|---|
| `--f-head` | `"Palatino Linotype", Palatino, "Book Antiqua", "URW Palladio L", Georgia, serif` | Headings, room names, the date, the typed signature. Regular weight, sentence case. |
| `--f-ui` | `Arial, "Helvetica Neue", Helvetica, sans-serif` | Everything else. |

- Body 15px / 1.55 Arial in Text Grey; labels 13px bold in Music Black.
- Labels and navigation: Arial bold capitals, letter-spacing .12–.18em, 11–12.5px. Use sparingly: the band label, tabs, timetable column heads, black strip labels, badges.
- Times and counts use `font-variant-numeric: tabular-nums`.
- Trajan is for designed print only, not the app.

## 5. Layout and components

| Element | Rule |
|---|---|
| Header | White bar: account name and Log out on the left, school lockup on the right. Then the Music Black band: Gold label "Sexey's Music", Palatino h1, the stave. |
| Tabs | Arial capitals, no fill; the current tab has a 3px Gold underline. |
| Panels | White, 1px `--gold-40` border, 6px radius, no shadow. |
| Black strips | Confirm booking, induction, agreement, registration: Music Black header, Gold label, white Palatino heading, 3px Gold rule beneath. |
| Timetable | One panel: rooms down the side, Break and Lunch across the top. On phones each room becomes a row of two cells with the session name and time inside. |
| Week strip | Monday to Friday of the week shown; the current day is filled Music Black. |
| Buttons | Pill-shaped. Primary: Music Black, white text, hover Gold with black text. Secondary: outline. Destructive: red outline, black text, hover red fill with white text. |
| Inputs | 1px Black 60% border, 4px radius; focus is a black border with a 3px Gold ring. |
| Focus | `outline: 3px solid var(--focus)` (black in light mode, Gold in dark). Never remove it. |
| Status | Pills and chips are black text with a coloured dot: green done, Gold waiting, red missing. Messages have a 5px green or red left border and black text. |
| Footer | Centred, 12.5px: "Problem with a booking? Speak to a member of the Music staff." |

**Slot states** (identical on the site, TV board and legends):

| State | Look |
|---|---|
| Free | White, Gold border, black text |
| Selected / mine | Music Black fill, white text (Gold in dark mode) |
| Booked / closed | White with fine grey diagonal hatching, grey text on a white patch |
| Past (TV) | Faded to about 38% |
| Current session (TV) | 6px Gold outline |

## 6. Channels

**Foyer TV board (`display.html`):** fixed 1920×1080 stage. Music Black header with the Gold label, Palatino 76px title, clock and a 2px stave across the full width. Room names in Palatino; booked names in Arial bold 44px. School lockup bottom right in the white footer. Session times in `SESS` must match `SN` in `index.html`.

**Staff kit page (`kit.html`):** same tokens and components as the booking site, but for staff only. Never link to it from anything pupils see. Condition dots: green good, Gold needs attention, red can't be used or missing.

**Email:** table layout and inline raw hex. Page `#F5EEE3`, white card with `#EBDEC7` border, Music Black header with a 3px `#CDAC72` rule, Gold label "Sexey's Music", Palatino title, Arial body in `#575756`, Music Black pill button with white text. Redeploy the Edge Function after any change.

## 7. Motion and print

- Transitions only on button colour and border (.12s), inside `prefers-reduced-motion: no-preference`. Scrolling to the confirm panel is instant when reduced motion is on.
- Print hides the account controls, black band, tabs, steps, buttons, footer and messages.

## 8. Checklist for any change

1. Colours come from the tokens in §3; no new hex values.
2. Palatino for headings, Arial for everything else.
3. No Gold or campaign-colour text on light backgrounds.
4. New colour pairs reach 4.5:1 for text; checked in light and dark mode.
5. Free = Gold border, mine = Music Black, booked/closed = hatched, on every screen.
6. Works at phone width with a visible focus ring.
7. Session times, limits and rules match the Supabase functions and migrations (`WEEKLY_LIMIT` / `EXAM_LIMIT` ↔ `practice_check_booking`).
8. Committed to GitHub; any database part applied in Supabase and recorded in `supabase/migrations`.
