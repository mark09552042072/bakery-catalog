# Bakery / Cafe Catalog (mobile-first, one file)

A product catalog + admin panel for a small local business.
`index.html` is the **whole app** (Tailwind CDN + Supabase JS + vanilla JS). `setup.sql` builds the database.

**Live on the phone in 10 minutes:** 1) Supabase project -> 2) run `setup.sql` -> 3) make the owner login -> 4) paste 2 keys into `CONFIG` -> 5) upload `index.html` anywhere.

## Preview first (no setup)
Open `index.html` as it is. Until you add Supabase keys it runs in **Demo mode** with sample products.
Preview a holiday look with `index.html?theme=christmas` (also `valentines`, `new_year`).

## Setup

1. **Create a Supabase project** (free). Pick the region closest to your customers.
2. **SQL Editor -> New query**, paste all of `setup.sql`, press **Run**. Safe to run again.
   It creates the `products`, `settings` and `admins` tables, the public `product-images` bucket, the security rules (RLS) and live-sync.
3. **Create the owner login**
   - Authentication -> Users -> **Add user** -> *Create new user* -> email + strong password, tick **Auto Confirm User**.
   - Authentication -> Sign In / Providers -> Email -> turn **OFF "Allow new users to sign up"**.
   - Open `setup.sql`, change `owner@example.com` in **STEP 6** to the same email, select only that statement and **Run**.
4. **Copy the keys**: Project Settings -> API -> *Project URL* and the *anon / publishable* key.
   Paste them into the `CONFIG` block in `index.html` (search for `EDIT THIS BLOCK`, near the bottom of the file).
   Never paste the `service_role` / secret key into this file.
5. **Brand it** in the same `CONFIG`: `BUSINESS_NAME`, `TAGLINE`, `LOGO_EMOJI`, `FOOTER_TEXT`, `CATEGORIES`, and `MESSENGER_PAGE`
   (the part after `facebook.com/` on the shop's Facebook page).
6. **Publish** `index.html` on any static host: Cloudflare Pages, Netlify (drag and drop), GitHub Pages, or a Render static site.

## Using it
- Customers: the store at your site address. The small **Admin** link is in the footer.
- Owner: go to `your-site/#admin`, log in, then:
  - **Holiday theme**: tap None / Christmas / New Year / Valentine's. Every open visitor page changes live.
  - **Promo banner**: edit the text and tap Save.
  - **Products**: + Add, Edit, Delete, and the switch for In Stock / Sold Out. Photos are shrunk in the browser to 800px wide (about 60-150 KB each) before upload, and deleted from storage when the product is deleted.
  - **Holiday special** checkbox: the product shows a seasonal badge while a theme is on.

## For each new client
Make a new Supabase project, run `setup.sql`, create their owner login, change `CONFIG`, publish. Nothing else to edit.
Always set the domain and the Supabase account in the **client's** name.

## Security notes
- Visitors can only **read** products and settings. Only users listed in the `admins` table can write, so even if someone signed up they could not change anything. Keep sign-ups turned off.
- The anon/publishable key is meant to be public. The security comes from the rules in `setup.sql`.
- Photos: images only, 2 MB max per file (set by the bucket).

## Good to know
- **Messenger pre-filled text:** Facebook does not always fill the message box from a link. The button also copies the order message so the customer can paste it.
- **Tailwind CDN** is convenient for small sites. For a very busy site, later replace it with a built CSS file.
- **Free Supabase projects can pause** after about a week with no activity (check Supabase's current rules). Open the site or the admin panel now and then.
- Tested with a stand-in for Supabase (browser logic) and with the SQL on a local PostgreSQL. Please do one real run-through on your own project: log in, add a product with a photo, switch a theme, open the store on a second phone.

## Upgrading an existing shop to the new storefront
1. In Supabase SQL Editor run: `alter table public.products add column if not exists is_featured boolean not null default false;`
2. Replace `index.html` (keep your keys with `python3 upgrade_screen1.py index.html index_new.html`).
3. In Admin, tick "Show in Fresh today" on products for the top strip. Set `HOURS` in CONFIG (or `null`).

## Illustrations (assets/ folder)
`index.html` loads pictures from the `assets/` folder next to it: `cafe_scene.webp` (login), `theme_none/christmas/new_year/valentines/halloween.webp` (admin theme picker), `empty_search.webp` and `error_menu.webp`. Upload the whole folder with the page. If a picture is missing the page still works and shows a simple fallback. Change `ASSETS` in CONFIG if you keep them elsewhere. For a new client, swap the files (same names). Set `SUPPORT_LINK` in CONFIG (for example `mailto:you@example.com`) to show "Need help? Contact support" on the login screen.

## Banner and tagline (editable from Admin)
Admin -> "Banner & tagline": choose or replace the top picture (wide, about 1600 x 600; it is compressed automatically) and type a new tagline. Both change live for every visitor. Leave the tagline empty to use the default from CONFIG. Existing shops must run the latest `setup.sql` once (it adds the `tagline`, `banner_url` and `banner_path` columns). Until then the site still works, it just can't save a banner.
