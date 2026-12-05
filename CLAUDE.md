# CLAUDE.md – RCL ERP mobile app (Flutter, Android + iPhone)

Read this first, then `README.md`. The same owner and rules as the Mechanical module (`rclerp/CLAUDE.md`), the Portal and the
Store; the short version:

## The owner and how to talk to him
* Sujit Mule, MD of Rachana Construction Limited (RCL).
* **Reply in Marathi (Devanagari).** Answer first. Simple. One step at a time.
* "adhi charcha kar" = discuss first, no code. "fkt check kr" = only check, change nothing.

## Rules
1. **Exactly what he asks, nothing extra.** He decides each step.
2. **Simple screens**, clear at a glance. Premium phone design from his three pictures (14-10-2026): own phone screens, not the web's.
3. **Live and business-critical:** the app uses the LIVE servers. No test entry is ever saved live. No push to `main` without
   his yes; a server change follows the server's own rules (Mechanical / Portal repos).
4. **Evidence, not claims:** the build (GitHub Actions) runs analyze, the tests and draws the screens – say plainly what was not
   run or not verified (a real phone, iPhone).
5. **Every command has a timeout.**
6. **Fix a thing everywhere it is used.**
7. **The repository is PUBLIC:** no secret, key, password, keystore or personal data in any file. The signing key and the
   store key live only in the private Supabase bucket / GitHub secrets.
8. Work arrives as a branch + pull request; he merges.

## The app's own screens – never the web's (asked 16-10-2026)
* "app madhe mala kuthunch web ui dista kama naye … ethun pudhe jewa jewa web war new kahi yeil app madhe pn te app version app
  ui pramane rahil": every page of the web is in the app as the app's OWN screens (same server actions, same checks, same
  access – the web UI and the server are not changed for it). **Whatever is added to the web from now on gets its app screen
  in the same piece of work.** No web view of an ERP page is shown in the app.

## How it is built
* No server of its own: the Portal (sign-in, sites, a ticket for Mechanical) and Mechanical's `/api/rpc` (the same actions,
  checks and access as the web page). See `lib/core/api.dart`.
* This computer (the assistant's) cannot download Flutter: the app is built and tested by `.github/workflows/build.yml`.

## The ERP Design System (04-12-2026, his brief: "One ERP. One Design System … every existing and future module, every page and every supported device")
* `lib/core/ds.dart` (`DS`) holds the app's side of the ERP's tokens – the same numbers as the web's `erp-design.css`: the spacing
  scale 4 · 8 · 12 · 16 · 20 · 24 · 32 (`DS.s1` … `DS.s8`), the page's padding (`DS.page(width)`: 14 phone / 18 tablet and unfolded
  phone / 22 computer), a card's padding (`DS.card`: 13 / 15 / 18), the gap (`DS.gap`), a control's height (`DS.ctl()`: 44 for a
  finger, 38 with a mouse – the Windows app), corners (`DS.rCard` 14, `DS.rCtl` 10), text sizes, `DS.columns(width)` and
  `DS.pageInsets(context)` (the safe area added). `test/ds_test.dart` holds them to the web's numbers.
* **A NEW screen** takes its spacing, paddings and heights from `DS` – never a number of its own; lays itself out by the width
  there is (`LayoutBuilder` / `MediaQuery`), not by a device's name; works from 280 (a folded phone's cover) to a wide window;
  keeps what was typed and where the person was when the phone is folded or unfolded; `SafeArea`; the keyboard never hides the
  box typed in; the person's text size is respected.
* **The screens of before keep their look** (the build draws and compares them – 113 screen tests); a screen moves to `DS` when
  it is next worked on, with its pictures drawn again in the same piece of work.

## Notifications and Google Play (3.196.0 – his brief "SKETCHLINE LION – FINAL PRODUCTION UPGRADE", 05-12-2026)
* **One notification engine – the Portal's** (step 24): `lib/core/notes.dart` (`Notes` – the phone registered with its install id,
  his list kept for offline, pending, counts, read only when its place OPENED – never on a tap alone; the live channel), `lib/core/note_kit.dart`
  + `android/…/NoteKit.kt` (what Android lets the app READ – verified or "Android does not let the app check this", never shown as fine;
  Android's own settings pages; where the app came from), `lib/screens/notes_screens.dart` (Notification Centre, the Pending Action
  Centre on Home, the Health Centre, the set-up), `lib/screens/note_layer.dart` (over every screen: register, set-up once, the version
  rule), `lib/screens/scan_link_layer.dart` `_note` (a pressed notification → its module's exact screen at its site, after the sign-in).
  Six Android channels (`sl_urgent` … `sl_announce`); one tag per notification (`n<id>`) – Firebase and the live channel never show it
  twice; the old 15-minute alarm is quiet while the Portal's push is on. No fake call, no full-screen intent for a notification.
* **Google Play** (`lib/core/play_update.dart`): Google's own in-app update – flexible when offered; IMMEDIATE only when the Portal says
  "required" AND Google Play offers it to this phone (never a lock-out while a build is in review). **The move from the APK to Google
  Play** is the Portal's switch (`app_config.migration`) and is OFF until he says so; an APK of 3.194 or before cannot show it.
* **The Play Store's file is the AAB only** (`play.yml`, his part 20): no new APK, no APK link, no APK announcement for it.
