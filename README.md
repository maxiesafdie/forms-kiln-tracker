# Forms kiln tracker

A tablet web app for the Forms pottery studio. The owner tallies pieces as she unloads the kiln,
emails members receipts, and tracks payments. Members tap their name to see what they owe and pay by Venmo QR code.

- `index.html`: the whole app (plain HTML, CSS and JavaScript, no build step)
- `config.js`: Supabase project URL and anon key
- `schema.sql`: database tables, access rules (Row Level Security) and realtime setup
- `logo.png`, `qrcode.js`: logo and QR code library (qrcode-generator 1.4.4, MIT)

## Setup

1. Create a Supabase project and run `schema.sql` in its SQL editor.
2. Add the owner as an admin: `insert into admins (email) values ('owner@example.com');`
3. In Supabase, Authentication: add a user with that email and a password, and turn off new sign-ups.
4. Put the project URL and anon key in `config.js`.
5. Host the folder as a static site (GitHub Pages, Netlify or Cloudflare Pages).

## Access

- Anyone with the link can see member names, statuses and firing charges (no emails).
- Only a signed-in admin can see emails, tally pieces, send receipts, mark payments or change prices.
- On the studio tablet the admin side is also locked behind a 4-digit PIN.
