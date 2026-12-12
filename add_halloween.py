#!/usr/bin/env python3
"""Adds the Halloween theme to an existing bakery catalog (index.html + setup.sql).

Safe to run more than once. It only touches the lines it needs, so your keys,
brand settings and any other edits in index.html are kept.
Usage:  cd ~/bakery && python3 add_halloween.py
"""
import sys, pathlib

HTML = [
 ('''  [data-theme="new_year"]   {''',
  '''  [data-theme="halloween"]  { --bg: 255 248 240; --brand: 188 74 8; --brand-dark: 138 50 4; --accent: 98 52 140; --soft: 252 233 212; }
  [data-theme="new_year"]   {'''),
 ('''    valentines: { label: "Valentine's",emoji: "💝", fx: "hearts",   badge: "💝 Sweetheart pick",  promo: "💝 Valentine's treats are here. Order a heart cake for someone special." }
  },''',
  '''    valentines: { label: "Valentine's",emoji: "💝", fx: "hearts",   badge: "💝 Sweetheart pick",  promo: "💝 Valentine's treats are here. Order a heart cake for someone special." },
    halloween:  { label: "Halloween",  emoji: "🎃", fx: "spooky",   badge: "🎃 Spooky special",   promo: "🎃 Halloween treats are here! Pre-order pumpkin cupcakes and spooky cakes." }
  },'''),
 ('''  const glyph = { snow: "❄", hearts: "♥", confetti: "■" }[kind];''',
  '''  const glyph = { snow: "❄", hearts: "♥", confetti: "■", spooky: "🦇" }[kind];
  const spooky = ["🦇", "🎃", "👻", "🦇"];'''),
 ('''  const n = window.innerWidth < 640 ? 12 : 22;           // fewer pieces on phones''',
  '''  const n = (window.innerWidth < 640 ? 12 : 22) * (kind === "spooky" ? 0.7 : 1) | 0;   // fewer pieces on phones (emoji are heavier)'''),
 ('''    s.textContent = glyph;''',
  '''    s.textContent = kind === "spooky" ? spooky[i % spooky.length] : glyph;'''),
 ('''      (kind === "confetti" ? `color:${palette[i % palette.length]};font-size:${rand(7, 12).toFixed(0)}px;` : "");''',
  '''      (kind === "confetti" ? `color:${palette[i % palette.length]};font-size:${rand(7, 12).toFixed(0)}px;` : "") +
      (kind === "spooky" ? `font-size:${rand(16, 24).toFixed(0)}px;--r:${rand(-25, 25).toFixed(0)}deg;--t:${rand(12, 20).toFixed(1)}s;` : "");'''),
 ('''  .fx-confetti { transform-origin: center; }''',
  '''  .fx-confetti { transform-origin: center; }
  .fx-spooky { filter: drop-shadow(0 1px 1px rgba(0,0,0,.25)); }'''),
 ('''<div class="grid grid-cols-2 min-[400px]:grid-cols-4 gap-2">${themeBtns}</div>''',
  '''<div class="grid grid-cols-3 sm:grid-cols-5 gap-2">${themeBtns}</div>'''),
 ('''font-weight: 700; font-size: .85rem; transition: border-color .15s, background-color .15s; }''',
  '''font-weight: 700; font-size: .8rem; padding: .4rem .2rem; transition: border-color .15s, background-color .15s; }'''),
 ('''  $("#adminLink").hidden = admin; $("#storeLink").hidden = !admin;''',
  '''  $("#adminLink").hidden = admin; $("#storeLink").hidden = !admin;
  $("#fx").hidden = admin;                       // keep the admin screen calm and easy to read'''),
]

SQL = [
 ("check (holiday_theme in ('none','christmas','valentines','new_year')),",
  "check (holiday_theme in ('none','christmas','valentines','new_year','halloween')),"),
 ("-- Who is allowed to manage the shop (filled in at STEP 6).",
  """-- Upgrade for shops set up before Halloween existed (does nothing harmful if already current).
alter table public.settings drop constraint if exists settings_holiday_theme_check;
alter table public.settings add  constraint settings_holiday_theme_check
  check (holiday_theme in ('none','christmas','valentines','new_year','halloween'));

-- Who is allowed to manage the shop (filled in at STEP 6)."""),
]

def patch(path, pairs):
    f = pathlib.Path(path)
    if not f.exists():
        print(f"  skip  {path} (not found in this folder)"); return 0
    s = f.read_text(encoding="utf-8"); done = skipped = missing = 0
    for old, new in pairs:
        if new in s: skipped += 1
        elif old in s: s = s.replace(old, new, 1); done += 1
        else: missing += 1; print("  !! could not find this part (edited by hand?):", old.strip()[:70])
    f.write_text(s, encoding="utf-8")
    print(f"  {path}: {done} changed, {skipped} already done, {missing} not found")
    return missing

if __name__ == "__main__":
    bad = patch("index.html", HTML) + patch("setup.sql", SQL)
    print("\nDone." if not bad else "\nFinished with warnings - send me a screenshot of the lines above.")
    sys.exit(1 if bad else 0)
