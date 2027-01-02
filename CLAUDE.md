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

## 3.197.0 – his brief "SKETCHLINE LION – URGENT PRODUCTION IMPROVEMENTS" (06-12-2026)
* **"Attendance is ON" only while he is on duty** (`lib/core/hr_track.dart`): the location for HR (Android's "Attendance" mark) runs only
  while rcl-hr's `myTrack` says he is on duty by the attendance page's own measure (rcl-hr `day.js` `stand` / `openUntil`, its PR #172 – the
  server side was the root cause: an IN left open or a day closed by its auto-out counted for 36 hours) and stops BY ITSELF at the end the
  server gave (`until`) – also with no network. The app opened again asks the server first (`resume` → `sync`); only with no network does
  the kept state count – never after its end, never another person's, never a day closed by its shift (`attend.dart` `closedByShift`),
  never without the location notice allowed, never after "Sign out of HR". 401 / 403 / no HR: stopped at once. `stop()` lets the GPS go
  FIRST, then sends what waits. "Sign out of HR" (`hr_me.dart`) and sign-out stop it.
* **The notification set-up, one step at a time** (`notes_screens.dart` `NoteSetupScreen`, `note_kit.dart` `setupSteps`): only what this
  phone still needs – allow (Android's own dialog), the urgent / approvals types, the background, the battery (only on the makers that stop
  apps – `batteryHard`), the maker's auto-start (`makerStart`), Google Play's auto-update (Play installs), a test that must REACH this phone
  (`Notes.arrived`). Android's own – most specific – page; back from it the phone is read again and a done step moves on by itself. Shown by
  itself once and only when something is to do (`note_layer.dart`); afterwards only the ONE required setting that went off is reminded (at
  most once a day, "Don't remind me" per kind). Nothing blocks the ERP. Never "verified" for what Android does not let an app read: the
  lock screen (only "hidden by the channel" can be read), the maker's auto-start, Play's auto-update ("You said it is on"); the sound is
  "Verified" only with the channel, the ringer and the notification volume read (`NoteHealth.rings`). The app never asks for the "ignore
  battery optimisations" permission.
* **No "Notification settings" anywhere in the app** (his words of 06-12-2026: "app madhe notification setting nawach tab deu nako je kay
  karaych permission magun set kraych aahe jr app la samjle ekhadi setting off aahe tr app swata prt user la on karyala sangel pn notification
  setting as app madhe kuthe nahi disnar"): no row in Me / HR Me, nothing in the Notification Centre's menu – the Health Centre's screen has
  no way in. The app asks what it needs by itself (the set-up once, only when something is to do) and reminds of a setting that went off.

## 3.198.0 – his briefs "HR APP – NEW UI IMPROVEMENTS" + "ADDITIONAL REQUIREMENTS – HR HOME, DYNAMIC ACCESS CONTROL AND MY REQUESTS" (06-12-2026)
* **HR Home's Quick actions** (`hr_shell.dart` `_quick`, under "This week", above the tiles – his pick "2"): Approvals, Smart Onboarding,
  My Requests – each ONLY when rcl-hr `myQuick` says he may use it now (never shown greyed out), with what waits for HIM. Asked at every
  reading of Home (opening, back to the front, after a page) and when a notification comes (`Notes.i.changed`); never kept on the phone –
  a power taken away hides its card at the next question, the cards close up; a part the server could not say (`ok: false`) keeps what was
  shown. A page whose access was taken away while open closes and says so (`hr_office.dart` `leaveIfRefused`, a 403). Approvals and
  Smart Onboarding are no longer pills of Me (they were shown to everybody). The Approvals page also lists his team's leave / day-set-right
  that are not on an Approval Workflow (`teamLeaves` / `teamRegs`).
* **My Requests** (`my_requests.dart`): his leave, regularization and punches from outside (`myRequests`, `myFlows`) – counted, filtered
  (All / Pending / Approved / Rejected / Cancelled / Leave / Regularization), by month; one request: where it stands and with whom, the
  reason, its papers (opened inside the app), every step with its remark. A notification of his request opens it (`scan_link_layer.dart`).
* **My documents verified by Lion** (`my_docs.dart` – his rule: "attached ha word use nko krus verified asa word use kr"): To verify on top
  (Not uploaded · Upload again with the reason · Not verified – uploaded before), Verified below; **Verify = upload – Lion reads the file
  FIRST** (`myDocVerify`): not readable / another paper → nothing saved, the reason at once (three languages) with what to do; right → saved
  and Verified ("Verify next"); Lion switched off → saved, "Not verified". The same for his photo (`setMyPhoto`) and the first-papers gate
  (`docs_gate.dart`); an HR server of before: attached as before (`verifyOrAdd`). The viewer (`FileViewer`): inside the app, full screen,
  pinch / double-tap / − + zoom, swipe, thumbnails, loading and "could not be opened – Try again", Download only of his own paper; a PDF's
  pages drawn by Android's PdfRenderer (`core/pdf_pages.dart`, `PdfKit.kt`, channel "sl/pdf") – the file kept in the app's cache only while
  it is open; a file reached only by its link of 5 minutes.

## The 3.198.0 patch (Shorebird) – Smart Onboarding of the new kind; the test notification's states (06-12-2026)
* His briefs "SMART ONBOARDING REDESIGN …" / "REMAINING REQUIREMENTS AND FINAL DECISIONS" (the 15 pictures; "HO BAKI KAM EK SATH CHALU KR"):
  Dart only – no new icon, asset, plugin or permission (a patch refuses them). **The start** asks site, department / designation (or a new one,
  with its category) and the monthly CTC when the server says `v: 2` (rcl-hr `onbSetup`); **the employee** sees what he joins as, "Review &
  submit", Lion's refusal of a wrong paper / the same file in his language (nothing to save), a PDF read too, the exact sentence after Send;
  **the office** gets the counts of the site and, for an onboarding of the new kind, `lib/screens/smart_verify.dart` (a part of
  smart_onboard.dart): paper by paper (the original with pinch, "Open original" in the app's FileViewer, what LION read, Request correction,
  Save progress, Verify & Next), the work (department, designation, joining date, project, work locations, reporting manager), the salary
  DRAFT (only for who may see salaries), the summary and Send / Approve / Revert / Reject. An onboarding of before keeps its screens.
* **The test notification** (`notes_screens.dart`, `notes.dart` `testReady` / `registerAgain`): "Getting this phone ready…" until the Portal has
  THIS install with its Firebase address (registered again every 9 s, up to 60 s); the Portal sends the test only to this phone (rcl-portal
  `test` with `install_id`); "Sending… Google accepted it at …" – "Received on this phone in … s" ONLY on the phone's own report
  (`Notes.arrived`) – "Delayed – not received after 60 s" with Retry. Nothing local is faked.

## 3.199.0 – no more Shorebird for the Play Store's app; quiet network screens and automatic recovery (06-12-2026)
* **Shorebird stopped (his word of 06-12-2026: "shorbird purn use krayche band kruya karan … ekda app open kra band kara … tya peksha play
  madhun proper aab push kru"):** a patch reaches a phone only at the opening AFTER the one that downloaded it – he does not want that. The
  Play Store's bundle is a plain Flutter release build (`play.yml`: `flutter build appbundle` – no Shorebird); every change goes out as a new
  version through Google Play (he uploaded the bundle himself until 17-12-2026 – see "Google Play's beta" below). No new patch is made (`patch.yml` stays, unused). 3.199.0 carries the
  Smart Onboarding / test notification patch and this work.
* His decisions after the network analysis ("samanya Employee kiva Manager la Server Slow, Response Time, Milliseconds, Portal Error … disu
  naye"; "Diagnostics fkt Super Admin ani … adhikrut Testers na"; "Configuration Portal madhun"; "fkt Error lapvu nakos … Automatic Recovery";
  "prathama Testers"): **`lib/core/net_cfg.dart`** (`NetCfg`) – the Portal's step 25 settings from `options.net` / `me.net` (+ `diag`),
  clamped to the same limits, kept on the phone; `rollout` off (the default – everything exactly as before) · testers · all; `on` = the new
  behaviour here (with "testers" also for who sees the diagnostics – the Super Admin is not made a tester, which would open the beta
  copies of the modules for him); `tech` = the chip / sheet / technical lines shown (off, or a Super Admin / a person named).
* **What a person sees (`lib/ui/net_chip.dart`, `lib/core/net.dart`):** with it on – no chip, no sheet, no "Server slow / not answering /
  Reconnecting / Slow network" for anybody but `tech`; ONE line for everybody, only when the internet is really gone (a request found no
  connection AND Android's check failed) and it held `offline_hold_s` ('quiet' – his words, three languages), checked again every
  `offline_check_s`, gone at once when it is back; the "refreshing… / Live · just now" lines are not shown ("not live" stays). Requests made
  in the background are written down, never shown in front. No small request to the Portal but for `tech` (`probe_s`). "Slow" by the Portal's
  thresholds (Mechanical its own).
* **Recovery (`lib/core/api.dart` `_send`):** a request that NEVER LEFT the phone (`NetErr` dns / refused / unreachable / connection timed out /
  TLS – `neverSent`) is sent again whatever it is; one that may have reached the server only when `safe`: the Portal's reads (`me`, `options`,
  `waState`, notify's reads, ads `live`, pay `mine`, a ticket, the company), HR's reads (`_hrSafe`, checked in rcl-hr – no write) and HR's
  `punch` (kept once by its `client_id` – act_attend.js); a 503 of a safe one too; at most `retries`, waiting `backoff_ms` × 1, 2, 4. Never a
  leave, regularization, approval, upload or onboarding step after it may have reached the server – the words say "may not have been saved,
  check first". A timeout is never sent again. A dead connection (closed / reset), the app back after `fresh_after_s` in the background or the
  setting switched: new connections (`Api.freshConnections` – a client given by a test is never replaced); with it on a connection that does
  not open in `connect_s` is given up (`HttpClient.connectionTimeout`). Mechanical's own retries with its request number are as before.
* **Diagnostics:** every failure (its kind), slow answer, recovery ("back after n"), retry, new connections and offline / online in
  `NetMonitor.log` (`log_max`; the server's key and the path's last part only – no address, no data); the sheet shows them with "Copy".
* Tests: `test/net_quiet_test.dart` (the settings, the kinds, what is shown, the background, the probe, the retries – a punch twice with the
  same number, a leave never; off = as before) + its pictures `net_signin_before / after / offline`, `net_hr_home_before / after`,
  `net_sheet_diag` (tag golden).

## 3.200.0 – Me as his picture; My details he fills; the punch's own look; signed out when he left (06-12-2026)
* **Me** (`hr_me.dart`, his picture: "mi ata jo photo disala tevdhech gosti thev … check update last update he ekatch kr"): the pencil on his card
  (My details); My record: My details · My documents · Company policies · My team / Our team (one sign – a choice when people report to
  him); Company (HR office only): New employees · Transfers · Release phone; App: Language · E-mail & password · Privacy · Your modules
  (· Change site where it was) and ONE App update card (version, last update → What's new, Up to date / New version, Check now; the Play
  Store's app: Google Play asked, its auto-update help in the card). The reminders' switch, "Last update", "All notifications" (Home's bell)
  and "Auto update" pills are gone.
* **My details – he fills his own** (`my_details.dart`, rcl-hr `myProfile` / `myProfileSave` / `myRowSave` / `myRowRemove` – the server takes
  only his keys): how many are his to fill, "Fill now"; his parts (My profile · PF, ESIC & bank) with Edit; under each detail "I don't know"
  (the HR office fills it) and "I don't have it" (a name / number / date only); a list's sheet has "I don't know" too; the bank goes for
  approval ("waiting for HR approval"); Family / Education / Experience / Skills – he adds, the office's rows locked; the office's details
  locked, a compulsory one still empty "Pending from HR". An HR server of before: My details reads as before.
* **The punch's own look** (`punch_look.dart`, his words: "one moment madhe animation … professional"; "circle madhe any object ale tr sign in
  nahi honar proper face ch yeyla hawa … face scan nahi … mala fkt face haway"): the one-press punch's wait – a radar over his place and the
  steps (his day → his place → the selfie → marking, his face shown while it is marked); the selfie – everything outside the oval darkened,
  ML Kit on the phone says only whether a face fills the oval (one face, its size, where, its turn – never WHO): no face / an object / two
  faces / too far / turned – the button stays off, nothing taken; a face – the ring fills and it is taken by itself; the photo read again and
  only the face kept (`selfieFromPhoto`). The face finder not there on a phone: the button takes the photo as before. The face check of the
  sites that have it (`face_screens.dart`) is as before.
* **Outside his work place** the Attendance page's "Slide to mark IN" is not shown ("Punch in from here – with reason" is); the place is
  read again by itself every 20 s while the page is in front (and when he comes back to the app or pulls the page down) – inside again,
  the slide comes back (`attendance.dart` `_recheck`; nothing shown while it reads).
* **Relieved / deleted in HR** (rcl-hr → rcl-portal `api/hr-left.js`): his sign-in is switched off; the app signs him out when it comes back
  to the front (`Session.stillSignedIn`, at most once a minute) or when a ticket is refused (`Api.onSignInGone`).
* Tests: `test/punch_look_test.dart`, `test/my_details_test.dart`, `test/left_signout_test.dart` + pictures (tag golden).

## 3.201.0 – Smart Onboarding step by step (06-12-2026, his approved pictures: "ok he final aahe")
* `lib/screens/smart_verify.dart` (`SmartVerifyV2`), as the web (rcl-hr PR #183): **who verifies** – one step a paper attached · Work · Salary
  (only for who may see it) · Send; **who approves** – Papers · Work · Salary · Approve. "Step X of N – … · Next: …"; each step shows what is
  done ✓ and "Still left in this step (n)"; "Next" (`sv-next`) opens only when nothing is left; a later step is not opened (`sv-step-<k>`);
  "Save as draft" (`onbVerify` `verify: false`, `onbWork`, `onbSalary`, `onbSeen`). What a paper must carry comes from the server (`need`); the
  approver's "I have seen …" is the server's (`seen`, `onbSeen`); what is left for him is the server's (`todo`). The step he was on is kept
  while the app runs (`_svAt`). "+ Add a new project…" in the work step (`project_new`).
* **Approvals** (`hr_office.dart`): a flow of a Smart Onboarding (`smart` in the card) opens `SmartOpenScreen`; a person who may not open
  its steps (a My HR person named on a step – 403) gets the Approvals' own screen (`refused`). An app of before: its Approve of a new-kind
  onboarding is refused by the server with where to do it.
* Tests: `test/smart_onboard_test.dart` – "(v2 steps) who verifies …", "(v2 steps) who approves …".

## 3.202.0 – the SMS code read by itself (07-12-2026, his words: "user la otp thoda late yetoy check kr … otp auto fetch banwaych aahe user la otp takaychi garaj lagu naye otp ala ki lagech app auto fetch krel otp fill krel login krel")
* **The late code was measured first:** the Portal hands it to MSG91 in under a second and MSG91 took all 40 SMS of 4 days at once (0.1 s);
  the wait of a minute this morning was after MSG91 (its route / the operator) – nothing of the app or the Portal to fix.
* **`android/…/SmsKit.kt` + `lib/core/sms_code.dart` (channel "sl/sms")** – Google Play services' `play-services-auth-api-phone`, NO SMS
  permission, no other message ever read: after "Send OTP" (and "Forgot password?" by the mobile number) the app waits for ONE SMS for 5
  minutes – **SMS User Consent**: Android asks "Allow LION to read this message?" (one tap; works with the DLT template of today); **SMS
  Retriever** (no tap) only when the Portal says the SMS carries this install's 11-letter hash (`smsSend` `app` → the answer `auto: 'hash'`
  – the Portal's `MSG91_HASH_VAR` with a DLT template that has it). Only Google Play services' own "Allow" screen is opened (no intent that
  hands out a file). The six digits go into the boxes of the card they were asked for – the sixth checks by itself and he is in; "Forgot
  password?": its code box (the new password is still his to type). Another card, "Change", signed in: not listening. A phone without it
  (no Google Play services, "Deny", 5 minutes): typed as before. iPhone: the keyboard's own "From Messages" (`AutofillHints.oneTimeCode`).
* Tests: `test/sms_autofill_test.dart` (the code filled and signed in, no tap with the hash, nothing after "Change", typed as before, Forgot
  password).

## 3.203.0 – edge-to-edge on every Android version; one skeleton for the app; the party's bill without the debit; two BOQs (08-12-2026)
* His brief "Sketchline Lion – Android Compatibility आणि Skeleton Loading" (both Play Console warnings): **edge-to-edge on every Android
  version** – `MainActivity.kt` `enableEdgeToEdge()` (androidx.activity), `lib/ui/sys_bars.dart` (`SysBars`: both bars transparent, no colour
  ever given to a bar, the icons by what is under them, the three buttons' own backing kept – contrast enforced); every screen keeps its
  content clear of the bars by Flutter's insets; **every sheet** through `showSheet` (`lib/ui/widgets.dart` – a SafeArea at its bottom).
  The web view plugin's deprecated `Window.setStatusBarColor` (InAppBrowserActivity) is called only below Android 15 – `third_party/
  flutter_inappwebview_android` (1.2.0-beta.3 with that one guard, `SKETCHLINE_CHANGES.md`; `pubspec.yaml` dependency_overrides).
* **One skeleton** (`lib/ui/skeleton.dart`): a screen's FIRST load shows the shape of what comes (list, cards, table, dashboard, profile,
  form, detail, tiles) – one shine a block, still with "Remove animations" and after 30 s, dark bones on a dark screen, one "Loading" for
  TalkBack; never a spinner in the middle of an empty page. **A refresh keeps the data** (the bones only while there is nothing AND no
  error). An action keeps its own progress on its button (OTP, punch, upload, onboarding, verify, leave, approvals, pay …). A NEW screen
  uses `Skeleton.*` / `SkeletonList` for its first load.
* **The bill (Mechanical update-325):** "The party's own bill" – without the debit: D = A, GST / TDS on A, Other debit L, Net payable M
  (`core/bill.dart` `mbTotals`, `billPf`, `billPay`, `pfTable`; the Abstract, the Tax Invoice of A, the Debit Note "in line L").
  **Vendor BOQ (update-326):** a machinery Item-wise in another open BOQ can be ticked for other works (`boqOthers`, `boqTaken`, `boqShared`).
* Tests: `test/skeleton_test.dart`, `test/edge_test.dart`, `test/party_full_test.dart`, `masters_test` (two BOQs), `screens_test` "(3.203.0)
  skeleton" (+ picture `s203_skeleton_list`). `FakeServer.holds` / `failOnce` – a Mechanical action that waits / fails once.

## 3.204.0 – Regularize a day: open until the month's salary is paid; the month's limit said before Send (09-12-2026)
* rcl-hr PR #187 (his words: "REGULARIZATION LIMIT HAWAY EMPLOYEE 3 … 3 NANTRCHE DIRECT HEAD OFFICE HR KADE"; "jo parynt salary paid hot nahi
  to prynt regularization on asel tya month sathi"; "ata jo ui ux aahe te change kru nko"): myMonth says `reg` – the month closed (`why`: paid /
  approved), his requests of it (`count`), the `limit` and who the next one goes to (`next_to`). **"Regularize a day"** (`attend_reqs.dart`)
  asks it when the form opens and when a day is chosen: past the limit the usual line gives way to "Your 4th request this month. The first 3 go
  by the usual steps – this one goes to (name)." (`reg-over`); a closed month: why, no Send (`reg-closed`). **The month** (`attendance.dart`):
  a closed month has no "Regularize" – why, under the day (`att-closed`); Home's "has no punch" note not for a closed month (`hr_shell.dart`).
  An HR server of before (no `reg`): everything exactly as before. Nothing else of the look changed. The papers ON / OFF switch of the same
  day needs nothing in the app (the server stops asking).
* Tests: `test/reg_limit_test.dart` (the real Attendance → month → day → form) + pictures `s204_reg_over`, `s204_reg_closed` (tag golden).
* **A site Mechanical has not set up opens in HR** (his words of 09-12-2026 with a picture of "This site is not set up (TSP)": "je modual chalu aahe
  tyat gheun jaude … error ale tr ka ale he pn samjaw … web warun site open hote HR madhun mg app amdhe pn hoyla haw"): the Portal of the same day
  lists Mechanical / the Store only where Mechanical is set up (rcl-portal `lib/mechsites.js`, Mechanical update-327); for a list kept from
  before, `Session.chooseSite`: Mechanical's "This site is not set up" or the Portal's `noaccess` (`mechNotThere`) → the site opens in HR with
  Mechanical and the Store left out of it; nothing else there → back to his sites with why (`mechNotThereWords`), the site off the list.
  Test: `test/site_no_mech_test.dart`.

## 3.205.0 – the time to upload the papers (10-12-2026, his words: "mi to on krel but to saktiicha nasel to pop up close krta yeil … 7 days aso ki ji mi set krel mg te all aso ki specifici user sathi"; "je document nhiye tech show krel uploaded and verified documnet upload list mdhe nasel")
* rcl-hr `lib/paperstime.js`: where the HR office set a time (days for everybody from a date – a new employee from his joining date – or a
  person's own last date), `myGate` never holds the app (`required` false) and says `ask`, `time` (last, left, over), `todo` (ONLY what is still
  to upload – a paper Lion says is not that paper: "Upload again") and `words`. **`lib/screens/papers_time.dart`** (`DocsGateHost`): the sheet
  over the open app at its opening and when it comes back after 30 minutes or more – the days left, the papers still to upload, "Upload now"
  (My documents; back – asked again, nothing left = closed) and "Later". After the last date: "IN / OUT is stopped" – it still closes; the
  attendance page shows Lion's card with the server's words (myDocCheck held + warned) and a punch is refused (403 "docs") – as an app of
  before shows it. No time set: the gate of before. The morning's reminder is the server's (`doc_pending` → My documents). What's new 24.
* Tests: `test/papers_time_test.dart` (only what is still to upload, Later, after the date, no time = the gate) + pictures `s205_papers_time`,
  `s205_papers_over` (tag golden).

## 3.206.0 – the Smart Log Book: a vehicle for the driver's HR shift; "Log Book pending" (11-12-2026, Mechanical update-328)
* His words: "smart log book … shift wise vehicle auto disconnect hoil ani pending madhe disel ki tya gadich log book complete krne pending aahe …
  log book ani smart log book 2 ni weg wegle aahet"; his answers: either one completes it, 30 minutes after the shift, no HR shift = as today,
  drivers: Smart Log Book only. The server lets the vehicle leave him 30 minutes after his HR shift ends (rcl-hr `api/mech-drivers` `{ shifts }`).
* `smart_logbook.dart`: an ask with `complete` (that custody) is shown as **"Log Book pending – <vehicle>"** with **"Complete the Log Book"**
  (`slb-pend-<id>`, `slb-complete-<id>`) – free and on duty – opening `CloseShiftScreen(late: true)` of THAT custody (its day and shift; the
  GPS of today's vehicle is not stopped by it); the other asks as before. On duty: **"Yours until HH:MM"** (`slb-until`) when the server says
  `until`. The words of "stays with you until …" say the shift. A driver with the Smart Log Book only (Log Book No access) works as 3.143.0.
* Test: `test/screens_test.dart` "(3.206.0, Mechanical update-328 …)"; `FakeServer.vlPend`, `vlUntil`. What's new 25.

## 3.207.0 – a Monthly rent on a 26-day month (12-12-2026, Mechanical update-329)
* His words: "kahi machinery month wise astat day 30 ale tr 30 ani 31 ale tr 31 but kahinch 26 days cha month asto … te mala set krta yaw ata
  sadhya saglenche month wise select rhude"; his answers: each line / Monthly item, the month's own days or 26, never more than the Monthly rent.
* `core/masters.dart` – `BoqLine.mdays` / `BoqItem.mdays` ('' = 30 / 31, '26'), read, copied ("same terms") and SENT (a Monthly line / item says it
  – the server keeps 26 only when the field is not sent at all, for an app of before); `boqMdText` " (26-day month)" in the BOQ's words.
  `screens/boq.dart` `_mdays` – "Days in a month" under a Monthly line's rate and a Monthly item's rate.
* The bill (`core/bill.dart` `mbMachine`, `lb_print.dart` `itemDaySegs` – the web's rule: a day = the rent ÷ 26, the days after the 26th paid day
  of a calendar month not paid – per line / item and month in `itemHrs` '_26|…'), its warning (`cut26`), the Log Book print (PAYABLE AMOUNT,
  DAILY RATE ÷ 26). What's new 26.
* Test: `test/boq_26days_test.dart` – the app's bill against the web's own (`test/fixtures/bill/web_26days.json`, made by the web's mbMachine in
  Mechanical's in-memory harness on made-up data), the warning, the Log Book print, the form's model.

## 3.208.0 – the bill says how it is counted (12-12-2026, Mechanical update-330)
* His words: "ethe mala working days kiti rate total same calculation disawet gst kiti tds kiti jas bill war diste tas image banaw"; his picture
  approved: "banaw". The web's step 3 of Machinery Billing (App.html `mbwCalc`, `mbwDays`) and the app's bill card alike.
* `screens/billing.dart` `_calcBox` (key `mb-calc-<i>`), `_taxHow`, `_netHow`: each machinery with its Log Book days (Day · Night · Idle – paid or
  not · Holiday / Breakdown); each line's days / qty × rate = amount (a Monthly rent ÷ its month's days or ÷ 26 – a month stopped at 26 said); a
  BOQ item with no work as 0; Workdone (A); the value for GST and TDS (A − B − C, or A – the party's bill); CGST / SGST % × value; TDS % × value;
  the net payable's working. Words only – the figures are the bill's own (`mbMachine`, `mbTotals`). What's new 27.
* Test: `test/screens_test.dart` – the bill of the screens test (A 9,000 − B 3,458; TDS 2 %) shows its working.

## 3.209.0 – AM / PM under every time box (12-12-2026)
* His words with a picture of the web's Log Book: "ya madhe am pn dakhaw time format asel tr am pm yeyla haway"; his answers: the box as it is,
  the time chosen written under it as 09:30 AM; every time box of the ERP. `lib/ui/widgets.dart` – `ampm('13:30')` = '01:30 PM' and `AmPm(box,
  time)`: the time under its box (nothing while it is empty; `fill: false` keeps a button's own width). In it: the Log Book's From / To and the
  tanker's Dispatch / Unload (`logbook.dart`), Edit Log Book's From / To / In / Out and a tanker's trips (`log_edit.dart`), vehicle booking
  (`vehicle_booking.dart`), the fuel average mail's hour (`avg_actions.dart`), the Settings' shift starts (`admin.dart`), the Super Admin's day
  start (`super_admin.dart`). **A NEW time box goes in an `AmPm`.** The value and what is saved as before. HR's time sheet shows AM / PM already.
  What's new 28. Test: `test/ampm_test.dart`.

## 3.213.0 – a site's modules ON / OFF (14-12-2026, the Portal's Sites → the site → Modules; Mechanical update-338)
* His words: "mi kontya hii site sathi mechanical enable kru shaku as baanw pratek weli mi sql run nahi krnar ek setting konte site la konta modual
  deycha ki nahi only on and off as thew on mhanje chalu of mhanje non actice off kela ki data safe rahil".
* `super_admin.dart` `SaSiteModsScreen` (Super Admin → Sites → the site → Modules, key `sa-st-mods`): each live module with its switch (`sm-<key>`),
  asked first (what ON / OFF does), the Portal's `siteModsGet` / `siteModSet`; Mechanical / the Store ON on a site with no database of theirs: the
  site's own part is made in the one database – "still being made" is asked again by itself (up to 5 times). What's new 32.
* Test: `test/screens_test.dart` (the Super Admin's site screens) – `FakeServer.siteMods`, `siteModPending`.
* `ui/goo_toast.dart`: a message taken away by a new one and ending its own time in the same frame was removed twice (Flutter's "An OverlayEntry
  should be removed only once" – the screens test of the switches hit it); each entry is removed once (`_gooRemove`).

## 3.214.0 – HR Home, the bar with a menu, a graphite dark mode (14-12-2026, his approved pictures)
* His words: "first employee ch name nit ani purn disaw … punch in ch jo tab aahe tyala thode small kr … my work location madeh map left side la
  asel ani right side la locations name astil te tyach tab madhe slide … quick action … ek line madhe … card names small kr ek size thew … for you
  section premium"; the bar – his pick "G" ("me button kadhun three line menu section"); the menu full screen ("pratek card che size same aswi text
  same aswet") and then his own picture ("ha three line war click kel ki same as it is ani ajun normal premium" → Menu_premium, "yess"); the dark
  mode "proper dark premium … grey mix", the gold not too bright. Look only – every server action, check and page as before.
* **HR Home** (`hr_shell.dart`): the whole name (2 lines, 20 → 15 to fit – `hh-name`); the dial at most 208; My work locations – a small map on the
  left (`hh-map-open`, `PlacesMap(tall: true)`) and the places beside it, sliding inside the card (`hh-locs-list`, `placeRow(compact: true)`);
  **Quick actions in ONE line** (`hh-quick`): Approvals · Smart Onboarding · My Requests (only as rcl-hr `myQuick` says, as before) · Leave ·
  Regularize · Documents · Salary slip – one width each, ONE size of name (the biggest, 11 → 7, at which every name stands whole in two lines),
  what waits as a red count (`<key>-n`); the tiles of before are gone (their counts are the badges); For you (`hh-for`) – premium strips.
* **The bar** (`_nav`, `hr-nav` 60): Home · Attendance · Leave in one pill – the page open is a capsule with its name; the menu is its own round
  gold button (`nav-me`: ☰, ✕ while open, a red dot when a paper or a policy waits). The menu opens over the page he was on and closes back to it
  (`_openMenu` / `_closeMenu`; ✕ of the menu `me-close`; the phone's Back – `PopScope`).
* **The menu** (`HrMeTab`, `hr_me.dart`): a navy head (graphite in the dark) with a bridge in thin gold lines, his photo (`me-face`), name, designation
  · code, site, "My details" (`me-details`); My documents (`me-docs`, Home's words – `docsLine`) and Company policies (`me-policies`) over its edge;
  Company – round signs of one size (`me-team` / `me-ourteam`, `me-newemp`, `me-transfers`, `me-phones`); Settings – rows (`me-lang`, `me-account`,
  `me-privacy`, `me-mods`, `me-site`, App update `me-update` – a touch checks); Sign out (`me-out` / `me-hr-out`). Not in it any more: the profile's %
  and the person he reports to (`me-pct`, `me-boss`, `me-edit`).
* **Dark** (`ui/hr_skin.dart` `Sk.gold`): graphite (bg 0xFF121214, card 0xFF1E1E21), the gold muted (`sk.fill` → `Sk.goldQuiet` in the dark); no blue
  on any HR page. The sign-in and the splash keep their approved look. What's new 33.
* Test: `test/screens_test.dart` – the HR tests (the one-line dock, ☰ / ✕ / Back, the menu's keys).

## 3.215.0 – Lion Ask through the Portal's one door (14-12-2026)
* His briefs "MASTER PROMPT – COMPLETE ERP INTELLIGENT ASK ASSISTANT" and "PERMANENT AUTOMATIC ERP KNOWLEDGE SYNCHRONIZATION"; his answers: one
  brain in the Portal, "prepare an entry" stays (Save is his), his own payslip and its working (never on WhatsApp), the ⚡ cards "काढून टाका",
  "all phase ek sath kam kr". The Portal decides who has it (console → Notifications → Lion Ask: Nobody / Testers / Everybody – Nobody by
  default); off = every screen exactly as before.
* `Api.askOn` / `Api.askStream` (GET / POST `<portal>/api/ask` – the Portal's sign-in only; lines of JSON; 409 `askoff`).
* Mechanical's assistant (`AiChat`): with the door on a typed question goes there (`doorState`, `doorAsk`, `doorContext` – set in
  `chatFor`); every module's look-ups run there as him; only the phone's own four (`kAiClient`: prepare an entry, the memory notes) come back
  and run here, with the door's steps before them (`turns`); no line of where an answer came from; no ⚡ cards, no ⚡ in the greeting;
  `askoff` → the way of before at once. The "not set up" words name no service.
* HR: **Ask Lion** (`lib/screens/lion_ask.dart` – `LionAskScreen`, `LionAskWay`, `LionDoor`), the HR menu's row `me-ask` – only when the door
  is on for him ("My HR" had no Ask before). Nothing runs on the phone; Ask saves nothing; the conversation kept while the app runs.
* Test: `test/lion_ask_test.dart`. What's new 34.

## 3.216.0 – LION MEET in the app; My team on a day and a person's history when approving (15-12-2026)
* LION MEET – his brief "MASTER IMPLEMENTATION PROMPT – LION MEET":
* `lib/core/meet.dart` (`LionMeet`, `MeetSock`, `MeetSeal`): the Portal's calls (rcl-portal `api/meet`, `public/meet/core.js` – the same
  messages): the live channel (Supabase Realtime, Phoenix over one WebSocket), sealed (AES-256-GCM – the Portal's and the web's layout), ring
  first, "Ringing" only on the other device's receipt, 'sync' / 'hello' for a late side, `recover()` ('state') for a ring that came while the
  app was closed. Media: the app's `RtcKit` (flutter_webrtc). Started with the session's calls (`Session._meetOn` – only when the Portal says
  it is on for him; `Api.meet`).
* `lib/screens/meet_screens.dart`: `MeetLayer` (over every screen – a ring → `MeetIncomingScreen`, a call → `MeetCallScreen`), `MeetHomeScreen`
  (the old calls' entry `CallPickScreen` opens it when Lion Meet is on). The ring with the app closed: Firebase data `meet` (`push.dart`) →
  the app's existing whole-screen ring notification with Answer / Decline (Decline told to the Portal from the background).
* Not built: meetings in the app, Core-Telecom / CallStyle (the existing ring notification is used), iPhone. Test: `test/meet_test.dart`.
* **My team; his history when approving** (rcl-hr `myTeam { day }`, `teamHistory`, `h3` – his words: "reporting manager … tyanche team che daily
  attendace baghta yaw ani jewa employee leave apply krto regularize krto tya weli tya employee cha histery … las 3 month 2 month 1 month"; "option
  thew last month current month or manual pn … period wise"): **My team** (`hr_me.dart` `MyTeamScreen`) – a day bar (‹ › the day, Today – never a
  day to come), the counts as filters (`team-count-in|late|leave|not|off`), a row a person (IN / OUT, late, where his first IN was – outside said in
  red); a row opens **`TeamHistoryScreen`** (`lib/screens/team_hist.dart`): This month · Last month · 1 · 2 · 3 months · Choose dates
  (`th-p-<period>`, `teamHistory` `period` / `from` / `to`), the span, six counts, a calendar a month, his leave and regularize requests, his
  balance today; opened from a request (Approvals' team cards and Approval Workflow steps, the team's leave / regularize lists – `teamStrip`,
  his last 3 months asked with `h3: true`) it also shows the request with what his balance becomes, and Approve / Reject (the same actions as
  before). An HR server of before (no `teamHistory`): its error is shown, nothing else changes. Test: `test/team_hist_test.dart`. What's new 35.
* **HR Home** (his words of 15-12-2026: "quick action madhun leave and document he 2 option remove kr fkt approvals smart onbording my request
  regulariz salari slip ethkech thew mhanje he proper distil text nit distil … punch in out ch to je aahe tyachi sieze apan kal kami keleli so jashi
  adho hoti tashich thew"): Quick actions (`hr_shell.dart` `_quick`) – Approvals · Smart Onboarding · My Requests (as rcl-hr `myQuick` says) ·
  Regularize · Salary slip; Leave (the bar's) and Documents (the ☰ menu's `me-docs`, For you) are not in it; the names up to 12.5. The punch circle
  (`HomeDial`) 256 again, as before 3.214.0.

## 3.217.0 – a message is not started again on the next page (15-12-2026)
* His "HO FIX KR" (the HR training video of the same day showed "Saved." and "Accepted" again on the page opened after them): the root screen
  layer builds its entries again whenever a page opens or closes over them; `gooToast` (`ui/goo_toast.dart`) and `donePop` (`ui/done_pop.dart`)
  gave their message a NEW `UniqueKey()` inside the entry's builder – so each rebuild made a new message that started again from its beginning.
  Now ONE key is made with the message and kept for its whole life. Look only – no words, time or action changed. What's new 36.
* Test: `test/motion_test.dart` "(3.217.0) a page opened or closed while a message is on the screen …" (fails without the change).

## 3.218.0 – Send back with a question (15-12-2026, rcl-hr `lib/sendback.js`)
* His words: "approval jyache kadhe yet te return pn pathau shakte karan vicharu shakte chatting kel sarke nantr approval and refuse kru shakte"; his
  pick "आधी Send back बनव, मग video". A leave and a request to set a day right: whoever may decide it NOW sends it back with a question – the same
  action that decides it with the decision "back" (`teamLeaveDecide` / `teamRegDecide` `decision: 'back'`, `wfDecide` `back: true` – only where the
  row says `back: true`); it keeps waiting where it was; the employee answers in My Requests (`myReqAnswer`); it may go to and fro; then Approve /
  Refuse as before. The server's rows carry `ask` (the question that waits) and `talk` (the conversation); their `steps` / `history` leave them
  out (an app of before reads a step without a decision as "Rejected").
* `lib/screens/req_talk.dart`: `TalkView` (the chat), `talkLine`, `askSendBack` (asked first), `AnswerBox`. In: HR → Approvals (`team-back-…`,
  `wf-back-…`, `team-talk-…`, `wf-talk-…`), Attendance → Regularization → To approve (`team-back-<id>` / `tl-back-<id>`), the history screen
  (`th-back`), My Requests (`myreq-ask-…` on the card; `myreq-talk`, `answer-box`, `answer-send` in the request). A question's notification
  (`req_back_leave` / `req_back_regularize`) opens My Requests at that request – also in an app of before. What's new 37.
* Test: `test/send_back_test.dart` (+ pictures `s218_*`, tag golden). The test server: `_hrBack`, `myReqAnswer`, `hrAnswers`.

## 3.219.0 – the brand name in Cormorant Garamond (15-12-2026)
* His words: "Use Cormorant Garamond for the SKETCHLINE brand name, matching the approved font weight, letter spacing and capitalisation. Apply it
  consistently across all existing websites, applications and systems, including future developments … Change only the brand name typography".
* `lib/ui/brand.dart` – `brandWord(style)` (Cormorant Garamond 500, letter-spacing .08 of its size; the spot's own size, colour, height, shadows
  kept) and `brandText(name)` (capitals) – the web's `.sl-word`. In: the ≡ menu (`brand-name`), the lock (`lock-name`), the sign-in (`ProductName
  upper`), the opening (`splash.dart` `_title`). The font: `assets/fonts/CormorantGaramond_500Medium.ttf` (Latin, SIL OFL). Not changed: the line
  under the name ("Version Lion"), the name inside a sentence, the launcher's label. **A NEW spot of the brand name** uses `brandWord` +
  `brandText` – never a font of its own. What's new 38. Test: `test/brand_word_test.dart`.


## 3.220.0 – a car's KM and its overtime by Time in one shift (15-12-2026, Mechanical update-349)
* His words (a TUV on KM whose BOQ pays "Over time" per hour – "2.5 hr too many"): "ashya weli mala km pn haw aste ani time pn haw aste … same day
  madhe km and overtime as 2 entry krtoy … erro nakoy 2 ni pn save krta yaw".
* The server (Mechanical update-349): a machinery read in KM whose BOQ of that date pays a work per hour (and fewer than two per KM) may have a
  row by TIME without Time ticked (`otTimeOk_`); rows by KM and by Time of one shift are ONE entry by KM – its KM from the KM rows, its hours from
  the Time rows (the work per hour takes them). Its Asset Master, averages and monthly report stay by KM.
* The app: the entry screen offers Time for it (`logbook.dart` `_otTime`) – a second entry of a saved KM shift goes as "add" (as before);
  Edit Log Book (`core/log_edit.dart` `otTime`, `kt`, `waysOf`): a KM row and a Time row in one shift – no red, saved as one entry by KM with both
  rows (`_parts`: `k: 'km'` / `m: 'T'`), two Time rows at the same time red, no hour standard for the Time row; an entry whose Time row came first
  opens with its KM row from the entry's Start. The print rows (`lb_print.dart` `lbWorkRows`): the KM on the KM row, the hours on the Time row.
  What's new 39. Test: `test/log_edit_test.dart` "(Mechanical update-349) …".

## 3.221.0 – Lion Meet: screen share and the camera without a new connection (15-12-2026, rcl-portal's fix of the same day)
* His words: "ok ata lion meet ch je kam baki aahe te krayla ghe ata sadhya call lge jato but connection screen share krtana problem ani baki
  adhani khup aahet sagle kahi fix kr ekdach".
* **Every call has a voice line and a picture line from its start** (a voice call too – `dial` → `RtcPc.addLine('video')`); the one called
  lets every line send before his answer (`openLines`). A camera or the phone's screen only goes ON the picture line (`putOn` = replaceTrack,
  `_putPicture`) – no new connection, no ICE restart, never "Reconnecting". A line the other side did not offer: the one called asks `'reneg'`
  (then `'rejoin'` after 2.5 s for a web / app of before) and the caller makes a PLAIN new offer (`_negotiate` – `'offer'` with a higher `ov`).
* **The other side's picture** (`MeetCall.video`, `seesPicture`): shown while he shares (`'share'`) or his camera is on (`'state'` `cam`; a video
  call until he says it is off); his screen WHOLE with pinch to zoom (`meet-peer-screen`). A track that comes without a stream (the web's lines)
  gets a stream of the app's own (`_Pc.onTrack` – it was dropped: no picture from the web reached the phone).
* **The call's controls** (`meet_screens.dart`): the camera also in a voice call (`meet-cam`); the phone's screen on Android (`meet-share`, asked
  first, "You are sharing your screen" `meet-sharing`, the foreground service with the screen – `_keep`); a plain word when his app / browser
  cannot take a picture in a voice call (`meet-note`). `RtcLocal.enable` switches a camera's picture too ("camera off" kept sending it).
  The caller's call keeps "Call is on" too (`_keep` at connected).
* Test: `test/meet_test.dart` "(3.221.0) …". What's new 40.

## 3.222.0 – LION LIVE in the app (15-12-2026, his words: "HO APP AMDEH PN SAME MHANJE APP WARUN JR KONI UPDET KEL TR LAGECH WEB WAR ANI WEB WARUN KEL KI LAGECH APP MADEH REFRESH KRAYCHI WELCH ALI NAHI PAHIJE")
* `lib/core/live_chan.dart` (`LiveChan`, `liveNav`): the Portal's live channel (api/notify `live` – the topics of HIS sites; Supabase Realtime,
  Phoenix on one WebSocket) while the app is in front (`note_layer.dart` starts / stops it with the sign-in and the app's lifecycle). A word
  `{m, s, at, f}` of a save at his site now: **the screen on top reads again by itself** – the lists it shows, as his pull-to-refresh does (its
  RefreshIndicators' `onRefresh`, found in the route's own subtree; a tab kept under another – `Visibility` hidden – not), only when that screen
  asked the module that saved (`core/net.dart` NetClient counts every request of our servers for the screen on top), at most once in 4 s; he
  types in a box: when he has left it; a window / a sheet / a form on top: when the screen on top changes; back from 30 s in the background:
  read again. Mechanical's heartbeat asks at once (`Session.liveTick`). **A NEW list screen needs nothing** – its pull-to-refresh is its reading.
* App → web: every request of our servers carries this app's word (`X-Live-From`) – the servers tell the Portal with it (`from`) and this phone
  leaves its own save alone. The app's own background questions (the heartbeat, HR's location) are not counted for a screen
  (`LiveChan.quietly`). No channel (an older Portal, no network at the opening): the screens as before, tried again at the next opening.
* Test: `test/live_chan_test.dart`. What's new 41.

## 3.223.0 – App Links: the app asks when the ERP's links do not open in it (16-12-2026)
* His brief "AUTOMATIC APP LINK PERMISSION DETECTION" (after the site's `assetlinks.json` was fixed – Mechanical update-354): at the opening
  (signed in) and every coming back the app reads Android – `android/…/AppLinkKit.kt`, channel "sl/links", `lib/core/app_links.dart`:
  Android 12+ `DomainVerificationManager` (`isLinkHandlingAllowed`, `hostToStateMap`: verified / selected / none); before 12 which app
  Android opens `https://oneclicksolution-erp.vercel.app/scan` with (this one / the chooser / another – another app's name is never kept).
* Off (and only when Android SAYS off): the box "Enable App Links" (`lib/screens/app_link_prompt.dart`, keys `al-box`, `al-enable`,
  `al-later`, `al-hint`, `al-still`, `al-path`) – the phone's light / dark (Pearl / Graphite), up to 420 wide. "Enable Now" opens
  `ACTION_APP_OPEN_BY_DEFAULT_SETTINGS` of this package (12+), else the app's page, else Android's settings; the box stays; back from
  the settings Android is read again – on: it closes by itself (only when it is on top) and "App Links are on" is shown; still off: it
  says so. "Not Now" / Back / a touch outside: not asked for a day (`kAppLinkQuiet`, `applink_later` on the phone). One box at a time:
  never over another box or sheet (it waits for it, every 3 s up to a minute); the notification reminder first, this box only when that
  did not show. Not readable / on: never shown. Not in Elephant. Nothing of the ERP stops.
* Test: `test/app_links_test.dart` (+ pictures `s223_applinks_light / dark / tablet`, tag golden). NOT checked on a real phone. What's new 42.


## 3.224.0 – a car's overtime typed on its KM entry – "Overtime" in Asset Master (16-12-2026, Mechanical update-355)
* His words (with a picture of Edit Log Book, a KM row and a separate Time row for the overtime): "ASE NKO AHE EK EK NKO LOG BOKK MADHECH ENTRY KRTA
  YAWI EK KAM KR ASSET MADEHCH OVERTIME ASA OPTION DE TITH AMOUNT AUTO SET HOTIL"; his pick: the tick in Asset Master, the rate the BOQ's.
* Asset Master → "Overtime – Paid per hour" (`machine_form.dart` `mf-ot`; sent `overtime: 'Yes' / 'No'` with the save – the server's setting
  `OVERTIME`; not sent by an app of before = left as it is); the change is shown first ("Overtime" No → Yes – `masterChanges`); Edit selected
  `overtime` (Yes / No – `kMeFields`, `meVal`). `Machine.overtime`, `Machine.otOn(way)` (the web's otOn: ticked, by KM, a KM meter, not a
  water tanker).
* Its KM entry alone in its shift (Log Book – `logbook.dart` `_ot`: not added to a saved entry, not one of several rows, a reading; Edit Log
  Book – `log_edit.dart` `otTyped`): its hours = what is typed in its BOQ's works per hour ("Over time") – no "too many", no work to pick for
  them; "Work: 2.5 hr OT". The typed works are sent as before; the server alone works out the hours (`otPrep_` – never `_ot` from a page).
  Not ticked: "too many" as before, with "For overtime on its KM entry: tick "Overtime" in its Asset Master." (`otHint`; the server says it too).
* Tests: `test/overtime_km_test.dart`, `test/log_edit_test.dart` (update-355), `test/screens_test.dart` (3.224.0). NOT checked on a real phone.
  What's new 43.

## 3.225.0 – a car's overtime as its From – To; its rate in Asset Master; the bill's "Overtime" line (16-12-2026, Mechanical update-357)
* His words: "over time user fkt time fill krel baki tr auto asel … km ani overtime mix zaley tr he proper de … ha BOQ mi ekdach banwel jo standerd
  aahe to overtime cha BOQ nahi banwanar … fkt asset master amdhe mi tick krel"; his pick: the rate in Asset Master; his pictures Overtime_1–5.
* Asset Master: "Overtime rate (₹ per hour)" under the tick, only while ticked (`mf-otrate`; sent `otRate` – '' when not ticked; the change
  shown first – `masterChanges`); `Machine.otRate`. Edit selected's words: "Overtime – its From – To on its KM entry".
* Log Book (`logbook.dart` `_otBlock`): a ticked car's KM entry – "+ Overtime" (`lg-ot-add`) → From | To (`lg-ot-otA` / `lg-ot-otB`, the time
  picker, AM / PM under each), "= 2 hr overtime" (`lg-ot-h`), × (`lg-ot-rem`); past midnight = the next day. Its BOQ's ONLY work per hour is
  filled by itself, read only (`lg-ot-auto-<name>`); sent as `_otT` ("18:00-20:00") with its works – also with no BOQ items (`{_otT}`; an
  entry that had one and lost it: `{}`); the server works out the hours (`otByTime_`). An entry of before (`_ot` typed, no `_otT`) stays typed
  until a From – To is given. Kept in the draft (controllers `otA` / `otB`).
* Edit Log Book (`log_edit.dart` `otCan`, `otT`, `otH`, `otAutoName`, `otBad`, `otSet`, `itemsOut`, `otMerge`): the row's "Overtime from / to"
  (`lxt-otFrom-<i>` / `lxt-otTo-<i>`), "+ Overtime" (`lxot-add-<i>`), × (`lxot-x-<i>`), "= 3 hr overtime"; its total "+ 3 hr OT"; update-349's
  KM row + ONE row by Time with nothing of its own is ONE row with its From – To (unchanged: `same`, kept as saved; changed: one KM entry with
  `_otT`). The web's lxOtCan / lxOtMerge / lxItemsOut.
* The bill (`bill.dart` `boqPaysHr`, `mbMachine`, `mbFill`; `billing.dart` `_calcBox`): a line "Overtime" = the hours of its KM entries × the
  Asset Master rate on a day whose BOQ pays no hour – the web's and the server's; `otNoRate` (only when > 0) and its warning in the web's words.
  **The app's bill, the web's `mbMachine` and the server's `billMachineCalc_` stay the same** (`test/overtime_time_test.dart` against
  `test/fixtures/bill/web_overtime.json`).
* Tests: `test/overtime_time_test.dart`, `test/log_edit_test.dart` (update-357), `test/screens_test.dart` (3.225.0). NOT checked on a real phone.
  What's new 44.

## 3.226.0 – My Team: change reporting person; my salary this month so far; the attendance PDF without IN / OUT (16-12-2026)
* His words: "my team madhe 10 lok aahet ata mala watle suraj mazya team madeh nko aahe tr mi direct without approval change reporting person krta yaw
  compy madehe all list asel search krel … tyaal notification plus tya employee la notification"; "app amdhun attendace pdf download krtana fkt in adn
  out time dakhau nko baki asa it is haway"; "aplela attendace madehch employee la live tyachi salary disat rahil with all pf asel tr pt te sagle"; his
  pictures approved: "yess he asach haway".
* **My Team** (`hr_me.dart` `MyTeamScreen`): ⋮ on a row (`team-more-<code>`) – Change reporting person (`team-boss-<code>`) · His attendance
  (`team-hist-<code>`). `lib/screens/team_boss.dart` `changeReportingPerson`: the sheet (`tb-sheet`) – the company's list (rcl-hr `teamBossPick`, searched
  as he types – `tb-q`; who reports to that person shown with the server's `no`, cannot be chosen), From today, Change → asked once (`tb-sure`) →
  `teamBossSet`; he leaves the list at once (My Team read again), the server tells both. A notification of the new person opens My Team (route `team`).
* **Attendance** (`attendance.dart` `AttendMonthScreen`): `myPayLive` { month } beside `myMonth`; `lib/screens/pay_live.dart` `payLiveCard` – on top of
  the month (`pl-card`): in hand, the days paid of the month, earned, PF, ESIC, PT (LWF, TDS, an advance, another deduction when there are);
  `showPayHow` (`ph-sheet`) – the CTC, the Gross of a month, each part × days ÷ the month's days, each deduction with the server's `how`, the
  company's PF / ESIC, a full month. `on: false` or an HR server of before: no card. Nothing of it is kept on the phone.
* **The attendance PDF** (`core/attend_pdf.dart`): Date · Day · Work place · Status · Late – no In Time / Out Time.
* Tests: `test/team_pay_test.dart` (+ pictures `t226_*`, tag golden), `test/attend_pdf_test.dart`. What's new 45.

## 3.227.0 – "Cannot be marked": his record not complete – he completes it himself (16-12-2026)
* His words with a picture of HR Home's "Cannot be marked": "jya jya user la sign in sathi punch in out option nahiye jewa he press krtil tyanch ky
  pending aahe tyana te fill krun submit krta yaw jene krun swatach punch in out te chalu swata karu shaktil … urgent fix haway".
* rcl-hr (its PR #233): `myAttend` says `missing` ('dob', 'contact') for a record without a date of birth / without both e-mail and mobile;
  `myRecordSave` writes only what is empty (the contact = his own sign-in's – never typed) and makes his status pending – IN / OUT at once.
* `lib/screens/record_fix.dart` (`recordMissing`, `completeRecord`): the sheet (`rf-sheet`) – what is missing (`rf-missing`), his date of birth
  (`rf-dob` – a calendar opening on the years, never less than 18 years back), the contact said (`rf-contact`), Submit (`rf-save`) / Cancel. Opened by
  HR Home's grey circle (`hh-slide` – "Tap – fill details"; `hr_shell.dart` `_complete` → Home read again) and the Attendance page's "Complete it now"
  (`att-complete`). Another phone / no work place: as before. A server of before (no `missing`): as before. What's new 46.
* Tests: `test/record_fix_test.dart` (+ pictures `t227_*`, tag golden).

## 3.228.0 – My salary in the attendance card; the My salary screen (16-12-2026)
* His words: "attendance madhe te khup mothe distey apan option deu ki employe swatachi live salary tithun bghu shakel and ha employeer pf employee pf je
  kahi aahe sagle bghu shakel if tyala te apply asel salay advance ghetla asel tr disel nahi tr nahi"; "fkt all calculatin proper dakhaw … earn kashi ali";
  "card chi ata ji size aahe tich thew"; "te 13 days etke mothe nko … present hald absent he show keley nantr te 94 nko"; his picture Salary_6: "ok he final
  aahe fkt subject to final approval as note thew".
* **The attendance card** (`attendance.dart` `att-hero`): with his salary (`myPayLive` `on`) its top – where the ring and the big days were – is `payTop`
  (`pay_live.dart`, key `pl-top`, at least the ring's 84, so the card keeps its size): MY SALARY · <month>, LIVE / SAVED, in hand, "n of N days paid ·
  Earned", "Subject to final approval" (not on a saved month); pressed → **My salary**. No salary counted: the ring and the days as before. The big
  card of 3.226.0 above it is gone.
* **My salary** (`MySalaryScreen`, keys `ms-…`): in hand (earned, taken from pay, a full month), "Subject to final approval", then 1 his paid days
  (the server's counts), 2 how his earned came (a month's gross ÷ the month's days = a day (`now.day`, else gross ÷ days) × the days paid; each part ×
  days ÷ days), 3 taken from his pay, 4 the company pays for him (PF – employer with the pension inside, ESIC – employer), 5 a full month (CTC → Gross →
  in hand). A line shows ONLY when it applies (> 0): ESIC, LWF, TDS, a fixed deduction of the Salary structure, an advance ("given on" – rcl-hr
  `advance_on`), another deduction. Every figure is the server's; the app divides only to show a day's pay. A saved month: its payslip, no days, no note.
* rcl-hr (the same day): `myPayLive` `advance_on`, `employer.eps`, `how.pf_er`, `how.esic_er`. An HR server of before: those lines without their words.
* Test: `test/team_pay_test.dart` "(3.228.0) …" + pictures `t228_*` (tag golden). What's new 47.

## 3.229.0 – the fixed charges on their own; the month's salary on the attendance PDF (17-12-2026)
* His words: "taken from pay madeh ata 50 aahe bhai he other fix deduction ahe re mg te ethe yat nko n" – his pick "वेगळ्या ओळीत"; and "attendance madhun
  pdf jewa download krto tithe pn salary sturture show kr mini salary structure" – his pick "A – उजवीकडे" (picture Attendance_PDF_salary_options).
* **My salary** (`pay_live.dart`): a FIXED deduction of the Salary structure (rcl-hr `now.fixed` – Other Charges …) is not in "Taken from pay": the top's
  figure is the server's deductions less the fixed ones; a line "Fixed charges · <names>" under the figures (`ms-fixed-line`); "Taken from your pay"
  without them ("Nothing is taken from your pay so far" – `ms-none` – when nothing applies) and a part "FIXED CHARGES" (`ms-fixed`) with "In hand" at
  its end; the parts numbered as they are shown. The figures are the server's – only where they are shown changed.
* **The attendance PDF** (`attend_pdf.dart` `attendancePdf(pay:)` – the attendance screen gives its `myPayLive` answer when `payOn`): on the right,
  beside the Summary and above the rules, "Salary – <month>" – Gross a month · Paid days · Earned for the days (its parts) · Taken from pay (what
  applies) · Fixed charges · In hand ("so far, subject to final approval" / "saved – the salary slip of the month"); the days' rows 13.4 pt then, and
  the rules as many lines as leave room to sign ("…" on the last). Not on: the sheet exactly as before. What's new 48.
* Tests: `test/team_pay_test.dart` (3.229.0 – + picture `t229_my_salary_fixed`), `test/attend_pdf_test.dart` (3.229.0).

## 3.230.0 – Monthly Diesel & Average: the cards are filters; in parts; Share to WhatsApp (17-12-2026, Mechanical update-359)
* His brief "Monthly Diesel & Average Report Enhancement" and his words: "all machinery all site sathi … share pdf kel ki te auto whats app war jayla haw
  mg text asla tri jas bad diley tas good ani ajun kay asel tr te pn de saglet adhi all asel tyat bad warti helthy or good bvery good as step by step".
* `report_defs.dart` `monthlyDoc(d, true, sel:, site:)` (the web's `view(d)`): every view in parts – Bad · More diesel · Good · Very good · Check reading ·
  No status – by the server's `statusCode`, the highest `pct` first (Check reading: the most doubtful first; No status as served); All: each
  ownership's total under them and the day total; a card (`sel` bad / more / good = ok + less / check / na): only its machinery and "Total of these N
  machinery". The cards count the whole report. `RDoc.kpiKeys` / `picked` / `shown`; the file name says the card. Monthly Diesel Issue: as before.
* `report_view.dart` – a card with a key is pressed (`kpi-tap-<key>-<i>`): `ReportDef.pick` builds the doc again from the report read – nothing asked;
  the chosen one marked; "Showing …" (`rep-shown`) with "✕ Show all" (`rep-showall`). The print (`rprint.dart`) and the sheet's heading
  (`outputs.dart` `sheetTop`) say "Showing: …"; the Excel and the print are the doc's own blocks – the same machinery, the same order.
* The part's heading in its status' tone (the screen and the print). **Share** – a button in the page under "Showing …" (`rep-share`; the bar's title keeps its
  room) → `sh-pdf`, `sh-text`, `sh-save`: `RDoc.share` (`RShare` – the PDF's lines, the WhatsApp message in parts, the file
  `Diesel_Average_<All|Bad|…>_<from>_to_<to>.pdf`); `report_pdf.dart` `reportSharePdf` (A4, as many pages as it takes, the heading row on each);
  `report_share.dart` – `shareFileOut` (cache/share), `shareSend` (Android: `ShareKit.kt`, channel "sl/share" – WhatsApp, else WhatsApp Business,
  else the share sheet; the app's OWN provider `ShareFileProvider` – `<package>.sl_share`, `res/xml/sl_share_paths.xml`, the cache's `share/` – never
  the update's, which the Play Store's app does not have; the build checks the Play app carries it; the manifest's `<queries>` names both), `shareDownload`
  (`AttendKit.saveDownload` – Downloads). Nothing is sent by the app itself – he chooses the contact or group in WhatsApp. **A NEW report with a
  Share** gives its `RShare` from its own doc. What's new 49.
* Tests: `test/avg_share_test.dart` (+ pictures `s230_avg_bad`, `s230_avg_share`); `FakeServer.avgReportFile` (`test/fixtures/reports/avg359.json` –
  made-up machinery, the web's test/browser/avg359.js's eight).

## 3.231.0 – "Not available" in My documents (17-12-2026, rcl-hr PR #239)
* His words: "employee la document upload krtana not available ch option de jene kru ekhade kade nasel tr not available disel web and app war";
  his answers: every paper but Aadhaar, Bank and the Photo; it counts at once, the HR office may ask him to upload it; shown on the HR office's web.
* `my_docs.dart`: under a paper to verify that the server allows (`allow_na` of rcl-hr `myDocState`) and that has no file standing –
  "Not available" (`doc-na-<key>`, a pill a finger's height) → asked first with his reason (`doc-na-reason`, `doc-na-ok`; Back sends nothing) →
  `myDocNa`; it stands under "Verified · Not available" with his words (`doc-na-note-<key>`) and Undo (`doc-na-undo-<key>` – `myDocNa` `na: false`).
  The HR office's own "Not applicable" (`na_self` false) as before, no Undo. An HR server of before (no `allow_na`): as before. What's new 50.
* Test: `test/doc_na_test.dart` (+ pictures `s231_docs_na`, `s231_docs_na_done`, tag golden); `FakeServer.hrDocNaOffice`, `hrNaOld`.

## 3.232.0 – one mobile number, the OTP only; why IN / OUT stops and "Tell HR"; one Notifications page with History; Salary (17-12-2026)
* His words: "ATTENDANCE SIGN IN OUT LA KAY PROBLEM AAHE KONTE DETAIL MISSING AAHE TE EMPLOYEE SWATAA FILL KREL … APP MADHE NOTIFICATION MADHE … CLEAR CHA
  OPTON DE ANI HA NOTIFICATIION HISTRY HE EK TAB BANW BELL ICON … SALARY CHE APAN ATTENDACE MADEH SHOW KEL AAHE TYALA TITHE NAKO … SALARY SLIP CH NAME FKT
  SALARY DE HOME WARUN THIS WEEK HE TAB REMOVE KR"; his answer for what only HR can put right: "'HR ला कळवा' button – HR ला लगेच notification". The
  servers of the same day: rcl-portal #166 (no password, the OTP; one number), rcl-hr #240 (every employee's sign-in by HR's server) and #241 (`myAskHr`).
* **The grey circle** (`hr_shell.dart` `_whyStop`, `lib/screens/why_stop.dart` – `stopReasons`, `whyStop`, `TellHr`): only his record to fill – straight
  to it (3.227.0); anything else – the sheet (`ws-sheet`) with every reason: his record (`ws-record`, "Fill now" `ws-fill`), another phone (`ws-phone`)
  and no work place (`ws-place`) – each "Tell HR" (`tell-hr-<kind>` → rcl-hr `myAskHr` with this phone's id; `tell-hr-done-<kind>`; once a day – "HR was
  told today at …"; `notso`: said, nothing told), "Open Attendance" (`ws-att`). The Attendance page: Tell HR under `att-other` / `att-noplace`. A
  notification of it opens the HR office's Release phone (`scan_link_layer.dart` `phones`).
* **The bell** opens the ONE Notification Centre (`NotesScreen`; its dot = the Portal's unread – `Notes.i.there`, else HR's own as before): two tabs
  (`notes-tab-list` · `notes-tab-history` – rcl-portal `list` `filter: 'history'`, "· cleared …" `note-cleared-<id>`, no Clear, no filters); Clear in
  sight on every row but the work that waits (`note-clear-<id>`); "Clear all" (`notes-clearall` – asked first, rcl-portal `clearAll`, the work that
  waits stays). An HR notification with no page of its own opens it (`MyNoticesScreen` is not opened any more).
* **Salary** (`hr_me.dart` `SalarySlipsScreen` – "Salary", Home's quick action `hh-slip` "Salary"): this month so far on top (`slips-pay` – `payTop`, →
  My salary), then the slips. Attendance (`att-hero`) and its PDF: no salary – as before 3.228.0 (`myPayLive` not asked there). Home: no "This week"
  (`hh-week`, `hh-month` gone).
* Tests: `test/why_stop_test.dart` (+ pictures `s232_why_stop`, `s232_why_told`), `screens_test.dart` (3.232.0 – the bell, Notifications · History,
  + `9z_notices`, `s232_notes_history`), `team_pay_test.dart` (the Salary page, + `t232_salary_page`). What's new 51. NOT checked on a real phone.

## 3.233.0 – My salary in ONE card (17-12-2026, his approved picture My_salary_one_card: "ok aahe he asach banaw")
* His words: "salary madeh salary dakhwat aahot t eas proper nahi samjat … ekdam simple"; "ekach card madeh ctc asel tyache khali employeer pf employeer
  esic nantr mg ek amount yete ti nantr basaic hra other … nantr pf tds tax je asel te nantr last net in hand ani ha ekhadela pf nahi tax nahi tr not
  applicable dakhaw ani ha cut nahi deduction bol".
* **My salary** (`pay_live.dart` `MySalaryScreen`, `ms-card`): the month, LIVE / SAVED, the days paid on top; **CTC** of his days (`ms-ctc` – the Gross + the
  company's PF and ESIC as the server counted them; the month's CTC under it), **PF – employer**, **ESIC – employer**, **Gross salary** (`ms-gross`) and
  its parts; **DEDUCTIONS** – PF, ESIC, Professional Tax, TDS (each **"Not applicable"** when it is not his – rcl-hr `myPayLive` `applies`; a server of
  before: when it has no amount), LWF / the fixed charges / an advance / another deduction when there; **Total deductions** (`ms-ded`); **Net in hand**
  (`ms-net-row`). The parts of 3.228.0 – 3.229.0 are replaced by it. Words: "Deductions" – never "Cut".
* **The Salary page's card** (`payTop`): Net in hand (so far), the days paid, Gross · Deductions (`pl-gross`, `pl-ded`), "Final after HR approval", "See how ›".
* Tests: `test/team_pay_test.dart` (3.233.0) + pictures `t233_salary_page`, `t233_my_salary`, `t233_my_salary_more`, `t233_my_salary_na` (tag golden).
  What's new 52. NOT checked on a real phone.

## 3.234.0 – "Not available" also under "You can also add" (17-12-2026)
* His words: "you can also add mdhe pn te ooptions hawet not availble che re". `my_docs.dart` `_alsoRow`: the same "Not available" pill
  (`doc-na-<key>`, `_naButton` → `myDocNa` with his reason) under a paper he may add, where rcl-hr says `allow_na` (never Aadhaar, the bank paper,
  his photo) and no file of it stands; marked, it moves under "Verified · Not available" with his words and Undo (as 3.231.0). No server change.
  Test: `test/doc_na_test.dart` (3.234.0) + picture `s234_docs_also_na` (tag golden). What's new 53. NOT checked on a real phone.

## 3.235.0 – Salary at once; TDS says why; notifications swiped away, Clear all takes every one; a leave's papers for who approves it (17-12-2026)
* His words with the beta: "app madhe salary show krtana load hote mg yete he salary khup fast yeyela haw sujit sir new regimi dilay tr tyana not
  applicable yete … clear all notifivctaion yet nahi"; his answers: "दोन्ही करा", "आधी कारण शोधा, मग शब्द बरोबर करा", "Clear all ने सगळे जावे"; and
  "action required asle tri te remove hotana confirmation ghyawe ani ek ek notification remove krta yaw right side or left side la slide kel ki nighun
  jail"; "attchment kadhi kadhi je verification and approval krnar aahet tyanann nahi disat". The servers of the same day: rcl-hr #250 (myPayLive
  faster, `applies.tds` / `tds_why`), #251 (a leave's papers to LOOK for who decides it), rcl-portal #167 (clearAll takes every one).
* **Salary** (`hr_shell.dart` `_warmSalary`, `hr_me.dart` `SalarySlipsScreen`): HR Home asks `myPayLive` and `mySlips` once it is read (not again within
  3 minutes) and keeps them in MEMORY only (`HrCache.putMem` – never written on the phone); the Salary page shows them at once and reads them again
  behind (a fault keeps what is shown). **TDS** (`pay_live.dart`): by `tds_why` – off "Not applicable", noset "Not set by HR yet" (`ms-tds-noset`),
  zero "₹ 0" + "Nothing due this month"; no `tds_why` (a server of before): as 3.233.0.
* **Notifications** (`notes_screens.dart`): ✕ and the menu's Clear on every row; a swipe left or right (`note-swipe-<id>`, `Dismissible`) clears one;
  one that asks for his action is asked first ("Remove this notification?" – the work stays in Approvals / For my approval); "Clear all" whenever
  the list has one – asked first, saying how many ask for his action – every one goes to History.
* **A leave's papers for who approves it** (`leave.dart` `leavePapersChip` → `LeavePapersScreen`, to look – rcl-hr returns `canAdd: false`, no Remove):
  HR → Approvals – his team's leave (`team-papers-tl:<id>`) and a workflow step (`wf-papers-leave:<ref>`), Attendance → To approve (`tl-papers-<id>`),
  the history screen's request (`th-papers`). No paper: no chip.
* Tests: `test/leave_papers_look_test.dart`, `team_pay_test.dart` (3.235.0 – TDS's reasons, asked ahead), `screens_test.dart` (3.235.0 – Clear,
  swipe, Clear all; `FakeServer` clearAll takes every one). What's new 54. NOT checked on a real phone.

## Google Play's beta; every Sunday the newest beta to everybody (17-12-2026)
* His words: "ethun pudhe app warti je kahi updet jatil sagle beta madhun jatil play store la je beta madhe aahet tyanach beta milel joining from
  play store asel ok join zal ki lagech beta updets miltil … every sunday auto all beta automatic stable version sathi push hoil sunday morning 6
  am"; his answers: Open testing – anyone joins from the app's Play Store page; a bundle goes to beta when he says "AAB de"; Sunday: everybody, 100 %.
* `play.yml` (started on his "AAB de"): after the bundle is made and kept with the run, `tool/play_publish.mjs upload` puts it in the Open testing
  track `beta` (Google Play Developer API v3, a new edit → the bundle → the track's release "completed" → commit) with **`play/release-notes.txt`**
  – its first line `# <version>`, then `<en-US>` / `<mr-IN>` / `<hi-IN>` blocks of at most 500 letters. **Every new version writes its notes there
  in the same piece of work** (the check build fails while the file is of another version than `pubspec.yaml`). Notes of another version are not
  sent (said); a language Play refuses → English only (said); an app Google holds for review → committed without sending and the run says
  "Send for review".
* `play-promote.yml` – Sunday 00:30 UTC = 06:00 India (and by hand): the newest COMPLETED beta whose version code is higher than production's →
  production, 100 %, with its notes; nothing newer → nothing (said). Google reviews both – the phones get it after the review, not at 06:00 sharp.
  Never a release taken away; the app's version code stays 100000 + play.yml's run.
* The key: the GitHub secret **`PLAY_SERVICE_ACCOUNT_JSON`** (a Google Cloud service account with "Google Play Android Developer API", invited in
  Play Console with release rights for Sketchline Lion) – in the Environment `release`; never in a file, never in chat. Not set: play.yml keeps the
  bundle with the run as before (he uploads it), play-promote fails and says where to put it. Open testing itself is set up once in Play Console.
* **To a part of the phones first (27-12-2026 – his words: "सुरुवातीला 10% Users साठी Rollout कर … 25%, 50% आणि शेवटी 100%"):** `play-rollout.yml` (by hand) – `percent` 10 / 25 / 50 / 100, `halt`, or `status` (what each track has); the version must be a completed beta;
  the others keep what they have; never fewer than before, never an older version. While a version is rolled out or halted the Sunday run leaves it alone.
* Test: `tool/play_publish.test.mjs` (a stand-in of Google – token, edits, tracks; nothing reaches Google) – in `build.yml`. Tried against
  Google itself on 17-12-2026 (play.yml run #38: 3.233.0, version code 100038, in "beta" with its notes). The Open testing track was then found
  PAUSED in Play Console ("This track is paused" – nobody could join) and was resumed by him: a paused track is Play Console's own – the API
  cannot see or change it; when "Join the beta" is not offered, look there first.

## 3.236.0 – no workflow, no request; the app opens faster; Apply at once; HR's sign-in renewed beside the requests (17-12-2026)
* His words: "ekhada employee leave apply krayla gela ani workflow setch nahi tya site cha tr tyala apply ch krta ale nahi pahije direct message
  screen la disel he set nahi ahe HR la contact kra … app opening slow aahe chek kr te pn fast hoyla haw leave madhe gelo app madhe lagech apply
  button yet nahi te speed wadhaw … HR modual adkt aahe fast kam krtana te pn speed up kr".
* **No workflow, no request** (rcl-hr `lib/wfroute.js`, its PR #260): `lib/ui/no_flow.dart` (`isNoFlow`, `NoFlowCard`, `showNoFlow`, `isNoFlowError`) –
  Leave: myLeave `ask` {ok:false, words} → the card on the page (`leave-noflow`), Apply shows the words (`noflow-sheet`), the form's Send gives way
  to them (`leave-ask-noflow`); "Set a day right": myMonth `reg.flow` → `reg-noflow`, no Send; the day sheet's Regularize shows them; a punch from
  outside: myAttend `outside_ok` false → `att-outside-noflow` instead of "Punch … from here – with reason". A refusal 'noflow' puts the words in
  place of Send. An HR server of before (none of these fields): as before.
* **Apply at once** (`leave.dart`): also on what was read before (HrCache); the form takes the live balance when the answer comes (`LeaveAskScreen.live`).
* **An HR-only site opens at once** (`session.dart` `kHrSnap`, `_openHrKept`, `_confirmKept`): its sites kept when it was opened (no HR data) –
  the next opening is Stage.ready at once and the Portal's `me` confirms it beside: signed out → the sign-in (nothing kept); not his / Mechanical
  now → opened the normal way; no network → it stays. Signing out removes it. A site with Mechanical: as before.
* **HR's sign-in** (`api.dart` `kHrCookie`, `hrKeepFor` 13 min, `hrRenewAfter` 11 min): kept with the Portal's sign-in in the phone's safe and used
  by an opening within 13 minutes (no ticket, no sso); after 11 minutes a new one is made BESIDE the requests – none waits (the old one stays good
  90 s – rcl-hr api/sso). `forget()` (sign-out) and "Sign out of HR" forget it – before, sign-out left it in memory until the app closed.
* Test: `test/no_flow_test.dart`. What's new 55.

## 3.237.0 – a step says what it is; who is told at the end (18-12-2026, rcl-hr "Smart approvals" – its PR #261)
* His order "LION ERP HR – Intelligent Approval Engine: अंतिम अंमलबजावणी आदेश" (web and app on the same server logic; correct labels and step
  numbers; backward compatible): rcl-hr `lib/wfresolve.js` works out ONE request's road – one person once, "Verification + Final approval" when he
  does both, the final approver last, the people only told at the end in `flow.fyi`.
* `leave.dart` – `stepLabel(c)` (the server's `label` / `what`: Verification · Final approval · Verification + Final approval · Verification + Approval ·
  Approval · Head Office; a server of before: as before), `fyiOf`, `fyiStep` – `flowRoad` ends with "Told at the end – <names> · For information"
  (not counted in "Step X of N"). In: My Requests (`my_requests.dart`), Leave, "Set a day right" (`regRoad`), HR → Approvals' chain line and a
  flow's steps (`hr_office.dart` – "then told: …"). Nothing of what is sent changed. Test: `test/smart_steps_test.dart`. What's new 56.

## 3.238.0 – a punch sent again by itself when HR is busy; HR Home in one request (18-12-2026)
* The morning's 504s (HR's database overloaded at the attendance peak) and his order "Permanent Performance & Reliability Hardening": "Network किंवा
  Server Error आल्यास Attendance सुरक्षितपणे Retry होण्याची व्यवस्था कर. चुकीची किंवा Duplicate Entry तयार होऊ नये".
* **The punch** (`attendance.dart` `_send`; `core/attend.dart` `punchAgain`, `punchWait`, `kPunchTries`): answered 502 / 503 / 504, "busy" or no
  answer ('net') – the SAME punch (its `client_id`) is sent again by itself, up to 3 times more, after 1.5 s, 3 s, 6 s (+ up to a quarter by chance);
  rcl-hr keeps a punch with one number once (its answer says `again`) – never marked twice. A refusal of the server is final, never sent again.
  The waiting screen says "HR is busy – sending again (n of 4)…" (`PunchWait.again`).
* **HR Home** (`hr_shell.dart` `_homeParts`): its seven parts (myMonth, myLeave, myRegs, myHr, teamRegs, myQuick, myDocState) in ONE request – rcl-hr
  `myHome` (each part answered by itself, checked as before); an HR server of before (400): one request a part from then on (`hrNoHome`).
  Back to the app: Home is read again as before (3.198.0 – a power given in the Portal shows at once) – now in one request. `myHome` is one of the
  safe reads (`_hrSafe`).
  Back from the marking page (`_mark`): only his day and his month are read again (`_load(light: true)`) – nothing else of Home changes by a punch.
* Test: `test/hr_hardening_test.dart` (FakeServer `hrHome`, `hrPunch504`, `hrPunchKept`). What's new 57. NOT checked on a real phone.

## 3.239.0 – Approved / Rejected show what he decided (18-12-2026)
* His words: "app madhe approvals madhe waiting diste but approved and rejected madhe je kel te disat nahi … adhi je approved kel asel tr approved madhe and
  reject kel asel tr tyat ghe". HR → Approvals → Approved / Rejected (`hr_office.dart` `_doneCard`, keys `done-<kind>:<ref>`, `done-mine-…`, `done-waits-…`,
  `done-now-…`, `done-papers-…`): rcl-hr `myDecided { tab }` (its PR #276) – a leave, a day set right and every other thing of the Approval Workflow whose
  step HE decided that way, the ones of before too, newest first: whose, what, "You approved / refused · when · as <step>", his note, where it stands now
  (Approved · Rejected · Waiting – "Now waits for …" · Taken back), a leave's papers (to look). The punches from outside / new employees as before
  (flowList). An HR server of before (no myDecided): the tabs as before. `myDecided` is one of the safe reads (`_hrSafe`). What's new 58.
* Test: `test/approvals_done_test.dart` (FakeServer `hrDecided`). NOT checked on a real phone.

## 3.240.0 – a punch from outside: Send back with a question; he answers in My Requests (18-12-2026, rcl-hr #278 / #279)
* His words: "outside punch out madeh user jewa punch out krto ani te approval kona akde pending aahe te user la disaw approval accept hotey ki refuse reject hotey
  tya war tyachi attendace lagel ki nahi … chat pn krta yawa"; then "he sagle krun final aab de".
* HR → Approvals → a punch from outside opened (`hr_office.dart` `ApprovalOpenScreen`): "Send back with a question" (`appr-back` – only where the server says
  `back`, under Reject / Verify) → `askSendBack` → `flowDecide { back: true, note }`; it stays open, the question shown (`appr-talk` – TalkView); nothing is
  decided by it. My Requests (`my_requests.dart`): a punch from outside with a question – the answer box (`AnswerBox` kind `outside_punch`), its answer's
  `flows` read back. Who it waits for, approved / refused and the reason were there already; the notifications are the server's (rcl-hr `flowTell`).
  An app of before: the For my approval card of a punch from outside (wfMine `back`) had Send back already; it cannot answer from My Requests.
* Test: `test/outside_talk_test.dart` (FakeServer `hrMyFlows`, `flowDecide` back, `myReqAnswer` outside_punch). What's new 59. NOT checked on a real phone.

## 3.241.0 – Leave and Regularization as his pictures; delete an approved one; this month first; papers shown at once (18-12-2026, rcl-hr #282)
* His words: "ledger and rules optiion remove kr app amdhun te nahi disle pahije fkt request approved and rejected as thew"; "approval leave app madhun pn delet
  krta yaw" – his answers "दोघेही", "Month open असेपर्यंत"; "same regularizetion pn delet krta yaw app madhun doghana pn"; "approve and refuse nantr chattong and
  proper atatchment show hoyla hawa"; "adhi by default current month war asel te dakhwel jr user la maghche bghaych assel last 3 month prynt bghu shakel"; his
  approved pictures App_Leave_screens / App_Regularization_screens.
* **Leave** (`leave.dart`): three tabs only – Waiting · Approved · Rejected (`leave-t-wait` / `-ok` / `-no`; a deleted request stands under Rejected); no Ledger,
  no Rules. A request opened: its papers at once (`PaperStrip`, `lvd-papers`), its question and his answer (`lvd-talk` – `TalkView`, `AnswerBox` kind `leave`);
  an APPROVED leave is deleted by him while its month is open (rcl-hr `myLeave` `can.delete`, `leaveCancel`); a closed month: "ask the HR office".
* **Regularization** (`attend_reqs.dart`): Waiting · Approved · Rejected · To approve (`regs-t-mine` / `-ok` / `-no` / `-team`); a request opened: the day now
  beside what he asked (`regd-compare` – `myMonth`), its question and his answer (`regd-talk`), Delete (`regd-delete` – `myRegDelete`: waiting, or approved
  while its month is open; the day goes back to what it was). "Deleted" on its road.
* **Who decides** (`hr_office.dart`, `team_hist.dart`): the line of his attendance asks `h3: 'this'` (this month – `h3p`; an HR server of before: 3 months as
  before); opened from a request: This month · Last month · 2 · 3 months; Reject · Ask · Approve in ONE row (Ask = Send back with a question); Approvals →
  Approved: "Delete…" with the reason (`done-del-<kind>:<ref>` – `leaveRemove` / `regRemove`, only where rcl-hr `myDecided` says `del`).
* **`lib/screens/paper_strip.dart`** (`PaperStrip`): a leave's papers as tiles – a photo's own picture, a PDF's sign – opened full screen inside the app
  (`FileViewer`); on his request, his team's card and the workflow's card (`leavePapersChip`). Nothing is kept on the phone.
* Tests: `leave_flow_test`, `leave_book_test`, `team_hist_test`, `screens_test` (3.241.0). What's new 60. NOT checked on a real phone.

## 3.242.0 – Minimum First Hour Billing (22-12-2026, Mechanical update-361)
* His briefs "Minimum First Hour Billing" and "IMPORTANT ADDITIONAL REQUIREMENT": a work with a First Hour rate in its BOQ (hour slabs on each day's
  hours, the first "up to 1 hr"), 1 to 60 minutes in a day = its full first hour, above 60 minutes as before; each machinery its own ON / OFF in Asset
  Master – OFF by itself, one contractor's machinery ON by itself (which one is the server's – never named in the app); a choice by hand never written over.
* `lb_print.dart` `mfhSlabs` / `mfhHrs` – the web's and the server's rule, letter for letter; `itemDaySegs(…, mfh:, mins:)`; `bill.dart` `mbMachine`
  (a line's `min` and "(min. 1 hr: n days)", the bill's `mfh` – only when ON, as `otNoRate` – and `minHr`), `lbFig` (`'mfh': 1` – a saved bill printed as it
  was made); the Log Book print: ACTUAL WORKING HOURS · BILLABLE HOURS · FIRST HOUR / AFTER FIRST HOUR, "MIN. 1ST HR: <work> 0.5 HR → 1 HR" on the row of that
  work, Format G's BILLABLE HRS and its 1ST HR / 2ND HRS of each work as billed. **The app's bill, the web's `mbMachine` and the server's
  `billMachineCalc_` stay the same** (`test/min_first_hour_test.dart` against `test/fixtures/bill/web_mfh.json` – the web's own bill AND Log Book sheets).
* Asset Master (`machine_form.dart` `mf-mfh`): sent ONLY when changed by hand (`mfhTouched`) – else as saved, or its owner's default (`_mfhDefOf` – the
  master's `mfhDef`); `masterChanges` "Minimum First Hour Billing" No → Yes; Edit selected `mfh` (Yes / No); `Machine.mfh` / `mfhOwn` / `mfhDef`. The bill's
  working (`billing.dart` `_calcBox`): "Minimum First Hour Billing (Asset Master): 02-10 0.5 hr worked → 1 hr …". What's new 61.
* Tests: `test/min_first_hour_test.dart`, `screens_test.dart` (3.242.0). NOT checked on a real phone.
* **Another work of a saved day** (Mechanical update-362 – his words: "HA ERRRO FIX KAR SAME DAY CHA I KONW SAME DAY ENTRY KRTOY VEHILE NUMBER SAME AAHE
  WORK HYDA SAME AAHET BUT BHAU TIME WEGLE AAHE … SAGLE SATHI FIX KR"): the Log Book entry screen (`logbook.dart`) shows no "This day is already saved –
  this entry is added to it as work N …" line for an entry added to a saved shift (`addTo`) – only "Work N of this day" (`lf-addto`, the web's tag); it is
  sent with `add: 1` and saved into that shift as before. Test: `screens_test.dart` "(3.31.2 – update-143) …".

## 3.243.0 – Edit Log Book: each time of an entry by Time in its own boxes (22-12-2026, Mechanical update-363)
* His words with two pictures of Edit Log Book (a Time row with "split: 09:00–13:00, 14:00–15:30" and a second row "work 2 of this day"): "HE AS DAKHAU NKO
  YA ULE SPLIT ADN 2 WORK OF THIS EDIT LOG BOOK MADHUN EDIT KRTA YEINA PRATEK ENTRY EDIT KRTA YWIL AS BAANAW"; his pick "एका row मध्ये प्रत्येक वेळ".
* `core/log_edit.dart`: a row by Time keeps its times (`LxRow.sl`; `times`, `timesOn`, `setTimes`, `typeTime`, `addTime`, `removeTime`, `typedBreak`,
  `timesBad`) – one time = From / To as before; several = each its own From / To. `tBrk` stays the web's / server's (the typed break + the gaps between
  the times); the Break box shows and takes only the typed break. Sent: a row's `_parts` `ts` / `tb` (every time, as the web's `lxTimePart`); a single
  row with several times (or that had them) `tSlots` (the list) + `tBreak` (the typed break) – the server's `logExtra_`. "time n: …" in red for a time
  not finished, out of order or overlapping (`f.timeNote` – the web's words). No "split:" line (`splitText` gone).
* `screens/log_edit.dart` (`_timesRows`, `_slotBox`, `_slotTime`): each time's From / To (keys `lxt-tStart-<i>` / `lxt-tEnd-<i>` for the first,
  `lxt-tStart-<i>-<j>` / `lxt-tEnd-<i>-<j>` after it, AmPm under each), × (`lxt-x-<i>-<j>`) when there are several, "+ Time" (`lxt-add-<i>` – refused
  while the last time is not finished) and the Break box. Another work of the day stays its own row.
* Tests: `test/log_edit_test.dart` (update-363 – the model; his 23-10 with work 2), `screens_test.dart` (3.243.0). What's new 62. NOT checked on a real phone.

## 3.244.0 – the contractor's invoice and the Excess Debit (22-12-2026, Mechanical update-364)
* His words: "MI FKT CONTRACTOR BASIC TYACHI GST HE 2 NCH TAKEL OK SYSYTEAM TE BGHUN AUTO KAREL … BILL FINAL SYSYTEAM MADHE JO DATA AAHE TYACH PRAMANE HOIL
  MG JR CONTRACTER NE JAST BILL DILE AMOUNT H TR SYSTEAM JE BAROBAR AE TE DEBIT KREL"; his answers: less – "Bill submit होऊ नये", "Invoice No आणि तारीख पण",
  "CGST आणि SGST वेगळे"; his approved papers RA63_bill_with_Excess_Debit_Note and RA63_example_diesel_and_excess.
* `core/bill.dart` – `billXd` (in `mbTotals`), `billXdBlank`, `billXdOn`, `billXdWord`; `billPay` = his invoice's Net Payable when it is on. The bill
  stays the system's (A − B − C = D, GST and TDS on D); `b['xd']` = { no, date, S, cE, cF } typed + `full`, `aHalf`, `aG`, `G`, `exB`, `exC`, `exS`,
  `X` (= S − D + each GST above the system's), `less`, `I` (= G − H − X = D + GST − TDS). Typed: "Without the debit" (`pFull`) is not used. **The app's
  `billXd`, the web's `mbXd` and the server's `billXdCalc_` stay the same** (`test/excess_debit_test.dart` against `test/fixtures/bill/web_xd.json` –
  made by the web's own test/excess-debit.test.js, `XD_FIXTURE=`).
* The papers: the Abstract (A – D as today, then S, E, F, G, H on D, X, I and the check line – its own `<style>`), his Tax Invoice (`xdInvBill` – his
  number and date, each vehicle at the system's amount, "BILLED ABOVE THE LOG BOOK & BOQ"), the Excess Debit Note (`xdNoteHtml` – after the diesel's;
  its number `xd.dnNo` comes from the server at submit, after the diesel's). The bill screen (`billing.dart` `_xdBox` – keys `mb-xno-<i>`, `mb-xdt-<i>`,
  `mb-xs-<i>`, `mb-xc-<i>`, `mb-xg-<i>`; `mb-xd-ok-<i>` / `mb-xd-bad-<i>` / `mb-xd-hint-<i>`; his invoice, the system's and the excess as cards;
  `_xdRows` – D, S, GST, G, H, X, I, `mb-xd-net-<i>`); sent as `net: billPay(b)`. The vendor ledger's line says "Excess Debit − X (contractor's invoice …)".
* Tests: `test/excess_debit_test.dart`. What's new 63. NOT checked on a real phone.

## 3.245.0 – Smart Onboarding on one screen; IN / OUT without a camera; the company's own categories (22/23-12-2026, rcl-hr #291 / #292)
* His words: "SMART ON BORDING MADHE … USER LA SAMAJTCH NAHI ATA KARAYCH KAY ANI KUTHE CLICK KRAYCH … FIRST EASY TO USE AND UNDERSTAND"; "kahi user che
  camera kahich chalat nahye … jar off kel tr lagech tyana fkt location wrun houn jail ha but kiti days sathi"; "category banwata yawit"; his pictures approved.
* **Smart Onboarding** (`smart_verify.dart` `SmartVerifyV2`): ONE screen – this replaces the steps of 3.201.0. Who verifies: the papers as cards (what Lion
  read; Matches · Send back; a paper pressed opens big – `_SvPaperScreen`), his work, his salary, and ONE bar at the foot (`smart_onboard.dart` `_foot`) that
  says what is still to do and then sends. Who approves: the same page to look at, Approve / Revert / Reject. The server's checks (`need`, `left`, `todo`) as before.
* **A punch without a camera** (`attendance.dart` `_camOff`, `punch_look.dart` `PunchWait(camOff:)`): rcl-hr `myAttend` `camera_off { from, to }` – no selfie is
  opened, no photo asked for or sent, no face check; everything else of a punch as before (from outside: his reason and a photo of the place, as before).
  Ended by HR meanwhile (the server asks for the photo): his day is read again and it says so. An HR server of before: the selfie as always.
* **Categories** (`lib/core/hr_cats.dart` `HrCats`): the names come with HR's sign-in (`cats`) and `neSetup`; **a NEW screen takes `HrCats.name` /
  `HrCats.choice`** – never the four names written again.
* Tests: `test/smart_onboard_test.dart`, `test/camera_off_test.dart` (+ pictures `s245_*`, tag golden). What's new 64. NOT checked on a real phone.

## 3.246.0 – HR Home's Quick actions at once; Home and the salary asked beside his day (23-12-2026)
* His words: "app chalu kel kel quick actions ani salry slip as adkun mg yete qick lagech optiuion disat nahit yar te pn fix kr". Measured in HR's live lines: his
  day (`myAttend`) 0.6 – 1.6 s, THEN `myHome` 1.7 – 2.8 s, THEN `myPayLive` 1.3 – 1.9 s – one after the other.
* `hr_shell.dart` `_loadNow`: `myHome` and the salary (`_warmSalary`) are asked BESIDE `myAttend` (the same number of requests). **`myQuick`'s last answer is kept on
  the phone** (`HrCache` – sealed, his person / company / site, gone at sign-out) and its signs stand at once WITHOUT counts (`_quickKept`), also over the skeleton
  of the first opening of a day; the server's word replaces it – a power taken away hides its sign then (this replaces "never kept on the phone" of 3.198.0; its
  page is refused by the server as before). The salary itself is still kept in memory only. No server change. What's new 65 (+ Mechanical update-365's CNG line).
* Test: `test/hr_hardening_test.dart` (3.246.0). NOT checked on a real phone.

## 3.247.0 – no stock = no entry (23-12-2026, Mechanical update-366)
* **No stock = no entry** (Mechanical update-366, 23-12-2026 – his words: "stock nasel tr entry thet nakaraychi ahe"): the server refuses a diesel issue / transfer
  without stock ("Stock short – not saved. …"); "Keep as stock short?" is not asked any more (its words do not begin with "Not enough"); an entry made with no
  network stays on the phone with the reason. The line under the quantity: "more is not saved". What's new 66.

## 3.248.0 – the Pending Log Book's print has the diesel given (24-12-2026, Mechanical update-368)
* His words: "pending log book chi print kadhto n yat mala tyach period madhe dilel diesel pn disayla pahije ek coloum madhe". `core/dash.dart` `pendPrintDoc(diesel:)`,
  `screens/pend_print.dart` (asks `diesel: 1`): "Diesel given (Ltr)" – the whole period, with the total; another fuel with its own unit; a server of before: no
  column. Print and Excel. Test: `test/dash_test.dart`.
* The Log Book entry (Mechanical update-370 / 356): no reason is asked for a Start above the last Close when the server says `startOpen` (own machinery, days before it not
  entered yet) or `startFree` (`logbook.dart`); the Close that must be the next Start is the server's word.
* Smart Onboarding, his work (24-12-2026, as the web – rcl-hr): the project is ready by itself – the site's only project, or where the site has none a new
  one with the site's own name; no "no work place" note while the site has a place for everybody. Test: `test/smart_onboard_test.dart`.
* Monthly Diesel & Average (Mechanical update-375, 24-12-2026 – "km unit eka thikani rahude"): `monthlyDoc` – the unit once in the Unit column (KM over Hrs), the readings without it, the date under
  each in words ("23 Dec"). Test: `test/avg_share_test.dart`.
* Dashboard → Log Book → Pending Log Book (Mechanical update-377, 24-12-2026 – "ethe pn mala own rental as krta yaw"): All · Own · Rental (with Hired) in the list itself, each with its days (`lbpo-…`); its
  Print takes it; the Ownership on top sets it again. Test: `test/screens_test.dart`.

## 3.248.0 – the iPhone app made ready for the App Store (24-12-2026)
* His words when the Apple Developer account came: "ata sagle kahi banwayla chalu kr prt ekdda audit kr … aplela apple store warun apli app return reject kahich zale nahi
  pahije". **`lib/core/iphone.dart` `onIphone()`** is the ONE question; Android stays as it is. What goes into App Store Connect (texts, App Privacy, the
  reviewer's notes, the keys, the last checks): `docs/APP_STORE.md` – changed in the same piece of work as what it describes.
* **No other phone's words** (App Review 2.3.10): `phoneWords` (the way to the permissions), `newsList` (What's new without the lines about Android; nothing at the first
  opening), the Play rule / the move to Google Play / the update by a file / "Check Update" are not on an iPhone; "Share app" only with `APPSTORE_URL`. **A NEW text
  that names Android, Google Play or an APK** asks `onIphone()` first – `test/iphone_test.dart` refuses it in a place it does not know.
* **The AI services are NAMED before anything goes to them** (5.1.2) – `consent_gate.dart` `lionMay(context)`, once a phone: "Anthropic and Google". It is the one place of the
  app that says it – Apple asks for it; everywhere else the word is Lion. Asked before: the assistant / Ask Lion, speak to type (also the Smart Log Book's), a paper
  (My documents, the first papers screen, Smart Onboarding), his photo. No: nothing is sent – the HR office adds the paper / he types. **A NEW thing of a person that
  goes to an outside service** asks `lionMay` first. Android: its words as before.
* **Nothing about money** (3.1.1): `PayScreen` / `payChip` on an iPhone say only that HR is not open and whom to ask. **A NEW price or payment** is never on an iPhone.
* **"Delete my account…"** (5.1.1 v; every phone): Privacy → `account_delete.dart` → the Portal's `deleteAsk` (rcl-portal, the same day) – a request; a Portal of before: the
  website's steps.
* **The notice's buttons** on an iPhone: "I agree" / "Not now" (5.1.1 iv – "Allow" is the phone's own word). The camera's "no": `photo.dart` `cameraSaid` (every use of the camera).
* **Push** (`push_fcm.dart`): Firebase's settings come as dart-defines from the GitHub secret `GOOGLE_SERVICE_INFO_PLIST` (`kIosPush`; not set = no push, all else works); only the
  Portal's ONE engine sends to an iPhone (never Mechanical's own, no topic); a notification is known by its number – `Alerts.noteNum`, the same as rcl-portal's.
* **The project:** Info.plist's words of every permission (also Apple Music's – the file chooser contains it: ITMS-90683), `PrivacyInfo.xcprivacy`, `Runner.entitlements` (push),
  "remote-notification"; **iPhone only** (`TARGETED_DEVICE_FAMILY = 1` – an iPad runs it in the iPhone's size). `appstore.yml`: a plain Flutter build, no Shorebird, Xcode 26 or later
  asked, the finished app looked at (the words, the manifest, push) before it goes to TestFlight; the Fastfile switches Push Notifications on for the App ID.
* Calls (Lion Meet) and FALCON are not in the iPhone app yet. NOT checked on a real iPhone; the signed build and push not tried (they need the two keys).
* Test: `test/iphone_test.dart`; `FakeServer.deleteAt`.

## 3.248.0 – the attendance page comes back by itself when the network is back (24-12-2026)
* His picture of the page left at "No internet connection" with OUT still to mark: "asa issue yetoy check kr and reason deun fix kr lagech". Measured: that phone had no
  internet of its own (Google's own check failed on it too) while HR took everybody else's OUT of those minutes; the page, once at "No network", stayed so until it was pulled down or the app opened again.
* `attendance.dart`: while "No network" is shown and the page is in front – every 5 s the phone's own internet is looked at (`NetMonitor.checkInternet`), and when it is there his
  day is read again (`_netBack`; a server that did not answer then: not again for 20 s). **Nothing is ever marked by itself** (no network = no punch, 21-11-2026). A press while it is
  shown asks our server first – still none: said at once, before a selfie. The bar says what is going on (`att-wait` – the ring was white on the pale bar). HR Home already tried again by itself.
* Test: `test/hr_hardening_test.dart` (24-12-2026). NOT checked on a real phone.
* 3.248.0 (24-12-2026): What's new 67 – for everything of the day; his word: beta and the same day to everybody (play-promote by hand).

## 3.249.0 – the phone's safe never holds the app (25-12-2026)
* His words of a OnePlus Nord CE4: "app open hot nahi sagle kel uninstall all permission dile tri pn … preparing your workspace 5 percentage che pudhe nahi jat". 5 % = the first
  reading of the phone's safe (Android Keystore – `SecureKeep`): on that phone no answer came, and `Session.start` waited for ever – also after the app was removed and put in again.
* `lib/core/safe_keep.dart`: **`TimedKeep`** – every asking has 8 s; no answer = `down`: the rest is refused at once, tried again every 20 s, a late answer brings it back. **`SoftKeep`** (what
  `Api.keep` is on the phone) – not readable = "not there", not writable = kept in MEMORY while the app runs (never a plain file); the safe back: his sign-in of meanwhile is put into it, or –
  nobody signed in – his kept one is used (`onBack` → `start` again). **`SoftKeep.strict`**: entries not sent yet (`kept_…`), HR's file key, the attendance key, the app lock – a fault stays a
  fault. The app lock and `HrVault` get the `TimedKeep` itself. **A NEW thing kept whose loss matters** goes into `strict`. `Session.start` never ends on the opening screen: any fault → the sign-in with `safeWords`.
* On a phone whose safe stays silent he signs in at every opening of the app (the sign-in is never written anywhere else). Test: `test/safe_keep_test.dart`. What's new 68. NOT checked on that phone.

## 3.250.0 – a chat message of any length (25-12-2026, rcl-hr's `lib/sendback.js` of the same day)
* His words: "user la fkt 300 ch limite ahe text or word kahi tri so te limit nkoy unlimited kr kiti pn motha small message dila jau shakel doghan kadhun".
* `lib/screens/req_talk.dart`: the approver's question (`back-box`) and the employee's answer (`answer-box`) have no limit, Enter = a new line; the server keeps them whole with their
  lines (over 20,000 letters it says so; an HR server of before cut at 300). The question's window scrolls above the keyboard. On an approver's CARD (`TalkView(fold: true)`) a message over
  400 letters or 10 lines shows 8 lines and "Read all" (`talk-all-<i>`); opened, and for the employee: always whole. **A NEW list with the chat** gives `fold: true`.
* Test: `test/send_back_test.dart` "(3.250.0) …". What's new 69. NOT checked on a real phone.

## 3.251.0 – leave & attendance policy (25-12-2026 – the owner's instruction; rcl-hr `lib/attpolicy.js`, `lib/act_attpolicy.js`)
* The SERVER decides every rule (current app versions obey it too); the app only shows it before he fills anything. An HR server of before / a rule OFF: every screen as before.
* **`lib/screens/att_policy.dart`**: `LeaveCal` – the booking calendar of "Apply for leave" (rcl-hr `myLeave` `notice` { days, today, earliest, renew_at, words }): the days that cannot be
  asked for are grey and never chosen, pressed they say when a leave can begin (Marathi and English, the server's words), it opens on the first free day and is asked again at midnight
  India; `SpecialAskScreen` / `askSpecial` – an emergency leave or a late correction with proof (`mySpecialAsk`, papers by `mySpecialFileUrl`; decided on the web by the HO HR);
  `specialCard` (My leave, `myLeave` `special`; taken back while it waits); `uaNote` ("Unauthorised Absence – Actual 1, Recorded 2" of a day – `myMonth` `ua`); `AttPolicyScreen` (menu →
  Leave & attendance policy – `attPolicyMine`).
* Leave: "Pending – not approved" on every waiting request. Regularize: "Send before …" (`reg_until`); after it (`reg_open` false) no Send – `regEnded` leads to the late correction.
* **"Update available"** (`play_update.dart` `playAsk`, `play_rows.dart` `showUpdateThere`): the app's own box before Google's sheet – Later (quiet for 20 hours) · Open Play Store · Update now;
  nothing is blocked by it. `tool/play_publish.mjs`: releases go with Google's in-app update priority 5; `promote --only <code>` refuses another beta than the one named.
* Test: `test/att_policy_test.dart`. What's new 70. NOT checked on a real phone.

## 3.252.0 – the company's policies accepted with an OTP, then the app opens (26-12-2026, rcl-hr step 40)
* His words: "client che company policies … user employee policy accept krel nantr app chalu hoil ani tyach te acceptance normal acceptance nasel as a degital signuture sarke asel";
  "compny policy first page war mark in out nko deus … ajun simple kr … read as nko … user la floww samjw"; "ok otp theu"; his pictures; "ok proceed".
* **`lib/screens/policy_gate.dart`**: `PolicyGateScreen` – 1 Policy (the policies' OWN pages one under another – rcl-hr `myPolicyFile`, drawn by Android's PdfRenderer; a page touched opens
  big; one button "Accept – get OTP") · 2 OTP (`myPolicyOtp` – to his own number, the Portal's; read from its SMS by `SmsCode`; `sendfailed` → by e-mail by itself; the sixth digit accepts –
  `myPolicySign`) · 3 the stamp, "Open the app". Shown by `DocsGateHost` (docs_gate.dart) when `myGate` says `policy` – before Home, no way past it; HR not reached = the app is never
  locked; `later` (no code could be sent at all) = let in today. A policy published while the app is open: the next IN / OUT is refused (403 `policy`; the punch says `pol: 1`) and the same
  three steps open over the page (`openPolicyGate`), then he presses again.
* **Menu › Company policies** (`CompanyPoliciesScreen`, `PolicyReadScreen` – moved there from hr_me.dart): when accepted, the stamp, the version, Read the policy, his accepted copy
  (`myPolicyCopy` → Downloads), all versions (`versions`). A policy of words only: read and ticked, as before. An HR server of before: as before.
* It is an ELECTRONIC ACCEPTANCE with its proof – never call it "digital signature" on a screen (rcl-hr's CLAUDE.md). An iPhone cannot draw the pages: "Open the policy (PDF)".
* Test: `test/policy_gate_test.dart` (+ pictures `s252_*`; `POL_PAGES=<folder of PNGs>` draws a real policy's pages). What's new 71. NOT checked on a real phone, nor a real SMS.

## 3.253.0 – "Not available" in the papers window itself (26-12-2026, rcl-hr of the same day)
* His words with a picture of "IN / OUT is stopped": "user kade document nastil tr not available karaych optoin app madhe ajun pn nahiye te pn de jene krun sign in adnar nahiye"; "driving
  licence saglena compulsory nahiye, je driver aahet tyanach aahe"; "operators yana pn licence compulsory aahe" (that part is the server's – `todo` does not list it for anybody else; current apps obey it).
* `lib/screens/not_available.dart` – ONE question (`askNotAvailable`) and ONE pill (`NaPill`) for My documents and the sheet at the opening (`papers_time.dart`, `pt-na-<key>`): only where rcl-hr
  `myGate` says `allow_na` (never Aadhaar, the bank paper, a driver's / an operator's licence, a paper Lion says is another one); marked (`myDocNa`) – what is left is asked again, nothing left = the sheet closes. **A NEW place that
  asks for a paper** uses these two. An HR server of before: the sheet as before. What's new 72. Test: `test/papers_time_test.dart` (3.253.0). NOT checked on a real phone.
* **PAN "Not available" = one month** (his words: "pan not available kel tr user la prt pop up de 1 month madhe pan dya nahi tr parat not avilble cha option disnar nahi, purn block"): the answer of
  `myDocNa` carries `pan` { until, words } (rcl-hr `lib/panmonth.js` – the month is the server's); `showPanMonth` (`pan-month`, only OK takes it away) in all three places (the sheet, My documents, the
  first papers screen); My documents says the last day under it (`doc-na-until-pan`). An HR server of before: nothing of it.

## 3.254.0 – the phone's location asked in three ways (26-12-2026)
* His words with a picture of "Your location could not be found – stand in the open and try again." at OUT (a vivo, Android 14): "location find hot nahiye urgent fix". Measured: the same phone had
  given its place exact to 6 m seven minutes before (`hr_track_points`), at a work place – the phone's Google location gave nothing for 25 s; the server had refused nobody for his place.
* `lib/core/gps_fast.dart` `FastGps.fix`: Google's most exact reading as before; on Android nothing good after 4 s (`ownAfter`) – beside it **Android's own GPS and network, not through Google
  Play services** (`android/…/PlaceKit.kt`, "rcl/attend" `place` / `placeStop`); after 7 s (`easyAfter`) also Google's easy reading (Wi-Fi and masts). The first good one counts – every rule stays: not
  older than 15 s (Android's own: by the phone's running clock), as exact as the site asks, a made-up location refused, within the same 25 s. A phone that answers at once: nothing changed.
  None: `AttendKit.where` says what to do step by step (battery saver, Google Maps until the blue dot, again at once, restart). The background places (hr_track, vl_gps): as before.
* What's new 73. Test: `test/gps_fast_test.dart` (3.254.0). NOT checked on a real phone – such a phone first.

## 3.255.0 – IN / OUT first: a punch is never lost on the way, never marked twice, never said to be marked before HR said so (26-12-2026)
* His order "PRIORITY 0 — ATTENDANCE IN/OUT PROTECTION": "Internet बंद झाल्यास विद्यमान offline punch सुरक्षित ठेव आणि network आल्यावर automatically sync कर … Duplicate punch आणि punch missing होऊ
  नये … Server confirmation मिळाल्यावरच Attendance successful दाखव … Internet slow असतानाही योग्य processing status दाखव … Existing security rules बदलू नको".
* **`lib/core/attend_send.dart` is the ONE way of a punch to HR** (`attendSender(session)` in attendance.dart): `AttendSender.send` – the photo's address, the photo, the face, the punch, each sent
  again by itself (`punchAgain`, 'later', the photo's place) with the SAME number; `punchRefused` – a punch leaves the phone ONLY when HR has it or a RULE of HR refused it (before: at any answer but
  "no network" a kept punch was removed – HR busy = lost); a sign-in / ticket / 5xx never is a refusal; `AttendSync` – what waits goes when the page or HR Home reads, on coming back to the front
  and every 20 – 60 s while one of them is open; shown as "not marked yet" (`att-kept-…`, `hh-kept-…`), the bar takes no new press meanwhile; a fault of the server five times: let go and SAID.
  **From outside his work place too** (his second order of the day: "app बंद, phone restart … Punch हरवता कामा नये"): his reason, the photos and the voice are written with the punch
  (`AttendStore.add(outside:)`, sealed) before anything is sent and go with it – also after the app was closed or the phone started again; before, they were gone when HR did not answer.
  **The app closed while a punch waits** (Android then lets nothing of it run): the phone itself says "… is NOT marked yet – open the app" after 5, 20 and 60 minutes (`KeptAlert`, attend_remind.dart); opened, it goes by itself.
  **A NEW place that sends a punch** uses these – never `ask({'action': 'punch'})` by itself.
* His decision of 21-11-2026 stands: NO network when he presses = nothing is taken. New: his press BEGAN with the network (HR answered the photo's address, asked while the selfie is taken) and the
  answer never came – that punch stays on the phone and goes by itself (`offline: true` with the phone's clocks; HR judges it as always).
* Faster: HR Home's circle hands over the day it read in the last 20 s (`AttendanceScreen.first`) – not asked twice; in the one-press way the team's requests and Lion's check are asked after the punch;
  one press at a time (`AttendSender.going`). `StillWorking` (`att-slow`): 5 s on one step – the location / the slow internet said in words.
* What's new 74. Tests: `test/attend_send_test.dart`, `test/hr_hardening_test.dart`. NOT checked on a real phone.

## 3.256.0 – the attendance reminder with its screen, sound and vibration; HR read again only when needed (26-12-2026)
* His order "Smart Attendance Reminder" (as Rapido Captain: popup, sound, vibration, from 30 minutes before the shift until the cutoff every 10 minutes, Mark Attendance / Ignore, Fix now, Test Alert), his
  approved pictures ("YESS HECH BANAW") and "ani he option on off krta yawet … in and out sathi". **HR decides** (rcl-hr `lib/attremind.js`, web Attendance alerts – IN and OUT apart, the company and each
  site; never set = OFF): `myAttend` `remind` { in, out, before, every, grace, leave }. Not there / OFF / an iPhone: the ONE quiet notification of before.
* **The plan** (`lib/core/attend_remind.dart` `alertPlan` – plain numbers, tested): IN until the late time ends – today while it is not marked, and the coming six days (never a weekly off, a holiday, a day
  of approved leave); OUT only while he is IN, until the day closes by itself. A punch that waits on the phone is not asked again. Set again at every reading of his day; signed out / out of HR: gone.
* **The phone's side** (`android/…/RemindKit.kt`, `RemindActivity.kt`, channel "sl/remind", `lib/core/remind_kit.dart`): Android's own alarm clock (exact where he allowed "Alarms & reminders"), kept over a
  restart; the phone locked – the whole screen (where "Show on locked screen" is allowed, else a loud notification); another app on top – a card (where "Show over other apps" is allowed, else the notification);
  the sound is the app's own (`res/raw/sl_attend.ogg`, made by `tool/sound/sl_attend.py`). Never faked: what Android does not allow is said on the page. Ignore ends that one; the next comes; marked ends all.
* **"Mark Attendance"** → `PushTap` `p: 'mark'` → the marking page exactly as Home's circle opens it (after the sign-in and the lock; HR's own checks); a TEST opens the attendance page and never marks. HR's test
  from the web comes as Firebase data `t: 'att'` – the phone's side shows it and answers the Portal's `api/att-ack`; the Dart side leaves it alone.
* **Attendance alerts** (`lib/screens/attend_alerts.dart`, menu `me-alerts` – only while it is ON for him): each setting read now – OK / "Fix now" → Android's page of THAT setting; the test. This is the one
  settings page of the app (his picture 4) – everything else of 06-12-2026 ("no Notification settings") stands. By itself: one box over Home, once a day (`note_layer.dart` `_reminder`). The phone's word of
  its settings goes to the Portal with its health (`att`, `att_sound`, `att_exact`, `att_full`, `att_over`, `att_batt`, `att_loc`).
* **It never stands in the way of IN / OUT:** every part of it is asked beside the day's reading, a fault is swallowed (no reminder – never no punch).
* **HR read again only when something may have changed** ("unnecessary refresh आणि duplicate API calls टाळ"; `api.dart` `hrLooks` / `hrWrites` / `hrDays`, `hr_shell.dart` `_loadNow`): Home asks everything after
  5 minutes away, a save of his, a notification, his own pull or another day; his day alone after a minute; the same question at one moment goes once; the salary only on its page; a face fetched once
  (`kept_pic.dart`); "Try again" under an error that passes. **A NEW action that only looks** goes in `hrLooks` – else it counts as a change. A power given in the Portal shows at the next such reading.
* What's new 75. Tests: `test/attend_alert_test.dart`, `test/hr_fresh_test.dart` (+ pictures `s256_*`); the phone's side: Robolectric on Android 7, 8, 13, 15 (not in this repository). NOT checked on a real phone.

## 3.257.0 – the reminder's settings one after another, the popup's first (26-12-2026)
* His test of 3.256.0 (a Samsung, Android 17): "test kel aahe but pop up nahi fkt notification yete ani sound yeto" – the test reached the phone in 2.2 s; "Show over other apps", "Show on locked screen" and "Exact time" were OFF
  there (Android's own start for an app of Google Play) and the app had not asked for the first one by itself.
* `RemindHealth.steps` (remind_kit.dart): what is off in the order it is switched on – notifications, sound, over other apps, locked screen, exact time, battery; the location never (Home asks it, the selfie the camera).
  Android gives an app no way to switch them on itself: it can only open the page. "Sketchline Lion" is the name in Android's list (the `play` flavour's label).
* **Asked as soon as the app is open** (his words of the same evening: "app chalu zale zale je permission nahit te lagech allow sathi yawet re mhanje ha problem solve hoil"): `RemindGuide` (`attend_alerts.dart`, key
  `remind-off`; `note_layer.dart` `_reminder`) – one box over Home: "Step 1 of 3", why, what to press, "Open this setting" (`aa-next-go`); back with it ON the next step stands there; all on – "All set", it goes by
  itself. At EVERY opening (and back after 30 minutes) while something is off; "Later" closes it, from the 4th time "Don't remind me". Only over Home / HR's Home; never while a punch is going, never within 5 minutes
  of "Mark Attendance" (`AttendRemind.came`) – IN / OUT never waits for it. The page "Attendance alerts" shows the same step (`RemindStep`).
* **"Mark Attendance" opens HR's Home, the circle of IN / OUT** (his words: "pop up ala mark attendace kel ki attendace madeh jatey, home page war yeyla ahway in out jithun kel jat tithe") – the reminder's own and a TEST
  alike (`main.dart` → `PushTap` `p: 'home'` → `scan_link_layer.dart`): HR's Home on the screen comes to its first page and reads his day (`AttendRemind.home`); anything else open – HR's Home over it, Back returns,
  nothing half written is lost (the route's name `kHrHome`: never opened twice). Nothing is marked until he presses the circle. This replaces 3.256.0's straight way to the marking page.
* What's new 76. Test: `test/attend_alert_test.dart`. NOT checked on a real phone.

## 3.258.0 – small mobile (no app), My assets, Advance & loan, the leave rule said first (26-12-2026, rcl-hr `lib/act_smallmob.js`, `act_assets.js`, `act_loan.js`)
* His words: "small mobiles jyanch aahet te app madhe mark krta yawet jene karun not sign in madhe te lok nahit disnar"; "reporting person site hr and head office hr ya 3 madhle koni pn bharu shakel"; "leave … 5 days adhi pop up"; his pictures 3 and 5,
  final. **`lib/screens/small_mobile.dart`**: ☰ → **Small mobile** (`me-small`) only where rcl-hr `myQuick` says `small.may`: the day's people without the app – P / A on each row, a person's sheet (IN, OUT or Later, the work place; it saves HIM alone),
  "All the rest present", Save; choosing who has no app only for the HR office (`mark`). The server decides who may fill whom, the day, the 24 hours; what it refuses stands under the name. My team shows "Not filled yet" / "Small mobile" for them.
* **`lib/screens/leave_rule.dart`**: opening Leave says the notice rule once an opening (`myLeave` `notice` – only where the rule is ON): today, from which day; closed only by OK; "Sick or a sudden trouble? Ask HR" opens the emergency leave.
* **`lib/screens/my_assets.dart`** (his picture 8): ☰ → **My assets** (`me-assets`) – a thing newly given stands on top: its details, "Have you received it?" (Yes / No – the HR office is told); the list with its value; one thing: photo, details,
  bill and papers inside the app, "Lost or damaged? Tell HR" (what happened must be written). rcl-hr `myAssets`, `myAssetAnswer`, `myAssetTellSave`, `myAssetFile`; the notification `asset_given` opens it (`openGive`).
* A page of HR opened from a notification stands under HR's look too (`hrRoute` in `scan_link_layer.dart`) – before, a dark phone showed it on white.
  Lost or stolen: his words go to HR AND his reporting person, and the sheet says the company's Asset Policy – a police complaint first, its number written there.
* **`lib/screens/my_loans.dart`** (his picture 10; "loan amount salary tun deduct hoil"; rcl-hr `lib/act_loan.js`): Salary → **Advance & loan** (`slips-loan`). `MyLoansScreen` – what is still to pay (`loanHero`), a kind he cannot ask for now is LOCKED
  with the server's reason, his requests; `LoanAskScreen` – at most the server's `max`, for what, the instalments (`loanSteps`), what is cut a month, papers; `LoanOneScreen` – the steps by name, a question and his answer, Take it back, what was
  cut month by month; the SAME screen for a person of its steps (Approvals `wf-loan-<id>` "Checks · papers n"): the company's rules one by one and the months – decided on the card as every step. My salary shows "Loan" only when there is one.
  **No rule and no number of a loan is in the app** – every limit, reason and date is the server's. The money, the rules and the payroll side are the web's alone.
* **My team on Home; the photos of IN and OUT** (his words of the same evening: "my team ha option home screen war haway" – his pick B; "app madhe in jyani kel tyanche photo pn disu de … out kelel pn photo … previous date che pn bghta yaw"):
  `hr_shell.dart` `_teamStrip` (`hh-team`, above the Quick actions; only who has a team) – IN · Not yet · Off by rcl-hr `myTeam { brief }`, asked AFTER his day and Home's parts, at most once in 5 minutes (pulled down / back from the page: at once),
  never kept on the phone; HR does not say = the strip without counts. `hr_me.dart` `MyTeamScreen` asks `photos: true`: `_punch` – the photo beside the time (`team-photo-in-…` / `-out-…`), any day of the bar, pressed – `FileViewer`; no photo = the
  time alone. The list is built row by row (slivers): a photo is fetched when its row comes. `KeptPic(url, keep: false)` – known by its place, in memory only: **a punch's photo is never written on the phone**. Test: `test/my_team_home_test.dart`.
* What's new 77. Tests: `test/small_mobile_test.dart` (+ pictures `s258_*`, tag golden), `test/my_assets_test.dart`, `test/my_loans_test.dart`, `test/att_policy_test.dart`. NOT checked on a real phone.

## 3.259.0 – every photo is taken by the app's OWN camera; the phone says why it closed the app (27-12-2026)
* His words: "urgent fix haway diesel issue krtana … photo kadhle ki app sakr band hote prt chalu hote number plate photo baki ch photo … as problem konala yeu naye". Seen in the live entries of that phone: the
  dashboard's and the dispenser's photos (taken inside the app – scan.dart) never failed; the number plate, vehicle and register – the PHONE'S Camera app in front, ours waiting behind it – were missing after the app started
  again. A phone short of memory, or one that takes an "only this time" permission back, closes an app that waits. The exact reason on that phone was not proven – hence the second part.
* **`shootPhoto` (`lib/core/photo.dart`) is the ONE way a photo is taken** – `lib/screens/photo_cam.dart` `PhotoCam` over the page he is on (`cameraPlace`): the diesel photos, the number plate (Smart Log Book's too), a bill's copy, a paper / an
  attachment (HR, onboarding, the Store), a car's photo, a call's chat. The app never leaves the screen. ✕ / Back = no photo; "Use photo" / "Take again"; zoom, focus, light; sideways turned right (`fitJpg`); the camera is given back when he goes to another
  app and opened again. **A camera that cannot be opened inside the app: the phone's Camera app, as before.** An iPhone, a computer: as before. **A NEW page that takes a photo** calls `shootPhoto` – never `ImagePicker` with the camera (the test refuses it).
* **`lib/core/exit_note.dart` + `android/…/ExitKit.kt`** ("sl/exit", Android 11 on): 12 s after the site is open, once a start – a crash / "not answering" not told yet, or the app closed and opened again within 3 minutes → the "Faults of the app"
  (`reportFault`) with Android's own reason, the memory and the last 8 endings. A person who closes it: nothing told. Only at a site with Mechanical (`reportFault`'s own rule).
* What's new 78. Test: `test/photo_cam_test.dart`. NOT checked on a real phone.

## 3.260.0 – My Team: the whole chain (27-12-2026 – his Final Plan and 16 pictures; rcl-hr step 44)
* His words: "Existing My Team मध्येच सर्व Features तयार कर. App आणि Web दोन्ही पूर्ण कर"; "Attendance Live दिसली पाहिजे. Salary आणि Monthly Calculation साठी Last Updated … Estimated आणि Final स्पष्टपणे वेगळे"; "Actual Extra Working Hours स्वतंत्र दाखव … Calculate करू नकोस".
* **`MyTeamScreen` (hr_me.dart) is the door:** `TeamTvHome` (`lib/screens/team_tv.dart`) asks `tvHome`; not on for him (409 `teamoff`) or an HR server of before (400 / 404) → `MyTeamListScreen`, the page of before, known for the time the app runs (`TeamTv.on`). HR busy: said, with "Try again" –
  never the old page. HR Home's strip says it (`myTeam { brief }` → `view`).
* The pages: the numbers (each opens ITS list – one group, never mixed), `TeamTvList` / `TeamTvListPane` (30 at a time; from 720 wide beside the numbers), search and filters (the filter saved on the phone – no person in it), `team_tv_person.dart` (Overview · Attendance · Leave · Salary – the Salary tab
  only when the SERVER says so), `team_tv_more.dart` (today live · sites · departments · compare · team calendar · team salary · the chain as a list and as a map). `team_tv_kit.dart` – the pieces; **a NEW page of My Team** takes them and `TvRead` (one reading at a time; again by itself only while
  the page is in front).
* **No rule and no number is in the app:** who sees whom, every count, every amount, "estimated / final / none" are the server's. An amount is never kept on the phone. A salary not set: "Salary not configured", never a figure.
* **Words** in three languages: `lib/core/tv_words.dart` (made from the web's list – never written by hand on one side), `tv('…')`. A test fails for a word without मराठी / हिंदी.
* Tests: `test/team_tv_test.dart` – against rcl-hr's OWN answers (`test/fixtures/tv/answers.json.gz`, written by rcl-hr `test/rig/tv_record.js`; made-up people): after a change of those actions, record again. The pictures: `TV_SHOTS=<folder>` (see the test). What's new 79. NOT checked on a real phone.

## 3.261.0 – the menu and Home, lighter; each thing in ONE place (27-12-2026)
* His words with two pictures of the ☰ menu: "ata he 2 page redesign kr he khup heavy watat aahe"; "card systeam banaw iphone setting page kas aahe tas image prt banaw ani ha app mafhe ekach gost 2 thikani nasu nko";
  "Site and modual mala setting amdhe nko aahe home screen la haway"; "My team home fkt tab haway te press kel ki tayche aat detail diste and my team madhech our team hawey mala". Look and place only – no action of the server changed.
* **`lib/ui/set_list.dart`** (`SetPage`, `SetCard`, `SetRow`, `SetButton`, `SetSwitch`, the colours `SetC`): white rounded cards on a quiet page, a small coloured sign, the name, a small grey word on the right. **A NEW row of the menu or of
  Settings** is a `SetRow` – never a box of its own; the word on the right says what waits ("4 to verify") – no red count beside it.
* **The menu** (`lib/screens/hr_menu.dart` `HrMeTab`): his name (`me-details`); My documents · Company policies · My assets; the HR office's rows; Settings. **Settings** (`HrSettingsScreen`, `me-settings`): language, attendance alerts, e-mail &
  password, privacy, App update (`AppUpdateScreen` – version, What's new, Check now, Play's auto-update), sign out. ✕ of the bar (`nav-me`) closes the menu – no second ✕ (`me-close` gone).
* **ONE THING, ONE PLACE – before a row is added, look whether the app has it already:** My team – Home only (`hh-team`, the gold card with "Open" – his pick "3" of four designs, `hr_shell.dart` `_teamTab`: no counts, nothing asked for it on Home – `myTeam { brief }` is not asked any more); Our team – inside My team
  (`team-parts`: My team | Our team; in the menu only for a person nobody reports to); the site and the modules – Home, under his name (`hh-site`, `hh-mods`, only when there is something to change); New employees – not in the menu where he has
  Smart Onboarding on Home; the leave & attendance rules – the last row of Company policies; his code, designation and photo – Home / My details.
* What's new 80. Tests: `test/hr_menu_test.dart` (+ pictures `s261_*`, tag golden: light, dark, मराठी, हिंदी, 280 wide, a tablet), `my_team_home_test.dart`, `screens_test.dart`. NOT checked on a real phone.

## 3.262.0 – My Work; approve a leave with other days; direct + indirect salary and the assets (28-12-2026, rcl-hr PR #313, #314 / step 45, step 46)
* His words: "my sir requested leave for 11 days. That is not possible. So I should have the right to change the number of days to give the leaves … I should be able to give the leave from 1st till 6th. That option should be available with the
  manager"; "The list of assets and its values should be attached. Also if accommodation is given the rent should also be added … If driver is given then salary of that driver should be added. Direct salary = the one company pays directly into
  accounts. Indirect salary = accommodation + cars + driver + add any of any"; "ho swatachi swatala disu de"; his approved pictures 1 and 2. The server decides and counts everything; an HR server of before says none of it: every page as it was.
* **`lib/screens/leave_give.dart`** (rcl-hr `lib/leavegive.js`): `giveButton` – "Change days & approve", ONLY where the row says `give: true` (`mayGive`): Approvals (`team-give-…`, `wf-give-…`), the history page (`th-give`), Attendance → To approve
  (`tl-give-<id>`; beside a gold Approve it is `quiet` – a gold edge). `LeaveGiveScreen` (`lg-…`): only the weeks he asked days in; the first press = the first day, the second = the last; `leaveGiveTry` counts (reads only); why is needed (he reads it);
  sent as the page's OWN approval with `from`, `to`, `note` – a refusal is shown there and the choice stays; all the days = "go back and press Approve". `GivenCard` / `givenLine`: "Given – 6 of 11 days" (My Requests `myreq-given`, My leave
  `lvd-given`; while a next step waits: "Days changed"). **A NEW list where a leave is decided** adds `giveButton` and sends the days with its own approval.
* **`lib/screens/salary_cost.dart`** (rcl-hr `lib/indirect.js`): `costCard` → `CostScreen` – total cost a month, direct (bank · PF, ESIC, tax), indirect (each with its why), the assets and their value (one-time – never added to the month). My team › a person ›
  Salary (`tvPayOne` `cost`, this month only – only with "Individual Employee Salary"); his own Salary page (`slips-cost`: `myPayLive` `direct` + `myCost`; nothing given to him = no card). Never on the payslip, never kept on the phone. The asset type "Car".
* **MY WORK** (his words: "Build it as a new "My Work" module inside your existing Lion app"; "fixed duties by role … set once, appear every day"; "linked to sign-out … the OUT is still saved"; "ho swatachinswatala … my work all site sathi"; his approved
  pictures 3 and 4; rcl-hr `lib/work.js`, `lib/act_work.js` – the server decides what is asked, in time or late, whom he may see): `lib/core/my_work.dart` (`WorkSend` – one report: each file once, the same number pressed again; `workJpg` – at most 1280 px, about
  150 – 200 KB; `WorkOut`), `lib/screens/my_work.dart` (`mw-…` the day, `wr-…` one report, `ws-…` the score, `wo-…` after the OUT, `hh-work` Home's card), `lib/screens/work_team.dart` (`wt-…` the team, `wp-…` a person, `wg-…` give a task, `wa-…` accept, `wy-…`
  yesterday). HR sets the duties on the WEB (HR → Attendance → My Work); no duty set = no card, no row.
* **IN / OUT NEVER WAITS FOR IT:** `attendance.dart` only adds one to `WorkOut.marked` after HR said the OUT is marked – nothing is awaited there. Home asks `myWork { brief }` by itself 1.5 s AFTER everything of Home is read, only once he is IN (or after 11:00), at
  most once in 5 minutes; the sheet comes when the marking page is closed. **A NEW thing after a punch** goes the same way – never into the punch.
* `wt(en, mr, hi)`: a short sentence whose pattern ("by …") would turn other screens' words gives its Hindi there – never as a pattern in app_hi.json.
* What's new 81. Tests: `test/leave_give_test.dart`, `test/salary_cost_test.dart`, `test/my_work_test.dart` (+ pictures `s262_*`, tag golden). NOT checked on a real phone.

## 3.262.1 – ATTENDANCE HOTFIX: nothing counts a waiting punch out (28-12-2026, with rcl-hr `lib/act_attend.js` of the same day – live first)
* His order "PRIORITY 0 — Attendance Hotfix for 3.262.0": "Remove the five-failure deletion rule. Never delete a pending punch due to temporary server, network, photo or upload errors … Preserve the original punch ID, timestamp,
  location and required photo across app restart … Delete from the queue only after confirmed HR acceptance or a definitive attendance-rule rejection. Persist the rejection reason … Do not change attendance rules or block OUT for My Work."
* `core/attend_send.dart`: a kept punch leaves the phone ONLY when HR's answer carries the punch (`r['punch']`), or a rule of HR said no (`punchRefused`: a 4xx WITH HR's own code – a gateway's 403 / 404 / 413 says nothing; "the photo / the voice
  did not arrive" = sent again). Before (since 3.255.0): five faults of the server removed it. **Never a counter, an age or a number of tries that removes a punch.**
* **The refusal is written first** (`AttendStore.refuse` – `<tag>_refused.json`, sealed, the newest 30), then it leaves; said on the Attendance page and Home for two days, also after the app was closed (`refusedWords`, `readRefused`); told at his press = not said again.
* **His camera switched off** (3.245.0): the photo's address is still asked once – only to know that HR was reached; cut on its way it is kept, and sent later without a photo and without the face check (HR judges it by its own day). HR needs a photo and there is
  none anywhere: a clear no (`nophoto`).
* One that HR cannot take for five tries AND two hours (`setAside`) holds neither his next press nor the ones after it – it stays and is still sent. His day cannot be read (HR's fault, no network – also right after the app was opened): what waits is shown and its next try
  planned all the same (`AttendSync.wait`).
* NOT changed: no answer of HR at all when he pressed = nothing is taken (21-11-2026); one press at a time; every rule of the server; My Work.
* Tests: `test/attend_send_test.dart` (the old "five times" test now asks the opposite: ten faults – it stays), `test/punch_never_lost_test.dart` (the whole app: ten times HTTP 500, the app opened again, camera off + network cut, the answer lost after HR saved it), and
  `test/rig_recovery_test.dart` – this sender against HR's REAL code and database, run by rcl-hr `test/rig/punch_recovery.js`. What's new 82. NOT checked on a real phone.

## 3.263.0 – OUT only so many hours after IN; an emergency leave on its workflow; HR's sealed time of the press (28-12-2026, rcl-hr #322, #323 / step 47)
* His words: "in kel natrt lagech kahi lok out krtat … in kel ki 2 hours nantr out krta yeil tyahe adhi nahi"; "emergecny leave mi apply keli … kona akde pending kay te kahich samjena … yat pn work flow hawa aahe". The server decides; an HR server of before says none of it.
* **OUT too soon** (`myAttend` `out_after`, `out_locked` – rcl-hr `min_shift`, OFF until HR sets it): said on the Attendance page (`att-out-after`); a press asks his day again first (the time may have come) and says it BEFORE a selfie; also when IN was marked on the same page (`_inHere`). The bar is never disabled by it.
* **A punch cut on its way carries HR's sealed time of the press** (`selfieUrl` `now`, `anchor_sig` + the phone's running clock) – the page's older one only when that did not come.
* **Emergency leave / late correction:** `specialCard` – "Waits for …" by name, the step (`sp-waits-<id>`); Approvals: kind `special` in the steps for him, its papers opened in the app (`wf-sp-<id>-<n>` → `spPaper`, only the person of its step).
* **My Team:** `hidden` on an amount = "One person – not shown" (`tvEst(…, hidden:)`). PT / PF / ESIC / TDS working is web only (payroll).
* Test: `test/out_gap_test.dart`. What's new 83. NOT checked on a real phone.

## 3.264.0 – My team for the HR office (28-12-2026, rcl-hr's version of the same day live FIRST)
* His words: "my team madhe HO HR la sagle site, nantr Site HR la site che … agodar je banwale te pn ok aahe". `MyTeamScreen` (hr_me.dart) has a third part, **All sites / My site** (`team-part-office`), only where rcl-hr `tvHome` says `office`; in it every My team question carries `scope: 'office'`
  (`_officeAsk` – one place, so a NEW page of My team has it by itself). NO salary there – the server's rule. Nobody reports to him: that part by itself, no empty "My team". Home's card also for him (`myHr` `team_office`). An HR server of before: as it was.
* What's new 84. Test: `test/team_tv_test.dart` (3.264.0). NOT checked on a real phone.

## 3.265.0 – Home on ONE screen; Change module everywhere; Messages; only blue and gold (28-12-2026, rcl-hr PR #334 / step 50 live first)
* His words: "home screen mala scroll nahi zali paije n ubhi n aadwi konta hi mobile aso foldable asla tri"; "3 line menu … adhi jas hot tasach"; "moduale change … pratek modual madhun"; "working hours, extra hours … purn app madhe nko"; "network ms fkt super admin la 3 line madhe";
  "sagle mesages eka thikani … attchment"; the tab bar – his pick "4"; "Keep all blue and gold only … other colours app madhe nasel"; his approved pictures.
* **HR Home never scrolls** – `lib/ui/one_screen.dart` (`OneScreen`): laid out at the width there is, then drawn a little bigger or smaller so that everything stands between the top and the bar at any size (280 … a tablet, sideways: three columns). **A NEW part of Home** is a line of its own
  there and is measured by `test/home_one_test.dart` at every size – a long list opens a sheet (`hh-for` → `hh-for-list`), never a scroll. The blue card (`hh-id`: photo, name, designation, site, code · department · reporting manager), PUNCH (`ui/punch_dial.dart`), My team | My task, Quick actions, `hh-places`, For you.
* **Change module** (`lib/ui/mod_switch.dart`): modules → sites → that module there. **Every module's bar carries `ModuleButton`** – a NEW module too. No "Change site" row anywhere.
* **The bar** – `lib/ui/hill_bar.dart` (the hill, the gold line; Menu ☰ on the right). The ☰ menu is the one of 3.214.0 again; its **Network** row only for the Super Admin; no ms chip on any page.
* **No duration of work in the app** (working, extra, total hours) – IN / OUT times and "22 min late" stay. My team has no "You" row.
* **Messages** (`lib/screens/messages.dart`; rcl-hr `act_chat.js`): `openChat(…, about:)`; photos and PDFs through `FileHold` / `askAttach` / `ChatFiles` – **a NEW chat box** takes these. An HR server of before: no Messages icon.
* **ONLY BLUE AND GOLD** (`test/blue_gold_test.dart` refuses anything else in a screen); red only for a fault, a delete, absent, an unread count. **Never run a colour tool over numbers that are not colours** (three notification numbers were changed by one and caught by `push_test`). Papers and PDFs keep their print colours.
* **AFTER IN / OUT, BIRTHDAYS, A MESSAGE TO EVERYBODY** (part 2, the same day – his words: "roj eka nahi yenar same"; "santoor sound mast aahe"; "english astil ani app language ji select asel tya pramane"; "bday … ek diwas extra"; rcl-hr PR #335 / step 51): `lib/core/cheer.dart` (`Cheer` – one quiet `cheerHome` after Home, at most once in 20 minutes; the greeting is
  picked on the phone from what it HAS: **a punch never asks or waits for it**, none there = `AttendDone` as before; `LionSound` – `assets/sound`, made by `tool/sound/sl_santoor.py`), `lib/ui/scenes.dart` (every picture is DRAWN: no words in a picture), `lib/screens/cheer_screens.dart` (`GreetPage`, `BdayScreen`, `BdaysScreen`, `WishScreen`, `PostPop`, `PostsScreen`;
  `cheerPops` – over Home only, never beside a punch), `lib/screens/team_insight.dart` (My team → Lion's look; every rule and number is the server's). **A NEW thing that opens by itself** goes into `cheerPops`.
* **MESSAGES ARE SEALED ON THE PHONE** (`lib/core/chat_seal.dart`: X25519 → HKDF → AES-256-GCM, each file its own key; the private key only in the phone's safe, `kept_chat_…`; the optional 6-digit PIN opens the older messages on a new phone). The words of a conversation go ONLY inside `enc` – **a NEW field of a message goes into the sealed box**, never beside it.
  The questions of a request (leave …) are the approval's own and are not sealed. The server knows who, when, how big, words / photo / PDF / voice.
* What's new 85. Tests: `test/home_one_test.dart`, `test/cheer_test.dart`, `test/chat_seal_test.dart`, `test/blue_gold_test.dart` (+ pictures `s265_*`, `s265b_*`, tag golden). NOT checked on a real phone.

## 3.266.0 – the royal look of HR; Vehicle as it was; the reporting manager down the whole chain (29-12-2026, rcl-hr's version of the same day; SQL step 52)
* His words: "royal feel hawa hota golden plus blue cha purn colour redesign"; "attendance page war je date te hotya te green"; "Punch in and out green and red adhi hota tasch thew"; "mechanical adhi jas hot tas hawa aahe"; "my work location tab nko adhi jas hote ek side map ek side location";
  "remove for you section"; "good morning war gele notification bell te war aahe … connected". The MD's: a manager changes the reporting manager of ANY junior under him, also to himself.
* **TWO LOOKS, TWO COLOUR LISTS:** HR and the pages everybody passes (lock, choice of a site / module, notifications) – `lib/ui/blue.dart` (`C`, `kPresent`, `royalBar`, `RoyalPage`) and `lib/ui/royal.dart` (the head's blue, its gold lines and foot): a page of HR says `import '../ui/theme.dart' hide C;
  import '../ui/blue.dart';`. **Vehicle, Store, Purchase, Engineering** – `lib/ui/theme.dart`, `design.dart`, `assets/icons3d` exactly as in 3.264.0: **a redesign of HR never changes them.** `test/blue_gold_test.dart`: HR is blue, gold, red for a fault; GREEN only for attendance (a present day, PUNCH IN).
  This replaces "only blue and gold – the whole app" of 3.265.0. A shared widget takes `Theme.of(context).colorScheme.primary` – never a green or a blue of its own.
* **Home** (`lib/ui/home_head.dart`): the greeting, Messages and the bell ON the blue card, from the phone's clock down; My team | My task gold; "My work locations" the last card – map left, places right (`hh-locs`, `hh-map-open`, `hh-locs-list`); no "For you". Still one screen, no scroll.
* `MyPlacesScreen`: the map on top (`places-map` → the big one). The greetings after IN / OUT: motivation, team building, behaviour (rcl-hr `lib/greet_seed.js`; scenes 'team', 'summit'). `team_boss.dart`: who he reports to now by name, "(you)" first.
* What's new 86. NOT checked on a real phone.

## 3.267.0 – work chat, My tasks, attendance with leave, attachments everywhere, one pair of fonts, standard English (29-12-2026, rcl-hr steps 53 / 53b live first)
* His words: "he chat whats app sarke nasel … kam zal ki prt tya vihaywar charcha nahi"; "pratek thikana hun image camera file galary madhun photo pdf attch krta yawet"; "font sagel ap amdhe ek sarka asawa"; "photo and punch … aahe tas rahude"; his pictures Final_1 – 11. The photo and the PUNCH of Home are NOT changed.
* **Chat** is in the bar beside Menu. Every chat has a subject (leave, attendance, task, document, loan, work) and is closed when that work is over. What waits comes as big cards over Home (`lib/screens/pop_cards.dart` – never during a punch).
* **Attendance** (bar): Calendar | Apply leave. **"My regularization"** (`attend_reqs.dart`): only his own requests. **Decisions are made in Approvals only** – no approve button in My team or in his own lists.
* **`lib/screens/my_tasks.dart`**: given to me / given by me. `MyWorkScreen` and `AcceptTaskScreen` are gone. A photo or PDF is never needed for a task.
* **ONE ATTACHMENT SHEET:** `askAttach` (Camera · Gallery · Files) and `AttachTiles` / `FilesRow` (`lib/screens/messages.dart`) – **a NEW form of HR with a file takes these**, never a sheet or list of its own. A punch from outside: the camera only.
* **Smart Onboarding:** cards – Documents · Work · Salary · Send; the e-mail is optional.
* **Fonts:** headings `royal(size, colour)` (the family "Royal" – Playfair Display), every other word Poppins – the whole app. The colours of Vehicle, Store, Purchase and Engineering are not changed.
* **Words: standard Indian English** – "Regularize attendance", "reporting manager", "work location", "Pending with HR", "Please contact HR". **A NEW text** is a full, simple sentence in that style, with its Marathi (and Hindi) beside it.
* What's new 87. NOT checked on a real phone.

## 3.268.0 – My tasks: task and chat in ONE place; chat as WhatsApp; Personal / Official; the card over every page; the font of before (29-12-2026, rcl-hr step 54 live first)
* His words: "home war my task and tab bar madhe work ase 2 button … 2 ni ekach kam krtata tab bar warun chat remove krun my task amdhe he sagle theu"; "whats app sarke … employee war click kel ki tyach task distil, task war click kel ki tyachi chat"; "screen open full, half nahi"; "koni konala pn task deu shakel"; "new notification nehmi pop up haway"; "regularization madhe type … office sathi gelel … 3 use nahi zal pahije"; his pictures 1 – 14.
* **ONE PLACE:** the bar is Home · Attendance · Menu; Home's "My tasks" card (`hh-work-badge` = new tasks + unread messages) opens `MyTasksScreen`: My tasks · Chat · Assigned · All sites (only who the server says – rcl-hr `workTasks` `may.all`). This replaces "Chat is in the bar" of 3.267.0. **A NEW thing about a task or a message** goes there – never a second button for it.
* **Chat** (`lib/screens/messages.dart`): people → `MateScreen` (one person: Quick chat, Pending, Completed) → the task's own chat, each a FULL page. The search reads every message on the phone (`FoundWords`, rcl-hr `chatAll` – the server cannot read them). Ticks: clock · ✓ sent · ✓✓ delivered · blue read; pressed long – Info with the times. While he types: no microphone, only Send.
  **Quick chat** disappears after 24 hours (1 hour / 24 hours / 7 days – either changes it); a chat about work never.
* **Regularization** (`attend_reqs.dart`): Personal / Official – Official asks where and for what work and is not counted in the month's limit; the numbers and rules are the server's (`reg.types`, `official`, `flow_official`); who decides sees it and may change it (`RegKind`). An HR server of before: no choice, as before.
* **THE POP-UP CARD OVER WHATEVER PAGE HE IS ON** (`note_layer.dart` `_popSoon` → `PopCards.show`) – no more Home alone. It waits while IN / OUT is marked or sent, a photo is taken, a policy accepted or a call is on – **a NEW page over which nothing may open carries `with PopHold`** (`lib/core/pop_hold.dart`) –, while a sheet stands open and while he types. For the first 0.7 s a touch does nothing.
* **His own site** always on Home and on his PDFs (attendance, salary slip: his site and company, never the one that is open); another site opened = one gold line `hh-away`.
* **Fonts:** Montserrat 800 for headings, Rubik for every other word – the whole app, as before 3.267.0 (this replaces Playfair Display / Poppins).
* What's new 88. Tests: `royal_look_test`, `reg_limit_test`, `my_work_test`, `home_one_test`. NOT checked on a real phone.

## 3.269.0 – Home's four cards; Lion · Home · Menu; My attendance in one place; the Lion page; Notifications in three parts (29-12-2026, rcl-hr's and rcl-portal's versions of the same day, the Portal's SQL step 29, live first)
* His words: "home screen war jas my team may task aahe tas ajun 2 astil my approvals my my attendace"; "quick action … nkoo"; "tab bar madhe left la lion ch aicon de … ani menu war click kel ki te close as diste tr te menuch rahude"; "apan sadhya posiionns change keley ui changes logic changes nahi"; his pictures 17, 19 – 23 and the video 24.
* **Home:** My team · My tasks · My approvals (only who may decide – `myQuick`) · My attendance. No Quick actions. "My work locations": the same card, blue with a gold edge. **The bar:** the Lion · Home · Menu – Attendance is not in it. **Menu:** as it was; new only the sign "Smart Onboarding" (`me-onb`).
* **ONE PLACE – My attendance** (`AttendMonthScreen` `part`): Calendar · Leave · Regularize · Salary – the pages as they were, given `tabs`. "My requests" (all of them) is its last row (`att-m-mine`). **A NEW page of a person's own attendance, leave or pay** is a part of it – never a button of Home.
* **THE LION PAGE** (`lib/screens/lion_page.dart`, `openLion`): a fan of pictures round the Lion, a post over the whole screen. Every word, picture, button, day and order is the PORTAL's (console → Advertise; rcl-portal `lib/ads.js` `lionOf`, `pageOf`) – nothing of it is written in the app but the Lion's own post for a day without one. Asked only when the
  Lion is pressed (kept in memory), never with Home or a punch. A place a button may open: `openLion(go:)` in hr_shell.dart AND the Portal's `GO`.
* **Notifications** (`notes_screens.dart`): Your action needed (a request decided on its card – `decideBody` / `stepOf` of pop_cards.dart, the same actions as Approvals) · New, only to read · Already read ("Clear all" = `clearRead`, never the work that waits); `noteKind` – **a NEW kind of notification** gets its word there. History = "Older notifications".
* **My tasks:** how many he gave (rcl-hr `given`) – never a bare "nothing". **My team:** the part Birthdays (every site; `BdaysScreen(lead:)`); a person's details first (`_facts`).
* What's new 89. Tests: `test/lion_page_test.dart` (+ pictures `s269_*`, `LION_PICS=<rcl-portal/public/lion>`). NOT checked on a real phone.

## 3.270.0 – My Tasks by people; one task for several; the Advertise Corner as a gold wall; birthdays by themselves; every word's first letter capital (30-12-2026, rcl-hr step 55, rcl-portal's version of the same day, live first)
* His words: "user war click kel ki tyache task, task war click kel ki tyachi chat"; "latest hamesha war"; "ekach task multiple loka madhe deta yeil … handover"; "emergency leave madhe pn days change"; "2 work ek sath asel tr pratek weli word cha first letter cpitalch"; the Advertise Corner – his pick "6 final"; his pictures 25 – 32.
* **My Tasks** (`my_tasks.dart`): For Me · By Me · All Sites – never a chat tab. `TaskBook` reads the tasks, the chats and the daily work together; a person → `PersonTasksScreen` → a task = its ONE chat (`ChatScreen`, topic 'task': rcl-hr `chatTask` / `chatTaskSend` – sealed for each person apart, shown once). Several people = one line, "1 of 3 done".
  `GiveTaskScreen(edit:)`, `PickPeopleScreen`, `HandOverScreen` (the older messages are sealed again on THIS phone – the server cannot read them). `DailyWorkScreen` – his duties. All Sites never shows a chat.
* **My Attendance** has five parts – Requests beside Salary (`MyRequestsScreen(tabs:)`). A button that saves a file has the DOWNLOAD sign.
* **Emergency leave with other days:** `LeaveGiveScreen(special: true)` (rcl-hr `spGiveTry`); the look of it is picture 29, for an ordinary leave too.
* **My Team › a manager** (`_BossHead`): he himself on top, his team below.
* **THE ADVERTISE CORNER** (`lion_page.dart`, near-black and gold – this replaces the fan of 3.269.0): pinned posts across the page (`lion.pin`, the Portal's), the others in columns that end on one line, or as a list; All · Photos · Videos; a post pressed grows from its place. The title is the Portal's.
* **Birthdays** (`lion_bday.dart`, rcl-hr `cheerBdays`): open by themselves once a day when the Lion is pressed, then stand as a tile; the switch is the Portal's (`page.bday`). His own birthday: `BdayScreen`.
* **EVERY WORD'S FIRST LETTER CAPITAL** (`core/caps.dart`): done in ONE place for `_t`, `w3`, `wt`, `tv`, `Text(mr:)` – 2 to 5 words, never a sentence, never what a person typed. **A NEW label** is written as always and goes through these – never `m.Text('two words')` by itself. The tests run with it off; `CAPS=1` runs them with it on (to look for words that no longer fit).
* What's new 90. Tests: `my_tasks_test`, `lion_page_test`, `caps_test`, `leave_give_test`. NOT checked on a real phone.

## 3.271.0 – the location by the phone's OWN service, IN → OUT; Mechanical's work of 31-12-2026 in the app (rcl-hr `api/track.js`, live first)
* His words: "app chalu aso ki band aso, background madhe aso ki lock aso ki kahi pn aso location alich pahije". Measured: a fifth of the places came – the app's page collected them.
* **`android/…/TrackKit.kt`** (channel "sl/track", `lib/core/track_kit.dart`; started / stopped by `hr_track.dart`): a foreground service of type location takes a place every 5 minutes AND sends it itself with the KEY HR gives for this duty (`myTrack` `key` – it can only add
  places of this duty; no sign-in is kept there). No network: kept sealed, sent later under its own duty's key. A watchdog (Android's alarm) asks when none came. It ends by itself: HR's end, OUT (`on: false`), 403. No key / not started / an iPhone: the way of before.
* **Android's own limits – say them honestly:** started only while the app is open (from Android 14 never without it: `TrackReceiver` shows "tap once" instead – trying would crash the app); "Force stop" and some makers' battery savers end it; no `ACCESS_BACKGROUND_LOCATION` (it needs Google's
  declaration – his word first). `stopService` only for a service that stands. Nothing of it is on the way of IN / OUT. Its notice says plainly that the location is on.
* **Mechanical update-380 … 395:** First Hour for each Log Book entry (`fhStarts`, from 01-09-2026 – a bill's own `fhr`), the contractor's invoice (`xd.dX` …), **Fuel Debit Check** (`core/fuel_debit.dart`, `screens/fuel_debit.dart`, page `fdc`), the earlier diesel of a bill (`O`, `odl`), Bill Summary → Report 3 "Machinery wise"
  (`mpyDoc`). **The app, the web and the server count the same** – fixtures `web_xd.json`, `web_mfh.json`, `web_fdc.json` are the web's / server's own answers.
* What's new 91. Tests: `test/hr_track_test.dart`, `test/fuel_debit_test.dart`; the phone's side: Robolectric on Android 8, 13, 15 (not in this repository). NOT checked on a real phone.

## 3.272.0 – the Lion's page as slides; birthday cards; his own birthday; a director's wish in its own look (31-12-2026, rcl-hr's and rcl-portal's versions of the same day)
* His words: "advertise corner as kahi mention nko", "spinner nko aahe", "mala first add konachi second konachi as tharwata yaw", "slide auto pn astil ek ek krta pn yeil"; "bday wish card style … ballons, crackers futel, ek ek card slide krun"; "app open kel kel screen war mast wish … english madhe"; "md sir ne jr wish kel … ek wegle style madhe".
* **`lion_page.dart`** – the posts themselves over the whole screen (a PageView): the Portal's order (console → Advertise, the arrows), by themselves after their seconds (`page.turn`, ON by itself) or with a finger. This replaces the fan (3.269.0) and the wall (3.270.0). No name of the page anywhere. Today's birthdays = the second slide by itself.
* **`lion_bday.dart`** – `BdayCards` (a card a person, his own site first), `BdayPeople` (every name), `Party` (balloons, crackers, papers – drawn; still with "Remove animations"). A NEW birthday page takes `Party`. Every birthday page and wish is in ENGLISH, whatever the app's language ("all wish english asu det").
* **`cheer_screens.dart`** – his own birthday in ENGLISH, whatever the app's language; `VipWishScreen` / `VipCard`: a wish with `vip` (whose it is: HR → Greetings, never a name here) opens once over Home (`cheerPops`).
* What's new 92. Tests: `test/lion_page_test.dart`, `test/cheer_test.dart`. NOT checked on a real phone.

## 3.273.0 – UI V3: one look for the whole app (01-01-2027; his word: "jo new ui banwala aahe tyala pn beta war de")
* LOOK ONLY – every key, action, access check, route and word of before stays. It replaces the looks of before (3.266.0's two colour lists, the fonts of 3.268.0, the graphite dark of 3.214.0).
* **`lib/ui/tokens.dart`** is the ONE place of colours (`Tok` – light and dark together): text and ground colours; `fillOf(c)` for a ground under white letters; `markOf(c)` / `C.mark…` for dots, legends and the parts of a chart; `C.brand` the fixed navy. **A NEW screen** writes no colour of its own.
  A solid button's letters are the scheme's `onPrimary`, never `Colors.white` – in the dark the button is light.
* **`lib/ui/type.dart`** – Inter 400 / 500 / 600 for every word, Cormorant Garamond for the brand name only, Noto Sans Devanagari for मराठी / हिंदी. Rubik and Montserrat are gone.
* **`lib/ui/float_bar.dart`** – one floating bar; a page with a button or a last row over it takes `FloatBar.over(context)`.
* Gold is a thin accent. Papers, prints and PDFs keep their own look; FALCON keeps its own.
* Tests: `test/ui_v3_test.dart` (320 – 430 wide, letters 100 – 200 %); `SHOT_DIR`, `SHOT_DARK=1`, `SHOT_CONTRAST=1` (flutter_test_config.dart) draw the pictures in one mode and name letters that are hard to read.
* What's new 93. NOT checked on a real phone; the iPhone app was not built.

## 3.274.0 – Ask on every request; photos with a Fuel Transfer; "Meter changed" in Edit Log Book (01-01-2027, rcl-hr step 56, Mechanical update-396 – live first)
* His words: "Can't see the message and ask question back to the person"; "Diesel transfer la pn photo grafs jas issue and inward aahet"; "Edit log book madhe pn meter change option de".
* **Ask** – wherever the server says `back: true`: also an emergency leave / late correction, a bank change, a new employee (`ApprovalOpenScreen`, a Smart Onboarding – `so-ask`, `so-talk`). A new employee's question goes to who started it or checked it before (`askSendBack(colleagues: true)`).
  **`AsksForMe`** (`req_talk.dart`; rcl-hr `myAsks`): what is asked of me and has no card of its own – on top of My Requests (emergency, bank) and of Approvals (new employee). An HR server of before: nothing of it. A bank change whose IFSC is another bank's: `wf-ifsc-…` in red (`bank_right`).
* **Fuel Transfer** (`forms.dart` – the Photos part of Inward / Issue; `openTransferPhotos` in diesel_photos.dart; the photos need the network – an entry kept offline says they are not with it). **Edit Log Book** (`log_edit.dart` `LxRow.nm`, keys `lxnm-<i>`): the next Start does not follow this Close.
* What's new 94. Tests: `test/ask_everywhere_test.dart`, `test/log_edit_test.dart`, `screens_test.dart` (3.274.0). NOT checked on a real phone.

## 3.275.0 – Salary changes: what HR entered for his salary, his own yes with an OTP (01-01-2027, rcl-hr step 57 – live first)
* His brief "Complete Salary Adjustment, Arrears, Loan & Advance Management System". Entering, approving rules and payroll are the web's; the app has the EMPLOYEE's side and the approver's look.
* **`lib/screens/my_money.dart`**: Salary → **Salary changes** (`MoneyEntry`, only where rcl-hr `myMoney` says `ready`) – what waits for HIS yes first (a loan / advance HR entered, a change that cuts more a month: `moneyOtp` → `moneySign`, the SMS read by `SmsCode`; or "I do not agree"), every adjustment with "I have seen it" / "This is not right" and HR's answer, all entries. **His yes is never given
  for him** – only the OTP he types. `MoneyOneScreen` (Approvals, kinds `pay_adjust`, `recovery`): before → after, the papers; decided on the card. My salary, the slip and its PDF show the adjustments (`adjs`, `less`). Notification route `money`.
* What's new 95. Test: `test/my_money_test.dart` (+ pictures `s275_*`). NOT checked on a real phone, nor a real SMS.

## 3.276.0 – the diesel average on the diesel USED (01-01-2027, Mechanical update-397 – live first)
* His approved brief: opening + issued − closing, both found at the tank checks; not known = "Estimated – Actual Tank Check Not Available", never 0. `lb_print.dart` `tankUse` / `tankUseCalc` = the web's and the server's (`web_avg.json`, `web_avg_sheets.json` – made by the web); the reports show the server's `avgNote` (`avgNoteOf` in rdoc.dart).
  **A NEW place that shows an average** shows its note too. A saved bill without `avgTank` prints its average of before. No money reads it.
* Status (the server's `statusCode`): `est` "Estimated – Unverified" has its own card, part and tone (report_defs.dart) – never Good / Very good without both tank checks; diesel used of 0 or less = "Check reading – Invalid data"; an estimated alert says "(estimated)".
* **Salary: last month | this month** (his words: "user la last and curent month ch pn disayla haw"): `hr_me.dart` `_months` (`slips-months`) – the same card and My salary for the month before (`myPayLive` with its month; no server change), asked only when pressed, memory only; none / a fault is said, never this month's amount under it.
* What's new 96. Tests: `test/actual_average_test.dart`, `test/avg_share_test.dart`, `test/team_pay_test.dart` (3.276.0). NOT checked on a real phone.

## 3.277.0 – each module shows only its own notifications (02-01-2027, rcl-portal's version of the same day live first)
* His words: "approvals messges ani baki gkati hr che mechanical madhe disatat … ek modual madhle gkati dusre modual madhe nko". `lib/core/module_here.dart` says which module is open; `Notes` (`shown`, `unread`, `pending`, `list`, `waiting`, `act`) goes by it: the pop-up cards, the list, every count, "Waiting for you", Mark all read and Clear are only
  the open module's. What belongs to no module (`app`, `portal`) in every one; on the site home (no module chosen) every module's. Another module's notification still comes in the phone's own bar and opens its page; it waits in its own module's list.
* **A NEW module's first page** carries `with InModule` (its key). **A NEW place that shows a count or a notification** takes it from `Notes.i` – never `counts` by itself. The Portal: `by: 1`, `skip` (a Portal of before: one count, the list still sorted here).
* **Overtime for every way of working** (Mechanical update-398): ticked in Asset Master – "+ Overtime" on an entry by Hrs, KM + Hrs, Time, Trip or Day too (`Machine.otApartOn`, `kOtApart`); kept APART (`_otx`, `otApart(r)`) – the entry's hours, diesel and average never read it; the bill pays it
  (`mbMachine`); not where the BOQ of that date pays per hour (`boqHr`). An app of before shows such an entry's overtime as an error in Edit Log Book – change it there on the web.
* What's new 97. Test: `test/module_notes_test.dart`, `test/overtime_time_test.dart`. NOT checked on a real phone.

## 3.278.0 – Edit beside Delete on his emergency leave (02-01-2027, rcl-hr step 58's version live first)
* His words: "ethe delete edit cha option de, edit and delete krta yeil". `leave.dart` `_editSpecial` (`lvd-edit`) – only where rcl-hr `myLeave` gives the row `edit` { cause, reason } (it waits, it is his): `SpecialAskScreen(edit:)`, the form it was asked with; saved by `leaveChange { edit: true }`; its approval starts again from the first step (the server's). Another leave: "Change days" as before. A server of before: as before. What's new 98.
  Test: `test/leave_flow_test.dart` (3.278.0). NOT checked on a real phone.
