# RCL ERP – mobile app

Android and iPhone app for the people at the sites. (The Windows computer app of 3.19.0 is no longer built – since 3.37.0,
asked 25-10-2026; computers use the web ERP.)

**Version 3 (14-10-2026: "mobile UI purn wegla hawa … fkt app che all logics functions mobile madhe … premium"):** the app
has its **own phone screens** (the desktop web stays as it is), on the same servers and with the same access:
* **Sign-in** (animated, the Rachana logo) – the Portal's email and password; his sites; Mechanical opened with a ticket.
* **Home** – the site's picture, the site (change it), the diesel stock (total and each place), machinery working today and
  today's Log Book entries, the modules he may open, today's diesel work.
* **Entries** – Diesel Issue / Diesel Inward / Transfer of a day (only those he may see): a strip of days, search, a filter by
  place, a card per entry (its details on a tap), **New Entry** for those with Edit.
* **New Diesel Issue** – machinery, its way (KM / Hrs …, picked by itself when there is one), readings, litres with the stock
  after it, driver, remark and the **4 photos** (camera now, the place printed on each, sent at once – as on the web);
  Inward and Transfer as on the web. The server decides everything; its warnings come back as "Save anyway?".
* **Reports**, **Me** (role, site, version / update, My settings, the full web ERP, sign out).

**3.171.0 patch 4 – SNI, the network as measured (25-11-2026 – the SNI audit and its five pictures; his approval: "he sagle tu dilel
screen pn ok aahet asch banaw he kam chalu kr"; his answers: offline only Diesel Issue / Transfer / Inward and the Log Book as before –
"baki kahich offline nakoy"; "wifi ki mobile data as nko olkhayla"; "user la app updet as nahi disle pahije"; with the app closed: the
15-minute patch way):** ONE monitor for the app (`core/net.dart`), fed only by the app's own requests – Api's client measures every request
of our servers (the Portal, Mechanical, HR, Store, Engineering, Purchase – `Api.serverOf`): its time and how it ended. The rules: the last
10 answers of the last 2 minutes – middle time under 800 ms GOOD, 800 ms or more (or one over 5 s) WEAK, 2 failures UNSTABLE; no answer →
RECONNECTING while Android's own check (connectivitycheck.gstatic.com/generate_204, once in 10 s at most) is asked: it answers → SERVER
DOWN, it fails too → OFFLINE; a better state shows after it held 3 s. Idle in front for 30 s: one small request to the Portal
(`/api/jwks`); in the background nothing. What he sees (`ui/net_chip.dart`): the chip on every page – in the header's row where there is room (Home's
greeting line, HR Home), on the site's line (Entries, Reports), under his name (Me), and where a header has no room (`withAsk`, `hrHead`,
My attendance) hanging on its lower edge at the right (`NetPin` – drawn by `NetHost` only while that page is in front) – "240 ms", "Weak · 1.8 s", "Reconnecting", "Server down", "Offline",
"Checking" before the first answer; a tap: each server measured apart, Android's check, the last change, "Check now"; one line under the
header (the app's message bar) for slow (a request waiting over 5 s), reconnecting, server down, no internet – × hides it until the state
changes. HR pages shown from their saved copy (Home, Attendance month, Leave, My documents – `HrCache.savedAt`) say "Saved 10:12 AM ·
refreshing…", then "Live · just now"; the server not answering: "Saved 10:12 AM · not live"; Leave's Apply waits for the live answer. **With
the app closed**, the entries kept on the phone with no network go out with the existing Android alarm (about every 15 minutes –
`sendKeptInBackground`, the same sender as with the app open: `Session.sendOneKept`, the same number, saved once); not while the app is
open (it sends them at once itself). No Wi-Fi / mobile reading, no new plugin, no asset: Dart only – a Shorebird patch of 3.171.0 (251).
Not verified: a real phone (the times, the alarm sending with the app closed – Shorebird's patch in the alarm's own engine is to be seen on
a phone), FALCON (its own app, next).

**ELEPHANT – HR's own app, from the same code (27-11-2026, his words: "ata he prtek app vegli karaychi aahe jas apan falcon keli ani
lion madhe connect keli … pratek app ata wegli asel bundel asel tr lion madhe connect asel"; his answers: each module its own app like
FALCON, its own Play Store page and inside LION too; HR first; its name ELEPHANT):** `lib/core/app_kind.dart` – `APP=lion` (the
bundle, as before) or `APP=elephant`. ELEPHANT: only the sites where he has HR (`hr` / `hrme`), always the attendance app's pages
(Home, Attendance, Leave, papers, Me …) – Mechanical is never opened, not even where he has it (that is LION's); no HR anywhere: "This
app is for HR … your other work is in Sketchline Lion". Android: `RCL_STORE=elephant` → `si.sketchline.elephant`, "Sketchline Elephant"
(`android/app/src/elephant/AndroidManifest.xml` – the name his to change), no "install a file" permission; its Play Store page in Share
and Google Play's update. `.github/workflows/elephant.yml` (Actions → elephant): the .aab released by Shorebird as
`<version>+<200000 + run>`, signed with the Sketchline Play upload key. **His steps before the first run:** Firebase → add the Android
app `si.sketchline.elephant` → the new google-services.json into the secret `GOOGLE_SERVICES_JSON`; the Google Maps key → add the
package; Play Console → Create app. **Next:** its logo (pictures first – the lion is shown until then), its patches in `patch.yml`.
LION is not changed.

**3.189.0 – a site's short name, not its code (04-12-2026 – his words: "application madhe s1 as dakhwat aahe fix kr tith vtr disu
de"; the Portal's step 19 of 01-12-2026, his pick "a"):** the Portal's `siteShort` (Sites → Short name – S1 → "VTR") is kept with each
site (`SiteChoice.short`, also on the phone for opening with no network) and SHOWN wherever the app showed the code: the site screen,
Home's one-site line, the server's name in the network chip, HR (people, punches from outside, transfers), Purchase, the Store's PO
lines, the Super Admin's console (`core/site_show.dart` – `siteShow(code)`). The code itself never changes: every call, key and kept
list uses it. A site that is not the person's own, or has no short name: its code, as before. Words written by a server (a toast of
Mechanical, the Store or Purchase) come as the server writes them.

**3.188.0 – the client's logo; narrow and wide screens; what came since 3.187.0 (04-12-2026 – his words: "durust kr app release kr
logo fix and other changes all app release kahi pending nko theu"):** the client's FULL logo (`ui/brand.dart` `ClientLogo` – every
size in one place) on Home, Home's scrolled bar and the site screen, sized by the width (280 → a computer); `assets/brand/rachana_logo.png`
is his artwork (1200 × 307). Home's module tiles: as tall as their width asks, never under 76 (a folded phone's cover overflowed) and
never over 112 (a computer); the tab bar a little closer under 320. Also in this release (merged earlier, "no release"): the ERP Design
System's tokens (`core/ds.dart`), the Monthly Diesel & Average report's reading check (Mechanical update-313 / 314) and the Log Book's
reading rule (Mechanical update-315 – 318: the reason for a Start that is not the Close before it). **The reading rule asks nothing until
Mechanical's `START_REASON` is set to on** – that is his separate word (the coordinated rollout); until then the Log Book is as before.

**3.187.0 – security hardening (04-12-2026, the audit `architecture/RCL_Mobile_Security_Audit_2026-12-04.md` of the Project – his
approval of the same day):** **App lock** (`core/applock.dart`): not readable = CLOSED with "Sign in again" (never the open app; read
again in the background), the wrong tries kept on the phone per person, the PIN / password as Argon2id (OWASP: 19 MiB, 2 passes) –
one kept the old way opens the app once and is kept the new way. **HR's files on the phone** (`core/hr_vault.dart` – AES-256-GCM by
`package:cryptography`, the key in the phone's safe, each file sealed with its name): the HR cache (`hr_cache.dart` – the person,
company and site inside; 30 days; removed at sign-out), the last attendance answer and the punches not sent yet with their photo
(`attend.dart` – a punch is never removed but after the server has it), the places not sent yet (`hr_track.dart` – another person's
are put aside under his name). A plain file of the app of before is read and sealed – nothing is lost. **Android backup and
phone-to-phone copy off** (`AndroidManifest.xml`, `res/xml/data_extraction_rules.xml`). **Workflows:** `docs/SECURITY_GITHUB.md`.
Not changed (checked – not a weakness): an update without a fingerprint is never offered (`parseRelease`).

**3.186.0 – HR's Approval Workflow in the app (04-12-2026, HR's steps 28 / 29 – his words: "user la disayla hav konakade pending
aahe with name app madhech"; "app madhun approval krta yaw"):** a leave and a day to set right that are on an Approval Workflow show
EVERY step with its person's name – done, the one it waits at, the ones to come – and "Step 2 of 4 · with (name)"
(`screens/leave.dart` `flowRoad`, used by `leaveRoad` and `regRoad`; the request's `flow` from the server – none = the road of
before). HR → **Approvals** (the "Waiting" part) also lists the requests whose STEP waits for him – every kind (`wfMine`): Approve /
Refuse with the reason there (`wfDecide`); a punch from outside and a new employee stay the cards of before. No server of its own;
a server of before answers nothing for `wfMine` and the screen is as it was.

**3.185.0 – a day absent by order of the management (02-12-2026, HR's step 23 – his words: "forcely absent lagli tr tya day ch tyala n
salary milel n tya same day sathi leave pn use krta yenar nahi"; "employee la reason pn disaw"):** HR → Attendance → a day the HO HR marked
absent by order shows who ordered it and why, that it is not paid and that leave cannot be used for it; "Regularize" is not offered for
that day (the server refuses it anyway). Nothing else changed. Not run here (no Flutter on this computer) – the build checks it.
Also in 3.185.0 (03-12-2026, his words: "regularization cha time format change kr – pratek weli tya watch war click krayla lagte";
then "timing che ek slide de – AM PM select krta yaw, time hrs and minute wale" – the picture approved): "Regularize a day" – a tap on
IN / OUT opens a sheet from below with three wheels (hour 01–12, every minute, AM / PM), the chosen time above, Clear and Done
(`pickHm`, `hm12`, `lib/screens/attend_reqs.dart`). The form sends HH:MM of 24 hours as always. The same on the web. Dart only –
it can go to the phones as a patch.
Also in 3.185.0 (03-12-2026, his words: "patch madhun jri update ale tri user la ek pop up yeude ki ha ha update ala aahe … fkt
information sathi … app madhech 'last update' as ek section … tyach khali sagli list"): **what is new** (`lib/core/whats_new.dart`) –
the list is CODE (`kNews`, the newest first), so a patch brings its own lines; at an opening the newest entry this phone has not shown
comes once as a pop-up (OK closes it – information only, the update already happened by itself); My profile → **"Last update"** (ERP
and HR): the newest on top, every earlier one below. **Every release / patch that changes what a person sees adds an entry to `kNews`.**

**3.184.0 – no total hours; a long message readable (02-12-2026 – his words with two pictures: "app madhe total hours remove kr, total
hours kuth nko dakhau"; "smart log book mic madhe voice bolun submit kel ki te hot nahi fix kr"):** HR shows no hours worked anywhere –
Home's card is Check in · Check out; Attendance: a day's box, the day list's line and the month's tile "Worked" are without it; the
attendance PDF has no column "Total Hrs" (`pdfHours` is gone). The message at the top (`ui/goo_toast.dart`) has a Material of its own
(a long one was drawn in a typewriter face with yellow lines), six lines at most, and the hanging "Server" chip steps aside while it
shows (`gooOn`). The mic's refusal itself is a setting of Google Cloud – Mechanical update-308 makes the message say which one.

**3.183.0 – Average Control in three views (01-12-2026 – Mechanical update-306; his brief: "3 different views … Fill-to-Fill: actual measured
… Period-wise: … clearly explain how consumption/average is calculated … Daily: … without falsely claiming exact tank consumption"; "kiti
wela yana reminder kel … deliver ala ki nahi … average bad ka aahe"):** the list has Fill to Fill · Period · Daily with the same days
(7 / 15 / 30 days, Yesterday, two dates); each view says what its figure is (`AvgHowLine`). Period: `AvgPeriodCard` (how it was
calculated, measured / estimate); Daily: `AvgDailyCard` (a strip of days – work, fuel, alert; no average). One machinery: `AvgOnePanel`
– why, its parts, the mails and their delivery (`avgOne`). Every calculation is the server's; a site on fuel cards keeps the list of
3.182.0 (the server sends no `views`).

**3.182.0 – Average Control: every machinery with its status (01-12-2026 – Mechanical update-305; his words: "sagle machine dakhwayla
hawet pratekacha status disawa … extra zal ki normal aahe ki kami zal … colour code"):** the list is every machinery of the report – All ·
Bad · More diesel · Normal · Less (· No status); each card: Standard · Actual, fuel as per standard · issued, ONE coloured word Extra /
Normal / Less with the litres (`avgStatus`); "Send the mail now" / "Stop the mail" only for a machinery over its standard (`avgOver`).

**3.181.0 – Average Control (01-12-2026 – Mechanical update-304; his words: "mala ha report wegli kadhe karuya … fuel average he name nko
… pratek machinery la send now … email madhe custom remark … jyana mi access deil tyana … diesel kiti ghetley period kay aahe opening
reading … gadich day wise … standard pn dakhaw an actual pn").** What was "Fuel average – action" is **Average Control**:
* its own entry in Reports (and the search), for a person who has the page **Average Control** (given in the Portal; Edit = everything);
* the list: the days it is of, Bad / More diesel / All, each machinery with actual and standard average, run, fuel and fills, opening →
  closing reading with their dates;
* one machinery: the same figures and the last fill, whom the mail goes to (Change / Fill – `avgOwnerMail`), **Day by day** (`avgDays`:
  the days, the fuel entries, the Log Book entries), **Send now** with his own remark; **Send all now** with a remark;
* Mail settings: an employee picked into the addresses, his own words for every daily mail.
* Checked here: analyze on the changed files (no error, no warning), `test/avg_actions_test.dart`, the whole test run. **Not checked:**
  a real phone, iPhone, the live server (it needs Mechanical's update-304 and its step 1zr).

**3.180.0 – Fuel average: "Send all now" (01-12-2026 – Mechanical update-303; his words: "mala ek option de send now email cha jene krun
timing base ani ata send kra mhanle tri jayla hawa pratek machinery sathi").** On "Fuel average – action" the Head Office has **Send all now**:
asked first, then the day's mail at once for every machinery it is for (`avgMailNow`); the timed mail stays. Checked: analyze,
`test/avg_actions_test.dart`. Not checked: a real phone, the live server.

**3.179.0 – Fuel average: action on a Bad machinery, the daily mail's settings, the owners without an e-mail (01-12-2026 – Mechanical
update-302; his words: "jya machine ch bad ahe … tyache owner la system auto mail send krel daily … vendor master madhe email compulsory
lagtil … app web swata pratek login la pop up deil ki email ya lokanche update kra ani te close pn krta yeil … ya war remark pn deta yawet
head office or jyana assign asel tyana"; "ho sagle ekdach ghe").** The app's own screens of what the web has in its Monthly Fuel & Average
report (`lib/screens/avg_actions.dart`):
* Reports → Monthly Diesel & Average → **"Fuel average – action"**: every machinery over its standard in the last 30 days up to yesterday
  (Bad first) with what is being done; one machinery – its figures, the actions (a remark, checked – what was found, the standard is
  wrong; the Head Office also: give to a person, stop the mail for some days / start it again, send the mail now, close, open again) and
  the history; the Head Office's **Mail settings** (one time, Bad / Bad and More diesel, the addresses for our own machinery, a copy,
  trial). Server: `avgBoard`, `avgAct`, `avgMailSet` – it decides who may do what.
* **The owners without an e-mail**: once at a sign-in, for a person who may change Vendor Master – "Fill now" (the e-mails written
  there: `vendorEmailsSave`) or "Later". A **new vendor needs its e-mail** (the form says so; the server refuses it too).
* Checked here: `flutter analyze` (no error, no warning in the changed files), `test/avg_actions_test.dart` (5 tests, with pictures of
  the five screens) and the whole test run. **Not checked:** a real phone; the live server (it needs Mechanical's update-302 first – until
  then the button says the action is not known and the sign-in asks nothing); iPhone.

**3.178.0 – The mic records: one bar (✕ · waves · ✓), no beep, a pause ends nothing (30-11-2026 – his words with two pictures of the
closing and one of the mic he wants: "2 mick disatat ek pn proper work krt nahi first ek bip hot bolat astana auto prt bip aawaj krte
band hote time khup ghete he as nkoy perfect"; his answer "1" – the recording written by a speech service).** Why it was so: the mic
used the phone's own listening (speech_to_text), which beeps at its start, ends at a pause and beeps again – 3.177.0 started it again
after each pause. Now, where Mechanical's speech service is switched on (update-296: `speechText`, `SPEECH_TEXT=on` in Vercel –
Google Cloud Speech-to-Text), the mic only RECORDS (`lib/core/dictate.dart`: .m4a, pieces of under a minute, at most 5 minutes) and
shows the bar of his picture (`lib/ui/dictate_bar.dart`); at ✓ the words come back and go into the box as if typed (a number box the
number, a one-line box without the full stop). The same bar for the 🎙 above the keyboard of every box (`lib/ui/voice_box.dart`) and
for the closing of the Smart Log Book (there Lion then writes it, and the recording is the closing's voice). The closing's description
has ONE mic (`NoVoiceMic`). The yellow lines under the words of the 🎙's dark note are gone (it had no Material above it). Not switched
on, or a sign-in without Mechanical: the phone listens as before. **Not changed:** the talk with the assistant, and the reason of a
punch from outside (HR) – they still use the phone's listening. **Not verified:** a real phone, Google's real service.

**3.177.0 – Head Office's Log Book in two steps; the mic listens until ✓; "Lion" for "AI" everywhere in the app (30-11-2026 – his
words: "head office chya jya vehicles aahet tyana from to chainage as kahi naste … fkt 2 step astil opening reading cha photo nantr
gadi in running nantr closing and handover … closing time la description … mic … edit krta yeil but te compulsory nahi"; "chainage te
fkt HO sathi kadhaych baki site la hat nko laus old log book madhe pn from to kadhun tak fkt ho sathi"; "user boltana thambla nantr
bolayla lagla tri te nit asel … bolne zal ki tick dabayla lagel … pause zala mhanun auto text feed hoil te nkoy"; "ai word purn erp
madhun kadhun lion haway app and web madhe sudha"; the three pictures; "beta nahi he pn main war yeil"):**
* **A site of cars (Head Office, `cardSite`)** – `screens/smart_logbook.dart` `CloseShiftScreen`: the closing is the meter's photo and
  ONE optional field "Description" with the mic; Work, Trips, Chainage from / to are not shown (and nothing of them is taken from what
  Lion writes). `screens/logbook.dart` `LogForm`: no Chainage From / To. Every other site: both exactly as before.
* **The mic of the closing listens until ✓** (every site): the phone's listening ends at a pause – it is started again and the words go
  on; nothing goes into the form before **✓ Done** (then Lion writes it – `vlAiText`, as before); **✕ Cancel** lets it go; at most 5
  minutes. The voice is recorded with it as before. No server action is new: Lion (Claude) reads words, not sound – the phone listens.
* **"AI" is not shown** – "Lion": every text of the app (11 screens), its Marathi / Hindi tables (`assets/i18n/app_*.json`), the help
  and the words taken from the web (`assets/help/web_help.json`, `assets/i18n/web_*.json` – with the web's newer words of update-284 on).
* Tests: the closing's mic (shown, nothing written before ✓, written after). Not verified: a real phone (the listening started again
  after a pause; some phones may beep at each start), Head Office's closing in a test of its own, the live server.

**3.176.0 (beta) – one scan in the Smart Log Book; a car's history as the web (30-11-2026 – his words with the screenshots: "Scan qr
ani photo number plate he 2ni ektr ghe driver jo dakhwel te tyat hoil … pick form the list he same motha banaw … old log book entry te
khali nko deus … vehicle war click kel ki tyach zalel maintenance fuel he sagle nit disat nahi web warti apan kal parwa te proper kel
aahe same app madhe banaw"; the five pictures: "ok aahe he banwayla ghe vehicle image ata jashi diste te disaw ani entry sobat je photo
yetat te pn disawet"):**
* **Smart Log Book – taking a vehicle** (`screens/smart_logbook.dart`): ONE button "Scan the vehicle" (`slb-scan`) – the camera reads a
  QR by itself as before; its button "No QR? Number plate" (`screens/label_scan.dart`, `QrScanScreen(plate: true)`) takes the plate's
  photo and the number is read on the phone as before. "Pick it from the list" is a button as big. The line "Old Log Book entry" is not
  there (Logbook → Log Book). Home's "My vehicle" card: Scan the vehicle · From the list.
* **A car's Fuel · Log Book · Maintenance** (`screens/car_detail.dart` `CarHistory`) as the web's car panel (Mechanical update-283): ALL
  its entries (`getCarDetail`, `all: true`), the newest first under each month's heading with its total – the two newest months open;
  Show: All · This month · Last month · This year · Dates…; one switch Day | Month on the three; a fill with its time, who entered it
  and its photos, as before; Edit / Delete on a fill, a Log Book day and a bill – only with Edit access to that page, by that page's own
  form and delete (the row read as its list reads it). The car's photo and the Overview are as they were.
* No server action is new or changed. Tests: `test/screens_test.dart` (the car of HO; the Smart Log Book's buttons).
  Not verified: a real phone (the camera, the plate read), the live server, Edit / Delete pressed against it.

**3.175.0 (beta) – Vehicle's Home in three: Fuel · Logbook · Maintenance (29-11-2026 – his pictures and words: "here it should give 3
options 1. Fuel 2. Logbook 3. Maintenance … fuel madhe gelo aat fuel disel logbook madhe fkt log book maintenance madhe maintenance";
"pratekach swatacha ek dashboard asel nantr je kam aahet te sagle"; the four pictures for VTR: "ok he kam banwayla ghe"):**
* **Vehicle opens on three options** (`screens/home.dart` `_bottom3`, `_Opt3`) – each with one line of today. Inside one of them
  (`_top3`): its name with Back, **its own dashboard**, then **every page of its work** – nothing of the other two:
  * **Fuel** – the stock card (HO: the cards' balances) and today's Inward · Issue · Transfer; Fuel Issue / Inward / Transfer, Fuel Cards
    (HO), Tank Check, the reports; today's fuel entries.
  * **Logbook** – "My vehicle", Running · Entries today · Pending; Log Book, Smart Log Book, Vehicle Allocation, Driver Master, Live
    Tracking, Vehicle Booking, Tanker Trips; HO: My Fleet.
  * **Maintenance** – In breakdown · Bills and amount of this month · Alerts (read when it is opened: `getBreakdowns`, `getMaint`);
    Maintenance, Breakdown, Vehicle Compliance, Vehicle Expenses.
* Each page by ITS OWN access, as before (`_works`); an option with no page of his is not shown. A person with pages in only ONE of the
  three (a driver with his Log Book, a diesel clerk) keeps his Home as it was.
* Back – the phone's, the arrow, **Home** in the bar – leads to the three options (`homeBack`); the **+** inside one of them offers only
  that work's entries, one entry alone opens at once (`vehicleSection`, `screens/shell.dart`).
* Machinery, Billing, Reports and Administration stay in ≡ (the Modules grid and "Today's work" are not on this Home; what waits is in
  the bell). No server action is new or changed; the web is not changed.
* Tests: `test/three_test.dart`. The screen tests of before walk the Home of before (`test/flutter_test_config.dart`, `homeThree`).
  Not verified: a real phone, the live servers, HO's and a driver's Home in a test.

**3.174.2 (beta) – the "slow network" line only when the phone's internet is really slow (asked 27-11-2026: "slow network issue sarkhe
dakhwat aahe wifi la connect aahe … kharach network problem asel tr as error dakhaw vinakaran nko realtime haw"; PR #244 put onto the
monitor of 3.174.1; Dart only):** the moment a request has waited 5 s the app asks Android's check address (again at most once in 10 s
while it waits); the line "Slow network – still waiting for the server" shows only when that check took 1.5 s or more or failed
(`netSlow`, the result counts 15 s). A fast check = our server is late: no line – the page's own waiting shows. Before the check
answers: no line.

**3.174.1 (beta) – the network monitor after its audit (28-11-2026, his brief "Network Health Monitor — Audit, Optimize & Measure":
"Do not falsely blame the internet when backend performance is the actual problem"; Dart only – it can go as a patch):**
* **Server slow is not Internet weak** (`core/net.dart`): a slow answer (middle time 800 ms or more, or one over 5 s) is "Server slow"
  while the phone's own internet check is quick, "Internet weak" only when that check itself took 1.2 s or more or did not answer. One
  check, at most once in 2 minutes, only while a server is slow. His screenshot (Mechanical 3.8 s … nothing failed) read "Weak" before.
* **The Internet row follows the newest proof**: a server's answer after the last check = the internet works ("no answer" beside
  servers that all answer is gone); the check asks a second address before it says "no answer".
* **Lighter**: the idle request to the Portal 30 s → 60 s → 2 minutes while all is good (120 → 31 an idle hour, measured in the test
  clock); "Check now" and the rhythm share one request on its way (6 → 1); the monitor's own request counts as "no answer" after its own
  15 s, not 40 s; the hanging chip's 250 ms clock runs only while a page has one.
* **The sheet**: "Network" on one line (the theme's full-width outlined button left the heading no room – letter under letter); the
  words "Server slow" / "Internet weak"; each slow server marked; long names in two lines.
* Not changed: the servers, the limits of a request, the retries, the line under the header. Not measured: real phones, the live servers.

**3.174.0 (beta) – the site home: attendance in one tap; each module only its own things (27-11-2026 – the approved design "LION –
Quick attendance & clean modules"; his words: "vehicles and Hr … ethe attendance mark krne sathi option de … jyala access asel tya site
madhe disel 3 site cha asel konti hi site open keli tri attendace option asel te dable ki lagech slefi sathi camera open click kel
attendace lavli baki terms check krun … vehicless war click kel ki fkt vehicle related asel hr store purchase he as kahi nahi disnar hr
madhe gelo ki fkt hr related"; then "vehicle la as dark madhe ka keley ani hr dark nahi … vehicle madhe aat gel ki fkt vehicle related
asel menu madhun pn other disnar nahi"; his picks: both tiles white, the quick attendance in this beta, the Mess on the site home):**
* **Attendance on the site home** (boards 1–5, `ui/attend_strip.dart` `SiteAttendCard`): a person with HR on ANY of his sites sees the
  card on the site home of every site – "Not marked yet today" + the shift → **Mark IN**; "IN marked · 09:14", "On duty · 2 h 10 m" →
  **Mark OUT** (asked "Do you really want to punch out?" first – the same sheet as HR's dial, now `askPunchOut` in `hr_shell.dart`);
  "Attendance done · IN – OUT" → "Open HR". A tap opens HR's own one-press marking (`AttendanceScreen` quick + auto): his place is read,
  the selfie camera opens by itself, the punch goes with every check of HR's (work place, his one phone, Developer Options, the
  network, the face where the site asks, the server's day) and "IN marked" is said big; back on the site home by itself. Nothing of the
  checks is new or skipped; what stops a punch (outside the work place → try again / with a reason) is said there as before. New: the
  one press starts only when the server says the same IN / OUT as the button (`want`) – an entry of the HR office made meanwhile shows
  the page instead (HR's dial too). The card shows what this phone kept (no question to the server); HR's location while on duty goes
  on as before. HR paused at the site: the button opens Pay.
* **Vehicle only vehicle**: Vehicle's Home, "View All", ≡, + New entry, Entries and the search no longer have the Store, Purchase,
  Engineering or HR (nor the Store's items); the small attendance tile and the Mess strip are gone from it; "Today's work" keeps the
  vehicle rows (the Store / Purchase / RFI rows: their figures are on their tiles of the site home). Where there is no site home
  (ELEPHANT) nothing changes.
* **The site home**: Vehicle's tile white like HR's (gold edge); the Store, Purchase and Engineering he has at the site as their own
  tiles with what waits there (the same calls as before); FALCON's Mess strip under them. HR opened from the site home has no Mess card
  (it is on the site home); HR without a site home (an employee's "My HR", ELEPHANT) keeps it.
* Not changed: the server, HR's checks, the selfie / "marked" / outside screens (HR's own, as on HR's dial), the web.

**3.173.0 (beta) – one LION app: the company code, the site home with Vehicle and HR, HR's subscription (27-11-2026 – the approved
design "LION – Modules & Subscription"; his words: "ekach app asel lion wali tyache madhe tab astil modual che … app login krayche adhi
company code vichrel nantr logn page yeil … VTR madhe gel ki ek mast greting ani ek unique ui madhe modual distil … Mechanical la name
apan ata VEHICLE … HR MODUAL MADHE PAYMENT LAWAYCHE AAHE"; "HE BETA VERSION WAR JAIL JYANA BETA ACCESS AHE TYANACH DISEL"; later: "montly
… ki days war … single and bulk … demo sathi upi id … payment page war gst … dakhawayche nahi fkt line including all taxes"):**
* **The company code first** (board 1): no code on this phone yet – the sign-in screen asks "Company code" (the ERP's `/api/company`:
  one code, one answer, never the list); the code is kept on the phone and shown on the navy (tap → "Change company?"). A company whose
  sign-in is at another address is not opened by this app yet ("signs in at its own address") – today only RCL exists. ELEPHANT asks no
  code. A phone already signed in is not asked until it signs out.
* **The site home** (board 4, `screens/module_home.dart`): at a site where he has **Vehicle** (Mechanical) – with **HR** (the office's
  or "My HR") or without it – the site opens on the greeting ("Good morning, Sujit", the day, "Have a safe and productive day"), the
  site (tap → another site) and his modules; **Vehicle** opens Mechanical's Home as before, **HR** the attendance app's pages. Back on
  either Home – and Me → "Your modules" (a phone without a Back key) – brings him back; another site opens on its site home again.
  (Later the same day, his words with a tester's phone: "new page fkt head officela apply zal vtr and 18 b la nahi te kr" – it first
  showed only where he had both; now also where Vehicle is his one module, with the Vehicle tile alone.) A site with HR only (an
  employee's "My HR") opens his attendance at once, as before. His start page (Settings) opens once for an opening of the site, not at
  every return to Vehicle.
* **HR's subscription** (boards 5a / 5b, the Portal's step 16): the HR tile says "Subscription due" / "Paused – pay to open" / "Free
  trial till …" (the Portal's `/api/pay` `mine`; a Portal of before: nothing shown). The **Pay** screen: the company pays (Bulk – the
  users counted per site, one user's price and the total) or each employee pays (Single – his plan), for **1 month** or the **days**
  the Portal set; only **"Including all taxes"** – never the GST apart. A person whose company pays and who is not its HR admin is told
  to tell his admin. **Pay** opens Razorpay's page outside the app, or – the demo, payments straight to a UPI ID – his UPI app with the
  amount and the remark (`SKL-…`); back in the app (or pulled down) it is read again: paid → "Paid – thank you. HR is open." (HR's
  sign-in made again, so its new ticket carries the payment). A UPI payment opens HR only after the Super Admin pressed **Received** in
  the Portal. HR's answer "paused" (402 – rcl-hr `lib/paygate.js`) shows the Pay screen **in place of HR's pages** until it is paid –
  nothing is deleted. Released on **beta** only (the testers), with the Portal's "Who is asked to pay" on "Only the testers".
* Not built: "Pay every month by itself" (UPI Autopay – Razorpay's mandates); festival / birthday wishes on the site home (no source of
  them yet); another company's own Portal address in the app. The app's calls ring while Vehicle is open (as on Vehicle's pages before),
  not on HR's pages.
**3.172.1 – one phone, whichever app (27-11-2026, his words: "Aik n ata je user la error aahe in out nahi dakhwat device tr same aahe n
app play store aso ki apk" → "Kr he fix"; rcl-hr step 22):** Android names the phone for an app by the app's signing key, so the Play
Store's app and the APK on one phone gave HR two numbers – the second app had no IN / OUT ("tied to another phone"). The app now also
sends `hw` – the phone's DRM number (Widevine's device id, the same for every app of the phone), only as a SHA-256
(`MainActivity.drmId`, `AttendKit.info`) – with `myAttend` and every punch; HR (step 22) takes the other app of the SAME phone as that
phone. A phone without a DRM number, or HR before step 22: as before. Needs a new app (Android code – not a Shorebird patch): the APK
from `main` and the Play Store's app. Not verified: a real phone with both apps (the DRM number on that phone).

**3.172.0 – the last app given by its file (27-11-2026, his words: "ekda he new build phone play store la gel ki apan apk purn band krnar
aahot"; his answers: it keeps working until the person has the Play Store's app, and this last version says so with the Play Store's
button):** in the app given by its file (Android – not the Play Store's app, an iPhone or a computer), at every opening, once:
**"Sketchline Lion is on Google Play"** – Open Play Store (its page) / Later; it says the app keeps working until he moves and to open
it once with the network on before removing it (the entries kept on the phone are sent). No file of ours is offered any more – no APK
after this one (`core/update.dart` `movePlay` / `offerMove`, Home and HR's opening). With it, Mechanical's `/app` page gives the Play
Store's app (rclerp update-281). Released as beta → stable as usual, once the Play Store's update (3.171.0 / 100007) is live.
**Taken back the same day (27-11-2026, his words: "apk sathi je updet diley te roll back kr … play store cha pop up pn band kr to
nahi disla pahije"):** the GitHub release 3.172.0 (252) is a pre-release (he set it – nothing deleted): a phone of 3.171 is not offered
it; `movePlay` is off (`() => false`), so no phone shows the popup and the app given by its file looks for its own update again, as
before; a phone that took 3.172.0 gets it by a patch of 3.172.0+252 (patch.yml, "file"). The Play Store's app is not touched.

**3.171.0 patch 3 (25-11-2026 – his word with FALCON's "5.9 km away" and Google Maps' 12 km: "app ase ase fake imformation denare tr
kahich thik nahi chalnar"):** both points were right – the distance was the straight line. FALCON inside the app (its pin → its "road
distance" commit) and the Mess card / strip now say how far **by road** (FALCON's server step /api/route – Google's Routes API, the key
only in FALCON's Vercel) once FALCON is ready for him; until then "5.9 km in a straight line" – in English, मराठी and हिंदी
(`messFar`, `falconRoadMetres`). Dart only – a Shorebird patch of 3.171.0 (251).

**A new password with an e-mail code; the code limits (25-11-2026 – a Shorebird patch of 3.171.0, with the Portal's pull request
"otp-password"; his words: "login with otp krtan given password nko aahe new set kru shakel … forgot kru shkel email la otp yeil forgat
krun new set kru shakel … resend 6 time tya nantr 15 minute cha block pratek invalid otp or otp request la remaining kiti sangitle jail";
his answers: 6 codes in all, 6 wrong codes, "Forgot password" for everybody but the Super Admin):** signed in with a code (e-mail or
WhatsApp) on a given password, "Set your own password" asks only the new password twice (`Session.byCode` – the Portal's `byCode`, also
from "me" when the app opens again; after the Portal's 30 minutes the given one is asked again). **"Forgot password?"** with the e-mail
code switched on turns the card: the e-mail, "Send code", the code and the new password twice, "Set the new password" (`otpReset`) –
the app opens; switched off, the help of before. After every code sent – sign-in by e-mail or WhatsApp, "Forgot password?", "Verify your
e-mail", HR's sign-in again – how many more codes may be asked for; a wrong code, how many tries are left; blocked, the minutes to wait
(`core/code_words.dart`, in English / मराठी / हिंदी; the Portal counts – the app only says what it answered; `ApiError.data` carries its
`left` / `wait`). Dart only, no asset. Not verified: a real phone, a real e-mail.

**3.171.0 patch 2 (25-11-2026 – his words: "hr aso erp aso app open zalel zale tyache maghe auto falcon pn on hoil … falcon opening chi
screen ti yenar nahi"; "final back erp hr madhe jail app band nahi"; "kal pahile mess pasun 20 km lamb hoto but app sangat hote 5 km … ekdm
perfect"; and his choice: FALCON always inside the ERP / HR app):** the Mess opens FALCON **inside this app first** – also when the FALCON
app is on the phone (its app only where FALCON cannot run inside); FALCON is **made ready behind this app** when the Mess card is there
(`warmFalconInside`: HR's pass → FALCON started, signed in, his home read – once a person a run, ended with the sign-out:
`Session.signOutAlso`), so a tap opens straight on FALCON's home, without a pass and without FALCON's opening screen; one back returns here.
The Mess card's distance only from an **exact** reading (± 100 m – `messExact`; a rough one from the towers can be kilometres off).
FALCON's pin moves to its "place exact" commit (the place in about a second, Parcel only outside the mess, no HR cards, "‹ HR" back here
instead of closing the app, Google's map everywhere). Dart only – the version stays 3.171.0; a Shorebird patch of 3.171.0 (251).

**3.171.0 patch 1 (25-11-2026 – his words: "erp aso attendace app aso ki hr app aso … location fetching la time ghetey location on asla tri
sudha he khup fast hoyla haw … ha app la user updet kryar nhi"):** the phone's place comes fast – `lib/core/gps_fast.dart`, for attendance
(`AttendKit.where`) and the ERP's photos (`whereNow`): the phone's own reading of the last 15 s is taken at once; else the first new reading,
asked every second (the plugin asked once in 5 s when no interval was given); on Android 13+ the phone may give its reading of the last 15 s
at once too. Attendance: a reading less exact than the site's "exact to … m" is not refused at once – new readings are asked for until one is,
within the same 25 s; Home's reading of a moment ago is used only when it is exact enough and inside (else the phone is read once more,
now); a reading still going on is waited for (no second one beside it); the read-ahead's 20 s count from the reading's own time. A made-up
location, Developer Options, the work place, the server's checks – as before. The background places (`hr_track.dart`, `vl_gps.dart`) are
not changed. FALCON inside this app: its pin (`pubspec.yaml`) moves to FALCONAPK's commit with the same fast place (its `lib/core/geo.dart`:
the reading of the last 15 s at once, then asked every second). **Dart only – sent as a Shorebird patch of 3.171.0 (251)** (Actions →
patch), no new app file; the version stays 3.171.0. The FALCON app itself (FALCONAPK, not on Shorebird) gets it with its own next update.

**Version 3.171.0 (23-11-2026 – his words: "app nasel tr ji app aahe tyatch open hoyla haw"; "jas ki bgh erp app madhe apan mark in button
diley te dable ki hr pn tya madhech open hot"; "falcon seprate pn chalayla pahije ani erp hr madeh pn chalayla pahije"):** the Mess card / strip
opens the FALCON app when it is on the phone (as before); when it is NOT, FALCON's own screens open INSIDE this app as one of its pages
(`lib/screens/falcon_inside.dart`) – the FALCON app's own code (package `falcon` from FALCONAPK, pinned by commit in `pubspec.yaml`;
its `lib/embed.dart`), signed in with HR's pass (no second sign-in), FALCON's database rules and server; "Back to RCL app" on FALCON's
home and the phone's back return. The FALCON app keeps working on its own. Android, in a build that carries FALCON's settings: GitHub →
this repository → Variables `FALCON_SUPABASE_URL`, `FALCON_SUPABASE_KEY` (the publishable key – a secret key stops the build),
`FALCON_SERVER` (`tool/falcon_defines.sh`); without them, an iPhone, or a fault: FALCON's web as before.

**Version 3.170.0 (23-11-2026 – the Super Admin saw nothing of the Mess: "kahich disat nahi yellow pn nahi" → "ho kr"):** while HR is
asked for the Mess card the Super Admin sees "Mess (FALCON) – Super Admin: asking HR …" at once (never an empty space; an answer
without words is said too); on HR Home he sees the card – or why there is none – even without a day of his own (he is nobody of the
Employee Master). Everybody else: as before (`lib/ui/mess_card.dart`, `lib/screens/hr_shell.dart`).

**Version 3.169.0 (23-11-2026 – asked: "emplyee back dated leave pn apply krta yawa ok ata krta yet nahi"; "ajun mala ERP and HR madhe FALCON
connect disat nahiye"):** the leave form's From may be any day of THIS month (the HR server takes a leave from the 1st of the month while the
month is open – rcl-hr act_leave of 21-11-2026; the calendar began at today). The Mess card: when it is not there, the Super Admin sees why –
HR's own words ("FALCON is not connected to HR yet …", "FALCON did not answer") or "no mess of VTR is in FALCON yet" (`FalconMess.why`,
`lib/ui/mess_card.dart`); nobody else sees anything, as before.

**Version 3.168.0 (23-11-2026 – asked: "urgent fix kr employee document upload krtana app madhun photo te add krtana app restart hote"):**
a photo of the camera or the gallery (papers, a leave's note, an entry's attachments – every `pickAttFiles`) is made smaller BY THE PHONE
(`maxWidth` / `maxHeight` 2000, JPEG 90 – `lib/screens/attach_box.dart`) before the app reads it: a 12–50 MP photo read whole took hundreds
of MB and the phone closed the app. And when a phone short of memory closes the app while its camera is open, the photo is not lost: the
app says beforehand what it is for, and My documents / the documents gate offer it when they open again ("Your photo is here – Attach?";
`lib/core/lost_photo.dart`, image_picker's `retrieveLostData`). Nothing is sent by itself.

**Version 3.167.0 (23-11-2026 – FALCON, the site mess, joined to HR; his words: "falcon la erp madhe nahi hr madhe jodaych karan erp main aahe erp
madhe hr aahe ani falcon hr madhe asel … erp sathi pn jas apan attendance sathi keley te ethe pn ek asel"; pictures N6 and N7 approved: "ho
banaw"):** the HR Home has a **Mess** card under Leave · Regularization · Documents · Salary slip; the ERP Home a **Mess** strip under the site and
Mark IN (`lib/ui/mess_card.dart`). Both show the nearest mess of his site (rcl-hr `falconCard` – FALCON's answer), how far he is / "you are at
the mess" (the attendance's own reading of the phone's place – nothing sent), the meal now and today's dishes; nothing at all when FALCON is not
connected. A tap: rcl-hr `falconPass` (2 minutes, once) → FALCON's own app (`falcon://app/hr?p=…`, only the package `si.sketchline.falcon` –
MainActivity channel `rcl/falcon`), or FALCON's web when the app is not on the phone; he is signed in to FALCON through HR (`lib/core/falcon_link.dart`).

**Version 3.167.0 (22-11-2026 – the Portal's step 15, the WhatsApp AI assistant; his decisions: "whats app pahilenda app and web 2 ni
sathi asel otp sign in pn chalu asel … user verify zala ki chalu zal … whats app war persoal details kyc bank details sensitive data janr
nahi"):** Me (and "My HR" → E-mail and password) has **Connect WhatsApp** when the Portal has the assistant switched on (`me.waBot`):
verified or not and until when; "Get my code" – a 6-digit code (10 minutes, once); "Open WhatsApp" opens WhatsApp with "LINK 123456"
typed to the assistant's number, he presses Send from his own WhatsApp (the number on his sign-in); the screen sees "Verified" by itself
(it asks every 4 seconds); "Disconnect". No mobile on his sign-in: said so; the Super Admin puts his own number there. The console has a
"WhatsApp" tab: who is verified now, "End". The Portal keeps and checks everything (`lib/screens/wa_connect.dart`; Session `waState`,
`waCode`, `waUnlink`, `waMyMobile`). Switched off at the Portal: nothing is shown. Not seen: a real phone, a real WhatsApp.

**Version 3.166.0 (22-11-2026 – the Portal's "Login with WhatsApp OTP", asked: "otp fill hotana nantr te verification hotana mast ui
animation … otp takla auto verify sign in button dabayla lagu naye … app and web doni sathi"; the pictures and the video he approved):**
when the Portal has the WhatsApp code switched on (`options.wa`) the sign-in OPENS on it – "Code on WhatsApp", the mobile number (+91),
"Send code on WhatsApp"; then "Sent to +91 … · Change" and six boxes (`lib/ui/code_boxes.dart`): each digit pops in, the sixth checks
the code by itself (no button) – the boxes run into one bar with a light passing, it fills green and a ✓, straight in; a wrong code
shakes red and the boxes empty from the right. Back from WhatsApp after "Copy code" the code fills by itself (Android – an iPhone asks
"Allow Paste?" for every look, there "Paste code"); "Send again in 0:59"; "No WhatsApp code? Use email and password" leads to the
password card, whose ways under "Sign in" are now "WhatsApp OTP" and "Email OTP" side by side. The Portal's `waSend` / `waLogin` – the
same code rules and sign-in as the e-mail code (`Session.waSend`, `waCheck`, `waFinish`). Switched off at the Portal: the sign-in exactly
as before. Not seen: a real phone, a real WhatsApp message.

**Version 3.165.0 (21-11-2026 – asked: "play store war developer account banwalell aahe … first app deychi aahe"; "si.sketchline.lion
he tu kr"; "in app updet sadh updet he tr lawaych aahech"):** THE PLAY STORE'S APP – a second way to build the same code
(`RCL_STORE=play`, `--dart-define=PLAY=true`; Actions → **play** makes the signed `.aab`, he puts it in the Play Console): the package
`si.sketchline.lion`, named Sketchline Lion (his correction of the same day), without the "install a file" permission and without the app's own file update – Google Play updates
it (`lib/core/play_update.dart`: Google's sheet once in an opening, the download while he works, put in at the next start or from Me →
"Install now"); Me has "Auto update" (the two taps in the Play Store – no app can switch that setting) and Share app sends the Play
Store's page. The code's own name (namespace, Kotlin classes, the iPhone bundle) is `si.sketchline.lion` everywhere; only the app given by its
file keeps the id it was installed with (`in.rachana.rcl.rcl_mobile` – with another id no phone of today could take its update). The build checks the Play app's package, name
and permission. Not seen: a real phone, the Play Console (an in-app update works only for an app installed from Google Play).

**Version 3.164.0 (21-11-2026 – his decision after the security scan: "offline punch not allow"):** with no network a punch is not
kept on the phone any more – "No network: attendance is marked only with the network on"; he marks again when the network is back.
(A punch kept by an app of before still goes when the network is back, while the server takes it – rcl-hr `HR_OFFLINE_PUNCH`.)

**Version 3.163.0 (21-11-2026 – asked with his picture of "My attendance" outside the place: "ethe pn google map yeyla hawa"):** the drawing
with the ring and the dashed line is now the map (`PlacesMap`, still – Google's where the key is set, as on Home): his nearest work place
with its ring and where he stands; the line under it still says how far.

**Version 3.162.0 (21-11-2026 – asked with his two pictures of "Add employee": "ethe kay upload karaych ahe te samajw … camera photo pdf
he name pratek phone war perfect disaw … monthly salary … login page ajun pn scroll krtey … site ani reporting person he page nit banaw …
send kel ki kona kade jatey te samajw"):** step 1 lists the papers to attach (ticked when attached) and its three sources have the picture
above the name (never broken); step 2 has the month's salary he proposes (it waits for the HO HR after the approval – rcl-hr); step 3 shows
the site by its name, the places as two clear choices and the reporting persons as a numbered list; step 4 and the sheet after "Send" say
to whom it goes, step by step. The sign-in page: the crest grows as small as 200 and the page cannot be moved while it fits.

Also in 3.162.0 (asked 21-11-2026: "diesel sathi meter change option dilay, ata log book entry madhe pn de – smart log book ani normal
log book madhe pn"): the **Smart Log Book's closing** has the tick "Meter changed" – the Start is the opening read today on the new meter and
the entry is saved as the Log Book's own "new meter" (`meter: new`; the normal Log Book has that tick already – web and app). No server change.

**Version 3.161.0 (21-11-2026 – four things he asked: "Add employee app madhun … login page scroll nahi zal pahije … 2 ni thikani sign out … HR madhech update check"):**
* **Add employee from the app** (`lib/screens/hr_more.dart` – rcl-hr `act_newemp`): Me › Company › New employees – "Added by me" (draft /
  waiting for whom / rejected and why / approved with his code and sign-in) and the four steps: 1 Papers (camera / photos / PDF, up to
  ten; AI reads a photo and fills what is empty – marked "AI") · 2 Details · 3 Work (all / selected places, reporting persons) · 4 Send
  (e-mail, WhatsApp, who it goes to). "Save draft" at every step. His sign-in after the approval is given on the web (the Portal's).
* **The sign-in page fits the screen** (`login.dart`): the crest takes what the sheet leaves (the sheet is measured) – it scrolls only
  while the keyboard is open or on a phone too small for both.
* **Sign out of HR** (a person with the ERP and HR – Me in HR): HR's sign-in ends on its server (`api.hrEnd` → rcl-hr `api/logout`), the
  phone remembers it (`kHrOut`), the ERP stays. HR opens again only through `HrSignIn`: his password – or a code to his e-mail when the
  Portal's switch is on – taken by the Portal (`auth` login / otpLogin). The main sign-out (the ERP's) is as before and forgets it.
  One login: the same password as for the app – there is no separate HR password.
* **Check for update** is in HR's Me for everybody (before: only for a person with HR alone).

**Version 3.160.0 (21-11-2026 – rcl-hr step 21 in the app; the pictures he approved, "adhi web banel nantr app"):**
* `lib/screens/hr_office.dart` – the app's own screens, the same server actions as the web: **Our team** (`teamAll` – every site's people, the
  birthday with the age, never the year), **Approvals** (`flowList` / `flowOpen` / `flowDecide` – Waiting · Approved · Rejected; a punch
  from outside with how far, the reason, the voice, the photos; a reject asks for the reason), **Release phone** (`devList` / `devRelease`,
  with the reason) and **Transfers** (`transferSetup` / `transferList` / `transferSend` / `transferOpen` / `transferAccept` /
  `transferReject`). Me → "Company": Our team and Approvals for everybody, Transfers and Release phone for who has HR's office.
* **A punch from outside a work place** (`attendance.dart`): outside, the message has the button "Punch in / out from here – with
  reason" → the reason spoken (the phone writes it; his voice is kept where the phone gives the microphone to both) or typed, and a
  photo TAKEN BY THE CAMERA with time and place written on it (`photo.dart` cameraShot – no gallery) → the proof is sent
  (`proofUrl`), then the same punch with `outside` – it is "pending" until his steps approved it. It needs the network (nothing of it
  is kept on the phone).
* Not in this version: Add employee with verification in the app (it is on the web: HR › Employees › New employees); a new employee's
  full form in Approvals (the app says where it is on the web).

**Version 3.159.0 (21-11-2026 – two things he asked):**
* **PUNCH IN / PUNCH OUT** ("attendance mark kartana sign in and sign out diste … tyache jagi punch in and punch out as banaw"): Home's
  round button, the question before OUT ("Do you really want to punch out?" – "Yes, punch out") and the day's lines ("Punched in /
  Punched out"). Signing in to the app itself keeps its word.
* **My documents – attached = there** (his decision, with rcl-hr: "document upload hot aahet te verification and approval sathi jatat –
  as nko … edit delete change as option astil"; "employee pn swata update kru shakel"): no "Being checked by HR" / "Verified" – a paper
  is in "Attached". Every attached paper has **⋯**: Open · Edit its number and dates (`myDocEdit`) · Change (a new file in its place) ·
  Delete (asks first; it leaves his list). A paper rejected before still says why and asks to be attached again.

**Version 3.158.0 (21-11-2026 – his picture of Home: "app madhe sign in kel ke red yeil sign out sathi ani sign in kraych asel tr green")
THE DIAL'S DISC SAYS WHAT A TOUCH DOES BY ITS COLOUR.** Home's round button (`ui/home_dial.dart`, `tone`) is GREEN when he has to sign
in and RED when he is on duty and a touch signs him out; its words are white on it. Today done / absent / cannot be marked: the plain
disc, as before. Light and dark. Nothing else of the card changes; no server change.
**Me (asked 21-11-2026 with his picture: "warti te sketchline and lion logo nko aahe te remove kr"):** the gold strip at the top of his
card – the product's name, "EMPLOYEE" and the lion – is gone; the card starts with his photo and name.

**Version 3.157.0 (21-11-2026 – his picture of Home under "The server did not answer in time": "ha error server kadhun ka aala check
kr, as sarkhe hote, he nahi aale pahije") HOME STAYS QUIET WHEN ONLY THE NETWORK IS SLOW.**
* **What it was:** the line is the APP's own – no answer within its 40 seconds (the HR server itself may take 30 at most) – not an
  error the server sent. Since 3.154.0 Home shows what it read before at once; when the reading behind it failed, the red line was
  put over a page that was working. And Home was read again at every opening, every return to the app, every page and tab: on a
  slow network several readings (six calls each) ran side by side.
* **Now** (`screens/hr_shell.dart`): **one reading at a time** (one asked for meanwhile waits and is done once after it); when his
  day is on the page and only the network did not answer, **nothing red** – it is tried again by itself after 8 seconds, three
  times; a part that could not be read stays as it was shown. Pulled down by hand, or with nothing to show, or any other error:
  said as before. The same for Attendance, Leave and My documents when they show what was read before.
* **Not verified:** why the answer did not come that time (the server's own log is not readable from here), a real phone.

**Version 3.156.0 (21-11-2026 – the pictures he approved: Attendance "ok he attendance che design approved ahe", Regularization "approved …
he ask to set he name nay thewaych, ethe regularization as") THE NEW ATTENDANCE PAGE AND "REGULARIZATION".**
* **Attendance** (`screens/attendance.dart`, the month): the navy card – a gold ring of how much of the month he was there, his days
  for pay "of N working days so far", Present · Half day · Absent · Leave; three tiles **Late days · Average in · Worked** (counted
  in the app from the days the server gives – nothing new is asked of it); **Calendar / Day list** (the list has a filter: All,
  Present, Absent, Half day, Leave, Late); the calendar's days are round, in the colour of what they count as, today in a gold
  ring, a dot on a late day; **a day opened**: its date, its shift, "Late N min" or what it counts as, Check in · Check out ·
  Total hours, the place it was marked at, Signed in / Signed out, why it counts so – and **Regularize** for a day gone.
* **Regularization** (`screens/attend_reqs.dart`; it was "Requests"): the navy card with **+ New** and Waiting · Approved ·
  Rejected; the parts **My requests** and – for a person others report to – **To approve** (their requests and their leave:
  Reject / Approve); every request a card with its road (Sent → Verification by the reporting person, when the HR office's setting
  asks for it → Approval by the HR office) and in words who it is with; **a request opened** (new page): who it is with, each
  step with its time, what he asked. The form is "Regularize a day". "Ask to set right" is said "Regularize" everywhere (the day's
  card, Home's note and tile, the marking page).
* **No server change, no SQL.** The reporting person's name is the one of his own record ("My HR"); the HR office is said "the HR
  office" (the server gives the decider's e-mail, not a name). A request cannot be taken back – the server has no such action.
* **Not verified here:** a real phone, iPhone; a request with a verification step with real data.

**Version 3.155.0 (21-11-2026 – the Leave pages he chose from the pictures: the page "yes first wali ok aahe perfect", its card "b ok ahe
he fix", the inner pages "ok aahet he sagle"; asked with them: "leave status he samjaw ki verification madhe aahe konakade aahe tyach
name, approval sathi pending konakade tyach name") THE NEW LEAVE PAGE, ITS FORM AND A REQUEST'S PAGE – WITH THE ROAD OF EVERY LEAVE.**
* **Leave** (`screens/leave.dart`): the navy card with gold survey lines – the balance large in gold (Paid leave · Comp-off under it
  for a person with a leave policy), **+ Apply** on it, and one strip: Added this month · Used · Requests. Under it the parts of the
  page: **Requests · Ledger** (a person with a leave policy) **· Rules** (how it is counted).
* **Every request is a card with its road** (`leaveRoad`, `leaveTrack`, `leaveCard`): Sent → Verification → Approval, each step with
  its person; and in words **"In verification · with Ravi Patil"**, **"Pending approval · with Amit Patil"**, "Approved · by …",
  "Rejected · by … – why", "Deleted". All of it is what the HR server already says (`waits`: the step and its people; `history`:
  who verified / approved / refused, and when) – **no server change, no SQL**. A leave without a verification step has the road
  Sent → Approval. The person of a step still to come is not known to the app and is not written.
* **A request opened**: the card says who it is with now (large) and how far it has come; "Where it stands" – each step with its
  person and its time; the buttons (Change days, Delete this leave), the papers and the full History as before.
* **Apply for leave**: on top "Balance now → After approval" (it follows the days chosen); From / To, Full day · First half · Second
  half, Reason, the paper, Send – as before.
* **Not verified here:** a real phone, iPhone; a leave refused at the verification step (drawn from the same rules, not seen with real data).

**Version 3.154.0 (21-11-2026 – the screens he chose from the pictures: the opening "ha mi photo dilay … he lau", the sign-in "login
p1 choose krel mi ekdam perfect aahe", Me "me card 2 he perfect aahe", My documents "d3 use kr"; and three things he asked for with
them) THE CREST, THE NEW SIGN-IN, ME AND MY DOCUMENTS; HOME'S HEADER STAYS; THE BAR IS A GLASS PILL; THE HR PAGES KEEP WHAT THEY READ.**
* **The crest** (`ui/crest.dart`): the lion in a round gold ring with its glow, the fine gold lines of a survey sheet, the gold wave –
  drawn by the app; only the lion is a picture.
* **The opening screen** (`screens/splash.dart`): the crest, the product's name (gold on dark, navy on light), its gold line, the
  line under it (the Portal's Branding), "Build • Manage • Move Forward", the gold wave, "Preparing your workspace…" with the REAL
  progress in a gold bar, the version. **No photo, no film, no red.** Light when the phone is light, dark when it is dark. "No
  connection" stays on the dark scene (smaller lion, its card, a gold button). The photos `pqc_road.webp` and `site_login.jpg` are
  no longer in the app.
* **The sign-in** (`screens/login.dart`): the navy crest with the language pill, the lion, the name; "Sign in" with its gold line,
  each box with its name above it, Remember me (gold tick), Forgot password?, the gold **Sign in**, "or", **Login with Email OTP**
  (only when the Portal has it on), the version. Light / dark with the phone. Everything it did is unchanged (password, a code by
  e-mail, the first own password, Remember me, the three languages).
* **Me** (`screens/hr_me.dart`): his **identity card** – the gold foil strip with the product's name and lion, his photo (a touch
  sets it), name, designation, Code / Site / Reports to, "Profile complete" with a gold bar; **My record** – one card with a
  gold-ringed round sign each for My details, My documents (red count: papers missing), Company policies (red count: to read and
  accept), My team (only a reporting manager); **App** – pills two in a row: Language, E-mail & password, Privacy, Reminders (On /
  Off), Change site (more than one site), Check for update; the Sign out bar. The same rows as before – nothing added, nothing taken away.
* **My documents**: on top "3 of 10 attached" with a gold ring and what is still needed; then the groups **Needed from you** (missing,
  or rejected – with the HR office's reason and "Attach again"), **Being checked by HR**, **Verified**, **You can also attach**. Each
  paper: its sign, its name, "Attached 20 Nov • Open", and **Upload** (gold) or **+ Add**. The server's actions are unchanged.
* **Home** (`screens/hr_shell.dart`): his name and the bell **stay at the top** while the page moves under them. The card of the dial
  (SIGN IN / SIGN OUT, Check in · Check out · Total working hours) is **lower**: a smaller dial (never past 256 wide, the same on
  every phone), less air round it – everything in it stays.
* **The bar**: only the pill – the page goes on under it (`extendBody`), nothing square round it; glass (the page shows through,
  softened), a little smaller (62 high). Every page's list ends clear of it.
* **The HR pages keep what they read** (`core/hr_cache.dart`, asked 21-11-2026: "cache data banwayla hawa … new lagech disel … old
  data disu deu nko"): Home, Attendance (each month), Leave and My documents show AT ONCE what they read the last time and ask the
  server in the same moment; the server's answer always takes its place and is kept for the next time. Per person and site; only
  reads (a punch, a request, a paper go to the server as before); today's IN / OUT is shown from what is kept only when it is of
  today; signed out: forgotten from memory. Before: the Attendance and Leave tabs showed an empty page and asked the server every
  time they were touched.
* **Not verified here:** a real phone (the glass of the bar – its blur – is drawn only on a phone; the pictures show it plain), iPhone.

**Version 3.153.0 (20-11-2026 – the Home he approved from the pictures: "ok he design approved aahe", the bar: "s2 gheu ok soft gold
… tab bar pn approved", and what he added with them) THE ATTENDANCE APP'S NEW HOME, BAR AND ME.**
* **Home** (`screens/hr_shell.dart`): who he is – employee code, designation, reporting manager (rcl-hr `myHr` → `employee.manager`,
  "–" until that server change is live); **the dial** (`ui/home_dial.dart`) – a line for every half hour of the shift with the time at
  every hour, gold up to "now", the disc with a **live clock of the server's time** (myAttend's `now`, kept going by the phone),
  SIGN IN / SIGN OUT; **Check in · Check out · Total working hours**; **My work locations** (`screens/hr_places.dart`) – a small map
  that never moves (a touch opens the big map; ✕ goes back where he was), each place green "You are here" / red "2.4 km away" with
  **Directions** (Google Maps); **This week** – day, date, the letter and the word; the four tiles and "For you" as before.
* **Sign out is asked first** ("kahi lokanche chukun sign out hot"): "Do you really want to sign out?" – No, stay on duty / Yes, sign
  out. Sign in goes straight on as before (one press: the place, the selfie, the punch; the message closes by itself).
* **The bar** – "Soft gold": a soft raised bar, the open page in a pressed-in well with a gold edge that glides to the page chosen.
  Home · Attendance · Leave · Me; the marking button of the middle is gone (the dial marks).
* **The bell** opens his notifications only (`MyNoticesScreen`); its red dot = one not seen yet. Requests stay on their own tile.
* **His photo** no longer blinks: the HR server gives a new ten-minute link at every reading – the first link of a picture is kept
  while the app runs (`hrFace`), and the picture fills the whole circle.
* **Me**: his identity card (navy and gold); **My details** now holds his photo (set / change) and his phone; rows taken away – My
  photo, My phone, Notifications (the bell), My work locations (Home), Salary slips (Home's tile), Look.
* **The look follows the phone** (`ui/hr_skin.dart`): dark mode → Midnight Gold, light → Pearl, at once on every HR page; nobody
  chooses it in the app. (The ERP's own screens – green and cream – have no dark look yet: a piece of work of its own.)
* **Attendance PDF**: on Android 10 and newer it is put straight into the phone's **Downloads** with a notification that opens it
  (`MainActivity` "saveDownload"); an older Android and iPhone hand it to the share sheet as before.
* Not verified here: a real phone (the Google map, the notification, the dark mode switch) – the build draws the screens and runs the tests.

**Version 3.152.0 (20-11-2026, his decision: "app open krel user terms and condition pop up yeil … allow decline … decline kel tr
attendance mark nahi krta yet … kuthun pn deta yaw … user ne allow kel ki te data store aswa"; the Portal's step 14) THE APP'S TERMS /
LOCATION NOTICE.** Once, when the app opens (`screens/consent_gate.dart`, `core/app_consent.dart`): what the app uses – location for
attendance while on duty and for the live tracking of a vehicle with a driver (also in the background, shared with HR / the employer),
the camera and the face, the helper (AI) – with links to the website's Privacy Policy and Terms, and **Allow** / **Decline**. Allow is
recorded on the Portal (`auth` → `appConsent`; its "me" says `consent.need` while it is still to accept). Decline records nothing: the
app opens, but attendance cannot be marked, and the vehicle's GPS and the on-duty location do not start, until he allows – asked again
at the punch, and at any time in **Me → Privacy & permissions** (both Me pages). Not shown again on opening once seen; a new version of
the notice (`AppConsent.version` = the Portal's `APP_CONSENT_VERSION`) is shown once more. While he is on duty the app itself shows
nothing about tracking (the phone's own location mark stays). Before the first typed question goes to the AI service the assistant asks
once ("Use the helper (AI)?" – kept on the phone). A Portal of before step 14 (no `consent` in "me"): nothing is shown, nothing changes.
Tests: "the app's terms / location notice" (screens_test). Not run on a real phone.

**Version 3.151.0 (20-11-2026, his decision: "jy user ni documents upload keleli nastil tyana compulsory aahe document upload krne … app
open krel direct document upload screen yeil … adhar card pan card bank details driving lience ani eduction … ek ek ki mg submit hoil …
upload zalel asel tr ti screen nahi yenar … sobat anek documents … edit delet"; all compulsory, PAN / Licence / Education may be "Not
available", Aadhaar & Bank never):** the **documents gate** – before anything else, a new employee uploads his FIVE papers; the whole app
waits until he submits (`lib/screens/docs_gate.dart`; the server is rcl-hr `act_docgate` – `myGate` / `myDocNa` / `myDocDelete`).
* `DocsGateHost` wraps the Home at `Stage.ready` (main.dart): it asks `myGate`; if the required papers are not done it shows `DocGateScreen`
  over the whole app (no Home, no bar). A person who is not an employee, or a site with no HR, never waits; HR unreachable does not lock
  the app.
* The screen (the approved mockup): the five cards – **Aadhaar, PAN, Bank, Driving licence, Education**. Aadhaar & Bank **must be
  uploaded** (no N/A); PAN / Licence / Education have **"I don't have this"** (→ `myDocNa`). Each card: **many files** (Camera / Photos –
  several at once / PDF), a green ✓ when done, each file opens / is removed (`myDocDelete`); progress "X of 5 done"; **Submit** turns on when
  every one is uploaded or N/A, and opens the app. A "Sign out" is there so nobody is stuck. The files go to his own "My documents".
* Nothing of this is in the app in Marathi by itself (3.150.0 – English by default); मराठी / हिंदी chosen in settings shows it in that language.
* Tests: `test/screens_test.dart` (the gate blocks Home; Aadhaar/Bank have no N/A, PAN does; two files on Aadhaar; Submit off until done;
  N/A the three; Submit opens the app; the two papers and three N/A reach HR); `test/fake_server.dart` (`myGate` / `myDocNa` / `myDocDelete`).
  The existing strip test now expects the one `myGate` check at Home.

**Version 3.150.0 (20-11-2026, his decision: "app language default english asel sagli kde user setting mdhun change kru shakel english
mdhe marathi mix as ny disnar"):** the app is **English by default** – no Marathi second line / "English · मराठी" mix anywhere. मराठी /
हिंदी are chosen in **Me → My settings → App language**, and then the whole app (titles, buttons, messages, the assistant's own lines,
help, errors) is in that language. What changed:
* `lib/ui/t.dart` `MrLine` now draws nothing (the Marathi line under an English title is gone); `lib/core/lang.dart` `bi(...)` returns
  English when no language is chosen (was "English · मराठी"); `lib/screens/login.dart` the password boxes drop their "(दिलेला)" hints.
* `lib/screens/settings.dart` the written-language default (`lang` – help, the assistant's own lines, errors) and the app default
  (`appLang`) are English; a person who never chose sees English. One stored as मराठी / हिंदी keeps it.
* **Voice stays मराठी / हिंदी by itself** – understanding speech is separate; it is not forced to English.
* Tests: `lang_test` (default English, no mix); the brief / help / memory tests pinned to a Marathi-written user so they still cover
  the Marathi path; the login and settings "second line" checks now expect no Marathi line.

**Version 3.149.0 (20-11-2026, HR's location tracking – rcl-hr step 20; asked: "saglet main location tracking pratek employee ch karaych
aahe … bydefault saglenche on asel off pn krta yeil date wise pn … 1 month sathi asel 1 month nantr auto delet hoil backup gheta yenaar
nahi"; his answer: "duety in zzal ki out prynt track aasel tya nantr nahi"; and his decision of 20-11-2026 "user la samjle nahi pahije
ki tyachi location track keli jatey … app madhe he samjnarach nahi … fkt ho hr and super admin la web warun disel"):** **his location is
sent to HR only from his IN to his OUT, and nothing of it is shown anywhere in the app** (`lib/core/hr_track.dart`). Home asks HR's server
(`myTrack` – on duty and not switched off for him today) after every IN / OUT and whenever it is read; on: a point every 5 minutes (one in
5 minutes is kept), waiting on the phone in a file (also with no network) and sent in one call about every 5 minutes (`trackSend` – each
with its own number: sent twice, kept once; at most 500 a call).
* **Shown to the employee: nothing.** No box, no card, on any of the four pages; his "My HR" on the web shows nothing either. Only the
  HO HR / the Super Admin see it, on the web (rcl-hr's tracking page). The start at IN is silent.
* **What the phone itself shows cannot be hidden** (the system forces it; he chose this knowing so): Android a foreground-service
  notification – its words are plain **"Attendance"**, no mention of HR, location or sharing – keeps it coming while the app is in the
  background; an iPhone the "location" background mode and its blue bar. `NSLocationAlwaysAndWhenInUseUsageDescription` names **attendance
  and the vehicle log book only, not HR** (Info.plist and `tool/patch_platforms.py`).
* A driver whose Smart Log Book GPS already runs: no second GPS (`VlGps.taps` / `VlGps.before`). It stops at OUT, at sign-out, and when
  HR's answer says off. The app opened again on the ERP's Home while on duty: what was on goes on, nothing asked of the server (`HrTrack.resume`).
* HR keeps the points 30 days, then they are deleted; never in a backup (the HR server). A server of before (no step 20): `myTrack` is an
  unknown action – nothing is started, nothing changes.

**Version 3.148.0 (19-11-2026, Mechanical update-269 – asked: "diesel issue krtana … meter change kela asel new reading asel tr … ek option thew
meter changed … log book entry … chukich vehicle war zaley tr ediat kel ki vehicle number change krta yet nhiye … 10 or 20 entry … ek ek
kel tri ani bulk madhe kel tri … fkt log book transfer hotana diesel transfer nahi"):** **Diesel Issue – "Meter changed"** under the
reading (one entry, the HO car fill, each row of Multiple entries): ticked, the reading box asks the new meter's reading, the photo's
reading is not held against the old meter (`getMeterReading` `fresh`), the save sends `meterChanged` – the server keeps "Meter changed"
in the Remark and does not hold the reading against the old meter; a fill opened for a change shows its tick and the Remark without it.
**Log Book – an entry made on the wrong machinery goes to the right one** (`moveLogRows`): its **Change screen** – the machinery is
tapped and another picked (only by itself: with other changes not saved it says so); its **details** – "Move to another machinery";
**the list** – hold an entry to tick it, a tap ticks more, the bar at the bottom: Move → the machinery → the question (only the Log Book
moves, the diesel stays) → moved; the server checks every one first – "Nothing was moved" with its reasons. A server of before: the
move is refused as an unknown action, nothing changes.

**Version 3.147.0 (19-11-2026, HR's leave of the same day – rcl-hr #81; asked with the Leave screen: "user la aplela takleli leve delet pn
krta yawi … leave apply krtanaach attachment aswi … status disel ki leave approval kuthh prynt geley ani kona kadhun pending aahe … 1 to 10
… 5 tarkela aloy kamawar return … sign in krayla gelo tr app error deil ani suggestions deil … swatche leve che days kami krnecha option …
wadhwayche astil tr approval lagel … user ni keleli changes pn diistel"):** with a server that asks it (myLeave `paper: true`):
**the paper in the form** (camera / photo / PDF – not sent without it: `myLeavePaperUrl`, then `leaveAsk` with `files`); **a touch on a
request opens it** (`LeaveDetailScreen`): where it stands and WHO it waits for (the reporting person by name, Site HR Admin, HO HR, the HR
office), its **history** (asked, verified, approved, refused, made shorter / longer, changed or deleted by the HR office), **Delete** while
it waits, **Change days** (`LeaveChangeScreen`: shorter – saved at once; longer – the extra days with their reason and paper wait for
approval; "Back at work today" fills the days in one touch). **On a day of his leave the attendance page says so** – no IN, a card with
"Change leave days" → saved → read again → IN is open (one press from Home goes on to mark). The HR home's note of a waiting leave says
who it waits for. A server of before: the screens are as they were (a waiting request opened can be deleted).

**Version 3.146.0 (19-11-2026, asked: "app install hotana mobile madhe khup time ghet aahe donload hote lage install lage hot nahi fix k" –
where: Android's own "Installing…"; his answer: the app smaller, 79 → ~50 MB):** Android's "Installing…" copies, checks and (Play Protect)
scans every byte of the app file. The camera's three readers – text reading (number plate, meter), face finding (attendance) and the QR
scanner – are no longer packed inside the app: the same ML Kit, from **Google Play services** (`android/build.gradle.kts` – the plugins'
bundled ML Kit swapped for Play services', `gradle.properties` – mobile_scanner's own switch, the manifest's
`com.google.mlkit.vision.DEPENDENCIES`). Play services fetches each once per phone: asked when the app opens (`MlReady.kt`); until it is
there, the face screens and the number plate say "getting the camera reading ready … keep the internet on" (`lib/core/ml_ready.dart`)
instead of "the camera does not work". A phone without Google Play services: those three readers do not work (everything else does).

**Version 3.145.0 (19-11-2026, asked: "app updet ale ki app kahi kam karu det nahi ata prt pahile sarke kruya … jewa jewa app open krel to
pop up yeil updet cha jr updet mhanla tr background madhe updet and install doni chalu rahil … close ch option pn de"):** NO UPDATE CLOSES
THE APP ANY MORE (the wall of 3.122.0 is not shown): a newer version is OFFERED at every opening (started, or back after 10 minutes away) –
"Update to …?" with Update / Close (`offerUpdate`, Home and the attendance app). Update: downloaded in the background (the app is used
meanwhile), "Install?" when it is ready; Close: he works on, asked again at the next opening. `release.yml`: a release is free by default
(an app of 3.122–3.144 still closes for one left unticked).

**Version 3.144.0 (19-11-2026, asked: "site hr admin nasel ok to user asel ani tyala pages wise access deta yawa"; his answers: the Portal's
Pages, Edit / View / No access – the Portal and rcl-hr of 19-11-2026):** Super Admin → a user → HR on a site → "Pages": an HR User's pages
of HR, Edit / View / No access each (`SaHrPagesScreen`, the Portal's `hrPagesSave`); an HR Admin has every page. HR itself checks them.

**Version 3.143.0 (18-11-2026, asked: "jyala jasa access asel tasa to edit kru shakel … portal madhun aahet tyana pn smart log book deta
yawa"; his answer: the server and one app update – Mechanical update-268):** the Smart Log Book follows its own access – "Smart Log Book"
beside "Log Book" in the Portal → Users & Access → Pages (`Session.canSmartLb`; a Mechanical before update-268 sends none – then Log
Book's, as 3.142.0). Log Book + Smart Log Book: both tiles; Smart Log Book "No access": Logbook only (the Smart Log Book is not asked);
Log Book "No access" + Smart Log Book Edit: the Smart Log Book only (its closing's Log Book entry of his own vehicle – the server
decides). A change of access in the Portal needs no app update.

**Version 3.142.0 (18-11-2026, asked: "prt old log book entry app madhe hawi aahe … app madhe 2 log book entry type astil – jo new aahe
to ani old, jyala jo asign krel tyala app madhun te karta yeil"):** the app has TWO Log Book entries again, each for whom it is given
(Home's tiles, ≡, Entries – `smartLbFor` / `oldLbFor` in `screens/smart_logbook.dart`): **Logbook** – the Log Book entry as before 3.132.1
(many machinery at once, the list, pending) for a person given Log Book in Users & Access; **Smart Log Book** – the new one (one vehicle:
take it, opening, closing, hand over) at a site where it is on, for a person with Log Book – Edit (the Admin too). A driver of the Driver
Master (his Portal line marked "driver" – `Session.mechDriver`) has the Smart Log Book only; where it is not on, his Log Book as before.
No server change.

**Version 3.141.0 (18-11-2026, his problem: "HO madhe aahet but ERP use nahit krt HO chi … HO cha access dyawa lagto mg tyana te
mechanical … sagle diste"):** every site of his is listed – one with Mechanical opens the ERP, one with HR only ("My HR" at Head Office)
opens his attendance pages only (`Session.hrOnly`, `HrShell`), nothing of Mechanical. Before, a person with Mechanical anywhere did not
see his HR-only sites, so he was given Mechanical there too. The Super Admin gives such a person "My HR" at HO only (Users & Access).
And ("tyala HO la jaychi garaj naswi direct VTR madhun … sign in kru shakel") from ANY of his sites his attendance, leave and slips
are those of his HR site (`hrSite`: this site when he has HR here, else his "My HR" site, then an HR office site) – the HR tile, the
attendance strip and the HR pages go there without changing site; the HR server decides as ever (his record, his work places – a
work place of VTR is given to an HO employee by the HO HR office).

**Version 3.140.0 (18-11-2026, asked: "other side madhe jast wel ghetey … face madhe user la problem alach nahi pahije"):** the face
registration takes a turned picture only inside its window (to a side 15–32°, up / down 10–25°) – a head turned too far could not
be matched on the HR server ("no face" / "not the same face"); it says what to change ("a little more", "a little less", "the
other side", "keep your chin level") on the screen and aloud (at most every 3 seconds); the next picture is taken at once (no
wait of 250 ms). The HR server's match stays as strict as before.

**Version 3.139.0 (18-11-2026, rcl-hr Phase 6 – reports and the manager's dashboard):** Me → **My team** (`myTeam`, shown only when
`myHr.team` > 0): a reporting manager's own team – today (in, late, on leave, off, not marked), this month's counts, the requests
waiting for him, papers missing. Read only. The office's 25 reports stay web only (his decision of 18-11-2026).

**Version 3.138.0 (18-11-2026, rcl-hr step 18 – Phase 5 of the enterprise HRMS, payroll):** Me → **Salary slips** show the parts
of the earned pay (his salary structure: Basic, HRA, …) and what the company pays beside his pay (EPF, EPS, EDLI, ESIC, LWF, the cost
to the company) – only on a slip that has them; also in the slip's PDF. The office's payroll pages (structures, release & payment, full
& final, registers) stay web only (his decision of 18-11-2026).

**Version 3.137.0 (18-11-2026, rcl-hr step 17 – Phase 4 of the enterprise HRMS, notifications):** Me → **Notifications**
(`myNotices`, `myNoticeSeen`): what the HR office sent him – shift reminders, papers pending / running out, a policy to accept, a
reporting change, the joining link – the new ones marked (Me says how many: `myHr.notices.unread`); opening the list marks them seen.
The same message may also come by WhatsApp or e-mail (the HR server's queue, `rcl-hr` step 17).

**Version 3.136.0 (18-11-2026, rcl-hr step 16 – Phase 3 of the enterprise HRMS, attendance & compliance):** Me → **My work
locations** (`myPlaces`): where he may sign in / out today (IN / OUT) and a place given to him that does not count today, with why.
Home's "For you" says when his papers are due under the **seven-day rule** (`myHr.doc_rule`; "Attach your papers – the app is held"
when the HR server holds his My HR until they are there). **The phone's own proof** (Android, Google Play Integrity – the standard
request; `com.google.android.play:integrity`): asked only when `myAttend` gives `integrity.project` (the HR server's
`HR_INTEGRITY`), bound to the punch (`rcl-punch|<punch number>`), sent as `integrity_token`; anything wrong gives none and the punch
goes as before (the server decides). iPhone (App Attest): not yet – it needs the Apple Developer account.

**Version 3.135.0 (18-11-2026, rcl-hr step 15 – Phase 2 of the enterprise HRMS, the Employee Master):** Me → **Company policies**
(`myPolicies`): the policies in force for him, each one's version; he opens one, reads it (its PDF: `myPolicyFile`), ticks "I have
read this policy and I accept it" and accepts it (`myPolicyAccept` – with this phone's model); Me shows how many are still to
accept (`myHr.policies.pending`). **My documents** shows the HR office's check of each paper (Verified / Being checked / Rejected
with why); a rejected one is attached again in its place (`replaces`). A **work place** may be for IN only or OUT only
(`can_in` / `can_out` of `myAttend`): the app looks only at the places allowed for this punch and says so – the server checks the
same. The HR office's own pages (Joining, Papers to verify, Company policies) stay on the web (his decision of 18-11-2026).

**Version 3.134.0 (18-11-2026, rcl-hr step 14 – Phase 1 of the enterprise HRMS, "PART 16 – SECURITY AND PRIVACY"):** the face
registration shows the HR server's own consent words (`faceConsentText` – in the app's language, English when none is chosen) on its
first screen and sends `consent: { version, lang }` with `faceEnrol` (an HR server of before has no words: the screen's own, as
before). Every punch carries the phone's own key (`attendKey` – 32 random bytes made once, kept in the phone's safe, kept when he signs
out; only its fingerprint is on the server; the key is never in a kept punch's file) and a kept punch carries the server's seal of
its time back (`anchor_sig` of myAttend). The HR server checks the key only once the Super Admin sets `HR_DEVICE_KEY_REQUIRED`.

**Version 3.132.1 (17-11-2026, asked: "apan jas tharwale tashi log book entry app madhe ka nahiye" – his choice "Log Book = Smart Log
Book"):** the app's Log Book (Home's tile, Entries, the start page) opens the Smart Log Book for a person with Log Book (Edit) – the Admin
too – at a site where it is on (`openLogBook`, `slbSiteOn` – set by Home's vlMe); its "Old Log Book entry" opens the Log Book as before;
a site without it, or Log Book View only: the Log Book as before. An Admin's Home shows "My vehicle" only while a vehicle is with him.

**Version 3.132.0 (16-11-2026, Mechanical update-263 – the Smart Log Book, his plan approved 15/16-11-2026; his pictures SLB 1, SLB 2 and
"Home – Log Book only"):** a driver (Log Book Edit) – `screens/smart_logbook.dart`: no vehicle → Scan the QR / number-plate photo / pick it
→ Take a vehicle (vlTake) → ONE opening photo a day (the phone reads it, the AI only when the phone is not sure; vlOpen) → on duty with the
GPS (`core/vl_gps.dart` – an Android foreground service, points in batches of about a minute with their own numbers, kept on the phone
with no network, GPS-off pieces and a reminder every 5 minutes) → Close the shift: the meter photo + the work said aloud (speech_to_text
→ vlAiText → he corrects it) → the usual Log Book entry (saveLogRows) then vlClose (once per phone action); no network: both kept on the
phone → or Hand over (the reading, a free driver; he accepts on his own phone – vlHandover / vlHandAnswer). Home: a driver with Diesel too
– the Diesel card and "My vehicle" the same size, slide from one to the other (two dots); with the Log Book only – "My vehicle" in the
place of the stock, his four figures (On duty / Today, Pending, GPS km, This month) and his to-do. Android: FOREGROUND_SERVICE_LOCATION.
(16-11-2026, "je pending aahe banwayche te adhi banaw sagle zal ki app relase") the rest of the plan in the same version: the office
pages as the app's own screens (`screens/slb_admin.dart` – Driver Master in Machinery, with "Bring from HR"; Vehicle Allocation and Live
Tracking in Entries → Log Book – the map is OpenStreetMap through flutter_map, no key; the route of a day); an iPhone also sends the
vehicle's place in the background (its location background mode – Info.plist); the Smart Log Book's messages (`t: 'vl'` – a vehicle
handed to him opens his Smart Log Book; GPS off / not seen, to the supervisors, opens Live Tracking); the voice of a closing recorded
while the phone listens (`core/vl_voice.dart`, package record – Android; a phone that gives the microphone only to the recording is
noted and from then on only listens), sent with the closing (vlVoice) and kept 60 days by the server.

**Version 3.131.0 (16-11-2026, Mechanical update-264, asked: "fuel histry aahe tithch tya entry sobat attch zalel photos pn dakhaw ok ani
time ani koni entry keli"):** HO's car → Fuel history (and its Vehicle History / Recent Activity – the same row, `FillRow`): each fill also
shows the time it was sent ("10:42 AM", the day too when it was entered on another day – `savedTime`), "Entry: <who> · DI-…" and its
photos as small pictures; a tap opens all of them large (the Diesel Issue list's own `DieselPhotosScreen` – no new call: the links come
with `getCarDetail`). Only for a person who may see Diesel Issue (the server gives them so); others see the fill as before.

**Version 3.130.0 (16-11-2026, asked: "app assa error dete yar asa error nahi ala pahije ocr enable rahude"):** HO's dashboard photo
goes through the app's own camera that reads the meter live on the phone (OCR – `scan.dart`, as on every site) and takes the photo by
itself; a reading it gets fills the KM box at once. Without it: the server's AI reads the photo, and when the AI sees no total reading (or
is not there / no network) the phone reads the photo too (`_phoneRead`). Only when none of them sees it the note says to show ODO (not
TRIP) and take the photo again, or type the reading. Nothing else of the four steps changes; other sites as before.

**Version 3.129.0 (16-11-2026 – Mechanical update-259; his pictures approved: "user diesel issue jewa buton dabel first vehicle number ani
dashbord photo … lagech next selct crd or cash … pump dispenser bill ani other … recent user tyache khali all … auto fill manual edit pn
ani save"; "ho ha flow fkt ho app user sathi asel … other side madhe ha badal nahi zala pahije"; "dispensor photo required bill ch pn
required … payment slip … card ni bharo ki cash photo required"; "ai khup storng haway"):** at a site on fuel cards (HO) a NEW fill is four
steps – **Vehicle** (the dashboard photo, its KM read by the server's AI; no number-plate photo) · **Paid by** (Card or Cash; the account's
one balance; the cards this person paid with last on top, then all the cards that may pay for the vehicle with their vehicles, its own
first, searchable) · **Photos** (pump dispenser, pump bill, payment slip – all three needed, for Card and Cash; Other photos as many as
needed, up to 20; the AI reads the three TOGETHER and the server checks them against each other – the litres, rate and amount fill their
boxes, which stay his to change; what to check is shown) · **Save** (everything once more, a line pressed opens its step). Back keeps
everything. The same entry, save, checks, no-network keeping and verification as the form. An edit, a correction and every other site:
the form as before. Home at HO: the fuel ACCOUNT's balance (each account once – never its cards added up). The 20 / 50 / 100 / 150 / 200 litre buttons are gone
on every site ("20/50/100/150/200 he kadhunch tak"); otherwise every other site's Diesel Issue stays as it was ("other site che diesel
issue style change hou naye" – a person with HO and another site sees each site's own way after changing the site). (3.128.0 is the open "Sketchline Beta" pull request.)

**Version 3.127.1 (15-11-2026 – his picture: "screen bgh ashi distey, fix krayla lagel – te cut zali"):** the lock screen fills the
whole screen. A Scaffold's page is only as wide as what is in it, so on a phone wider than 360 the lock stood at the left, as wide
as its Unlock button (280), the rest of the screen plain. `SizedBox.expand` around it; the screen tests check that the PIN pad, the
lion, Unlock and the password's Unlock are in the middle of the screen.

**Version 3.127.0 (15-11-2026 – "app lock … by default ti on aahe – ata te setting madhe asel, app la lock lawaych ki nahi to user cha
perspective asel, ani kas lawaych te user tharwel: pin ki password ki only finger ki only face – mhanje phone lock cha nahi";
"jyani phone la lock nahi lawale tyana notification jate – te ata band hoil"; "home screen la only client name and logo, three line la
click kela natr Sketchline logo lion, tyach khali name Sketchline, tyach khali small madhe Version Lion – je mi Portal madhe save kru
shakel"; his approved pictures: the light lock, the phone's own popup for the fingerprint / face):** THE APP LOCK IS THE PERSON'S OWN
CHOICE. Off for everybody (also those who had it) unless he turns it on: My settings → App lock (`screens/app_lock.dart`) – his own
4-digit PIN (typed twice), his own password (at least 6, twice), only his fingerprint or only his face (the phone asks once to be
sure; `biometricOnly` – never the phone's PIN). Kept only on this phone, for each person (`AppLock.kKey`; a PIN / password only as a
salted SHA-256, 20,000 rounds – never the code, never sent). The lock screen (`screens/lock.dart`) on the approved light design: the
lion, the name, the Portal's line under it, his name; then the PIN pad / password box, or for the fingerprint / face the phone's
own popup (by itself) with only Unlock and "Use password instead" on the screen. Forgot the PIN / password: asked on the screen, then
signed out – the forgotten one goes; "Use password instead": signed out, his choice stays; 5 wrong PINs / passwords: signed out. The
red "set a screen lock on the phone" line is gone. An Android phone says only that it HAS a fingerprint / face (not which) – both
are offered there and its own popup takes the one that is set; an iPhone says which (the other is grey). HOME: only the client – his
mark and name (top and the bar when scrolled); THE ≡ MENU: the lion, "Sketchline", and under it, small, the line of the Portal's
Branding (he saves "Version Lion" there). NOT verified on a real phone (the popup's look is each phone maker's own).

**Version 3.126.0 (15-11-2026 – "app updet krtana je kahi new updet aley tech fkt updet hoil ani baki continue aselch – pratek weli full
app download krayla ka lawatoys, karan changes small hotat ani updet matr sagle app"; "app 0 pasun pratek weli updet nahi zali pahije"):**
THE SMALL UPDATE. Android installs only a whole app file, so the phone makes it itself: the release now also carries, for the 5
newest builds before it (per processor), a file with ONLY WHAT CHANGED (`rcl-erp-<v>-<b>.<abi>.from-<build>.patch`; the builds are
listed in the release's line as `"patch"`). A phone on one of those builds downloads that file (measured on the real releases
210–215: **1.5–2.6 MB instead of 75 MB**), makes the new app file from the app file it already has (`lib/core/apk_patch.dart` – piece
by piece, nothing whole in memory) and checks the SAME fingerprint (SHA-256) as always before Android's "Install?". When the made
file is not the released one (the phone has another file – the first install's file for every phone, or a build older than the 5), or
the release has no such file: the whole file is downloaded by itself, as before – nothing is said. The patch is made and checked in
the release (`tool/apk_patch.py`, `tool/release_patches.py`: every patch is applied there and compared with the released file; one
that cannot be made is left out – the release never fails for it). `UpdateKit.kt`: `self` (the installed app's file), `alt` (the
whole file's address kept with a small download); its three notification titles say "Sketchline". **It begins with the update AFTER
this one** (this version must first be on the phone – it comes as the whole file). The first install and the beta versions
(`beta.yml`): the whole file, as before. NOT verified on a real phone: the patch is made, applied and compared on the build machine
and by the tests; that a phone reads its own installed app file and makes the new one was not seen on a phone.

**Version 3.125.0 (15-11-2026 – "ha icon sagli kade use kraych aahe … Sketchline sathi … aple app name madhe kuthech, web aso ki app,
Lion name nasel – Sketchline; ani logo lion; text name kuthech nasel"):** THE NAME IS "SKETCHLINE" (one word) AND THE LOGO IS THE
LION HE APPROVED (the realistic lion's head on black – `brand/lion`, made from his picture). The built-in name's second word is
empty (`ProductBrand.secondBuiltIn`; the opening screen writes a second word only when the Portal's Branding has one); every word of
the app that named it says "Sketchline"; the built-in logo (`assets/brand/sketchline_lion.png`), the icon of Android (every size,
the adaptive foreground and its background `#0B0D12`), the iPhone and Windows are the new lion. No text is in the logo. The source
picture is 736 × 1307, so the 1024 icon is an enlargement of it. Where the picture came from was not checked – he approved it.

**Version 3.124.0 (14-11-2026 – "aple app ch name change kraych aahe ani logo pn – Sketchline Lion … he app che page same aasel, ethle
name ani logo change hoil … RCL ha Sketchline cha client aasel, login zale nantr Sketchline Lion ha logo pn asel ani client cha logo
pn"; his choices: the name in gold + white, the icon and its name too, the prints stay the client's):** THE PRODUCT IS "SKETCHLINE
LION". One place holds it (`Product`, `ProductMark` in `lib/ui/brand.dart`): the icon on the phone (every size, Android / iPhone /
Windows) and the name under it; the opening screen – the same page, the lion on its black tile, "SKETCHLINE" in the logo's gold and
"LION" white, a gold line; the sign-in; Home (three places) – the lion and beside it the client's own mark, with the client company's
name under the product's; Me. **Not changed:** what is printed (the client's name and logo alone), the lock screen's and the update's
words, the app's id (`in.rachana.rcl` – the same app is updated, nobody installs anew). Changing these from the Portal without a new
build (the Super Admin's "Branding") is the next step and needs a database step of the Portal.

**Version 3.123.0 (14-11-2026 – "user jewa diesel issue krto … kiti wajta issue zalel aahe … koni entry keley … first view madhe te
patkn disayla haway"; his choice: the line under the card):** in the lists of Diesel Issue, Diesel Inward and Diesel Transfer every
card has a line under it – the time the entry was saved (the server's `at`, Mechanical update-246; the day too when it was saved on
another day than its own date) on the left, "Entry: <who>" on the right (`EntryCard._saved`, `savedTime` in
`lib/screens/entries.dart`). The Log Book: not yet – it does not keep the time of saving in what the app reads.

**Version 3.122.0 (14-11-2026 – the two videos he approved: "mala aple app madhe every click la transitions hawet ui animations hawet
je clearly visible and feel denare astil … fkt animation transition he sagle banawt ahe baki kahi changes naahit"):** MOTION ONLY, in
one place (`lib/ui/motion.dart`), for the ERP and the attendance app: a new screen **opens out of the touched place** as a growing
circle and closes back into it, the screen behind sinks a little (Android and the computers; the iPhone keeps its slide); a `Press`
goes in deeper, springs back and shows the wave from the finger; the page of a tab **slides in** from that tab's side, the chosen
tab's picture pops; Home's stock **counts up**, its card and the module cards **rise** one after the other; the gold + **turns** to ×
and its choices rise; in the attendance app Home's parts rise, the dial and the bar's buttons **bounce**, the gold line of the chosen
tab grows, the leave numbers count up, the days of the month **turn in**. Every motion ends by itself, keeps the same widgets around
what it moves (a screen never loses what it holds) and stands still with the phone's "remove animations". No screen, action, check or
server call is changed. Not done here: the motion of leaving the app (Android's own).
**The update that must be taken** (asked the same day: "app update nasel tr use krta yenar nahi … barech user app update kartch
nahit"): a STABLE version newer than the one on the phone is compulsory – one screen, "Update now", over everything
(`core/update.dart`: `mustUpdate`, `UpdateWall`) until it is installed; the newest version holds all the versions in between. A beta
version is never compulsory; a release can be left free (release.yml → "optional"). No network: nothing is closed – entries are made
and sent later as always. It begins with this version (an older app does not know the rule).

**Version 3.121.0 (13-11-2026 – his picture: "attendance che button etk moth aahe te redesign kruya … scanner che left bajula mark
attendance he button premium madhe banaw … site change je ahe tyala thode small kr"; and the Rule Book of HR):** on Home the wide
attendance band is a **small tile left of Scan** (`lib/ui/attend_strip.dart`): "Mark IN" (deep blue to violet, a gold edge), "Mark
OUT" with the time of IN (green), "Done" with both times (a quiet white tile); a tap opens the attendance app as before. The site
strip is smaller. **Leave under the Rule Book** (`lib/screens/leave.dart`, rcl-hr step 13): the one balance is Paid leave and
Comp-off together (he never chooses a type) with **his ledger**; a request can carry **papers** – a photo or a PDF, never needed –
attached, opened and (his own, while it waits) removed. A server without step 13 sends none of it: the screen of before.

**Version 3.120.0 (13-11-2026 – asked: "je success full che pop up ahet te animation madhe yawet ani khali nahi centre la astil
te"):** a thing that went well on the HR pages (a leave request or a request to set a day right sent, passed to the HR office, a
document attached, the photo set, the face registered, the password changed) is said **in the middle of the screen**: a card
comes up, a gold ring and the tick draw themselves, one wave and a few sparks, the words – and it goes by itself
(`lib/ui/done_pop.dart`). It never catches a tap; "reduce motion" only fades it. A refusal or a fault stays the red message at
the top with its "Help". Only the look – no server action, nothing new is saved.

**Version 3.119.0 (13-11-2026 – asked: "Sign in box che naw Email or mobile number … Diesel Day Book chi app screen … Salary slip
che Download PDF"):** the sign-in box says "Email or mobile number" (the Portal's step 12: a number signs in with the password);
the report **Diesel Day Book** (Mechanical update-237 … 239 – each diesel source its own columns Opening · Received · Transfer ·
Issued · Balance, a day's entries under its date, Today / Yesterday / This month); a salary slip's **Download PDF** (the slip as
the server locked it, with the company's name and logo, his name, ID and site). The new details of HR's employee sheet (company,
project, probation days, sign in / out) show under "My details" by themselves – the server lists them.

**Version 3.118.0 (13-11-2026 – his own attendance sheet as the pattern: "attendnce pdf as asaw … company name bold warti centre la …
employee name … site employee id … tyachi khali ek dark line … company logo pn … saglyat adhi date nantr day nantr work place …
late asel tr late as lihun … kiti minute … sign la thodi space … Work place madhe jithun sign in zal te … niyam hawe aahet je rules
apan set kelet te"):** the month's PDF in his layout – the logo and the company's name in the head, "Attendance for the Month …", the
employee, his ID, the site and the period, a dark line; the days in a ruled table (Date · Day · Work place · In Time · Out Time ·
Total Hrs · Status · Late "Late 12 min"); the Summary; the site's rules in words; room to sign (HR · Accounts · Director). The
day's work place and the rules come from the HR server (rcl-hr `myMonth`: `place`, `rules` – until that is live the column and the
note stay empty).

**Version 3.117.0 (13-11-2026 – "app chalu kel kel lagech app fetch krel user location … pop up … turn on location … attednnce pdf
download … te name green … red … face … khup khali aahe … bolun sangel … face reading fast haway"):** the attendance app
* **reads his place as soon as it opens** (`AttendWhere`, core/attend.dart) and keeps it young while Home is on the screen – IN / OUT
  use that reading (not older than 20 s) and need not wait; the rules of a punch are checked on it as before;
* **the phone's location off:** a box at once – "Turn on location" switches it on IN the app (Android's own box; else the phone's
  settings open);
* **his work place on Home:** its name in green when the phone is inside it; in red with the metres when outside, when the location
  is off or not found;
* **the month as a PDF** (Attendance → "Download PDF"; `core/attend_pdf.dart` – written by hand as a plain one-page PDF, no
  package: (3.117.1) the package `pdf` pulled an older `archive` in, with which `image` no longer builds): the company and the site in the head,
  the month and its period, every day in a row (Sr · Date · Day · Status · IN · OUT · Hours · Remark), the month's count in boxes;
  any month he opens. Its type has Latin letters only – a name in Devanagari is left out of the PDF;
* **the face check:** what to do now stands at the TOP, big, with its sign – and is **said aloud in his language** (English / मराठी /
  हिंदी; `faceSay`, the phone's own speech); the blink is read from the camera's own frames, many a second (`core/cam_image.dart`),
  no longer from a photo per look – the proof photo is taken when the blink is seen. The registration is as it was.

**Version 3.116.0 (13-11-2026 – his approval of the proposal: "tu je banwale aahe tyala manjuri aahe"):** **one press marks** – the
dial and the bar's middle button read his place and open the selfie by themselves (`AttendanceScreen(auto: true)`): no page in
between, nothing to slide; what stops a punch is said on the page as before. **One thing in one place:** Home = today (marking, IN ·
OUT · Hours, this week, For you); the bar's **Attendance = the month** (calendar, a day opened, "Ask to set right", My requests);
Leave; Me. The requests (regularize) stay – his word: "leave regularize ch option pn thew".

**Version 3.115.0 (13-11-2026 – "jo user aahe erp and attendance wala … tyala old screen distey tyala pn hi new screen disayla
pahije"):** a person with the full app sees the HR pages in the new look too – marking from Home's strip, the Attendance page, the
month, leave, the requests and their forms (`hrRoute` / `HrLook` in `lib/ui/hr_skin.dart` put the look's theme around every HR page;
the rest of the app keeps its own). And ("same view as it is … jasa normal attendace user cha ahe"): Home's attendance strip and the
HR tile open **the attendance app itself over the ERP** – the same Home with the dial, Attendance, Leave and Me, the same bar –
with the way back to the ERP on its Home (`HrShell(inErp: true)`); Me → Look is there too. What belongs to the whole app (e-mail
and password, update, site, sign out) stays in the ERP's own Me. Pearl until a look is chosen on the phone.

**Version 3.114.0 (12-11-2026 – his approval of the two designs: "ok he final 2 ni thew user je haw te switch kru shakel"; only the
attendance app: "fkt attendance app che boloty mi baki konache design changes nahit"):** the attendance app (a person with HR only) has
**two looks – "Pearl" (light, white and gold) and "Midnight Gold" (dark, glass and gold)**; he chooses his own in **Me → Look**, it
changes the whole app at once and is kept on the phone (Pearl until he chooses). `lib/ui/hr_skin.dart` holds the two looks; every HR
page asks it for its colours. **Home:** the dial – his shift as a ring from its start to its end, a dot where "now" stands, red from
his IN once he is at work; the disc in its middle marks (gold IN, red OUT – it opens the same marking page as before: his place, the
selfie, the punch); IN · OUT · Hours; this week; the four tiles; "For you" now also says a paper of his that runs out within 30 days,
his birthday and his years at work (rcl-hr "coming"). **The bar floats on all four pages** – Home · Attendance · the marking button
raised in its middle · Leave · Me (Attendance and Leave are pages of the bar now). Every page behind them (month, requests, the
forms, documents, salary slips, my details, my phone, language, e-mail) is in the same look. **Nothing of what may be done changes** –
no server change; a person with the full app keeps the HR pages exactly as they were.

**Version 3.113.0 (12-11-2026 – asked: "sign in and out ch notification ardha tas adhi user la den he ek mast idea aahe"):** the
**reminders of attendance**, made on the phone from what the HR server said last (`lib/core/attend_remind.dart`, `remindPlan`): **IN**
half an hour before his shift starts – today while it is not marked and the coming six days, not on a weekly off or a holiday
(`myAttend.week_off`, `days_off`); **OUT** while his IN is open – half an hour before the day is closed by itself (the shift's
time; without one: before the shift ends). Set again every time his day is read or a punch is taken; nothing is sent anywhere; no
shift = no reminder. **Me → Attendance reminders** switches them off / on (kept on the phone). Android gives them at about that
time (inexact – no special permission). **Not verified:** a real phone (does the notification come with the app closed, after
a restart, on phones that stop apps in the background), iPhone.

**Version 3.112.0 (12-11-2026 – asked: "attendance app madhe app update check update as kahi nahiye te banaw"):** a person with HR
only has **Me → Check for update**: the app's version, the same check and the same update as Me of the full app; a newer version
is said on the row when the page opens (`_UpdateRow`, `lib/screens/hr_me.dart`). **Me → Salary slips** (rcl-hr step 12): his own
payslips of locked months, the newest first – earned, extra days, deductions (PF, ESIC, Profession Tax, advance), net pay; read
only (`mySlips`), made by the HO HR on the web.

**Version 3.111.0 (12-11-2026 – rcl-hr step 9, asked: "realtime face recogniz ani geofence he 2 ni haway yatle ek jari nahi zal
attendence mark nahi honar … face first time register krawa lagel … nantr … employee saral face dakhwel ani match zala tr sign in"):**
when the site's rule "The face at every attendance" is ON (the web), a punch needs his **registered face** besides the work place.
**Once:** he agrees, then five pictures – front, one side, the other, up / down, the other (`FaceEnrolSteps`); the server takes them
only when all five are one person. **Every attendance:** the face straight, the eyes closed for a moment, open again
(`FaceBlinkSteps`) – that picture is the punch's proof photo; the HR server compares it with the registered face (`api/face` →
`faceCheck`, the site's percentage) BEFORE the punch: not his face = the server's words, no punch, nothing stays on the phone.
The phone (Google ML Kit face detection, on the phone, nothing sent anywhere) only says: one face, how the head is turned, are
the eyes open – it knows nobody (`lib/core/face.dart`, `lib/screens/face_screens.dart`). A site without the rule: the selfie as
before. **Not verified:** a real phone (the camera, the light, how fast a blink is seen), iPhone, how often 90 % refuses the right
person.

**Version 3.110.0 (12-11-2026 – rcl-hr step 8, asked: "user 1 day madhe fkt ekadach sign in and sign out … visrun gela tr systeam auto
sign out krel ani … absent … 4th late mark pasun direct half day"):** the rules are the site's (the web) – the app says what the server
says: with "once a day" the bar reads "Today's attendance is done" after the day's IN and OUT; a day closed by itself (OUT forgotten)
is said with its time and "ask to set the day right"; This month's day card says "closed by itself" and "half day by the late rule".

**Version 3.109.0 (12-11-2026 – asked: "user swatacha photo pn set karu shakel profile picture"):** a person with HR only sets **his own
photo** (Me → My photo, or a touch on his face: camera / gallery); it is kept as his paper "Photo" (rcl-hr `myDocAdd`) and shown on Me
and Home instead of his letters (`myHr.photo` – a link of the HR server), and to the HR office in its list and on his page.

**Version 3.108.0 (12-11-2026 – the eight screens exactly as he sent them back: "mala same as it is screen hawe aahet ya sagle leave
chi pn screen"):** My attendance – three tiles (This month, **Leave**, Requests) and the dark bar "Slide to mark IN / OUT" (pulled or
touched); This month – the sky with the days for pay and the working days so far, the month in its pill, Present · Half day · Absent ·
Leave, the colours' names; **Leave** (rcl-hr step 7) – balance, this month, used, "+ Apply for leave" (From, To, whole day / a half,
reason), my requests (a waiting one is taken back), how the site counts leave – said from its policy; **Requests** – "+ Ask to set a day
right", my requests, "To approve · my team" (their days and their leave); **Set a day right** – a page of its own. Look: `lib/ui/hr_look.dart`.
**A person with HR only** (nobody gave him Mechanical – `Session.hrOnly`): the app's own pages (`screens/hr_shell.dart`, `screens/hr_me.dart`) –
Home (his day in the sky with the slide, this week, Leave · Requests · Documents · Salary slip, "For you"), the bar Home · Attendance · Leave ·
Me, and Me: my details (to read), **my documents (he attaches a paper himself)**, salary slips (none before payroll), my phone, **Language**
(English / मराठी / हिन्दी – kept on the phone for him), e-mail and password, sign out. Needs rcl-hr's `lib/act_self.js` (no SQL). A person with
Mechanical: the app as it was.

**Version 3.107.0 (12-11-2026 – the clean attendance screens; asked: "je required nahi te text kadhayche clen version hawa … employee
monthly bghu shakel day wise nahi month wise", design approved "hech design final kr"):** My attendance – the place and the phone as two
small chips (a touch on the place checks where he stands), today's punches in one card, three tiles (This month, Requests, My team); one
language on these screens (English while none is chosen). This month – a **calendar**: a box a day in the colour of what it counts as, the
counts above, a day opened below by a touch with "Ask to set right". No server change. Next (his yes given): the home of a person with
attendance only, Me (details, documents, salary slips), leave, one language in the whole app.

**Version 3.106.0 (12-11-2026 – "All" first among the dates; the photos small, beside their boxes; asked: "first asel ek all …
te select asel", "mothe mothe te section nahi thewnar … dashboard photo tyach samorch auto reading … litres cha photo tyach
samorch qty", "date ani shift he pn nit dakhaw … fkt apan ui change krtoy baki kahi nahi"):** only the look and the order –
what is saved, read and checked is as before. **The lists** (Diesel Issue, Inward, Transfer – `lib/screens/entries.dart`; the Log
Book – `lib/screens/logbook.dart`): the first choice of the days is **All** and it is the one chosen when the page opens – the
newest entries of every date (as many as the server gives at once, 500; said at the end when there are more), each date above
its entries; a tap on a day shows that day. **The entry form** (`lib/screens/forms.dart`): the date and the shift on one line; a
new **Diesel Issue**: no big photo part at the end – the dashboard's photo small beside the reading, the Hour meter's beside the
hours, the dispenser's beside the litres, the others side by side under them ("Photo first – the number is read by itself");
**Diesel Inward**: the bill's photos first. The Log Book's entry form is not changed.

**Version 3.105.0 (12-11-2026 – attendance made easy; asked: "je user ERP use kartat tyana attendance pn yach app madhun lawaychi
aahe … simple easy to use … ek feel premium asaw"; approved the same day: the strip on Home, the page it opens, the "marked"
screen):** **Home** (a person who has HR on the site): a strip under the site's name (`lib/ui/attend_strip.dart`) – the sun slid
across, or a tap, opens the attendance page. The sky says where his day stands, understood without reading
(`lib/ui/attend_look.dart`): dawn "Slide to mark IN", day "On duty" with the hours since IN, dusk "Attendance done today". The
strip shows what this phone last read and kept (attendance is tied to one phone) – Home asks nothing of the HR server. **The
attendance page** (`lib/screens/attendance.dart`): the sky as its head with his name, code and where today stands; his place
drawn as a ring with him as a dot (inside, or outside with the metres); "This is your registered phone"; ONE button at the
bottom – "Selfie and mark IN / OUT". **The selfie:** a ring for the face, the day and the work place under the picture (on the
screen only – nothing is written into the photo). **Marked** (from the strip): the sun with a tick and the time, then Home again
by itself. Every rule – where, which phone, Developer Options, no network – is as it was (3.103.0); only the look and the way in
changed. Not built yet: a person with attendance only (no Mechanical on the site) still cannot open the app.

**Version 3.104.0 (12-11-2026 – two ways to sign in, "Verify my e-mail"; asked: "app relase kr … tikdun app wale user pn kru
shaktil he sagle kahi"; the Portal's steps 10 / 11):** the app's own screens of what the web has. **Sign-in:** under "Sign in" the
button "Login with Email OTP" – only when the Portal has it switched on; the e-mail, "Send code", the 6-digit code, "Sign in";
"Send again" after 60 seconds; "Continue with Password" (`lib/screens/login.dart`). **Verify my e-mail**
(`lib/screens/email_verify.dart`, from Me and from the strip): he types his OWN e-mail, the code goes there; from then on he signs
in with that e-mail – his user ID (the e-mail he was made with) stays the name every module knows him by. **The reminder**
(`lib/ui/mail_strip.dart`): a small strip on Home while his e-mail is not verified and the Portal's reminder is on – asked every
hour; nothing is ever closed. **Me:** "Verify my e-mail" / "E-mail verified ✓" with the e-mail he signs in with. The Portal keeps
and checks everything (`Session.otpSend / otpSignIn / verifySend / verifyCheck / mailAlert`); nothing new is kept on the phone.
Not verified on a real phone or with a real e-mail from the app.

**Version 3.103.0 (12-11-2026 – HR: my attendance; asked: "PURN HR MODUAL BANWAYLA GHE … WEB AND APP CHE NANTR APP RELASE KR"):**
Home → **HR** (for a person who has the module `hr`, or "My HR" `hrme`, on the site): his own attendance of today – the phone's
place against his work places (a point with its metres, an area, along the road: the same arithmetic as rcl-hr's), a selfie as
proof, **IN / OUT**. Outside a work place, with a reading worse than 100 m, with Developer Options ON or a made-up location
nothing is taken – only attendance is stopped. The punch is written on the phone first and sent at once; **with no network it
stays on the phone exactly as taken** (place, the phone's clock and its counter since switch-on, the photo) and is sent by
itself when the network is back – the same punch with its own number, never a new one. One phone a person: the phone's own
number (ANDROID_ID) goes with every punch; another phone is refused by the server until the HR Admin releases the old one.
"This month": every day with what it counts as (Present, Half day, Absent …), the month's count; a day gone is tapped to
ask for it to be set right (IN / OUT, what happened – it counts when approved); "My requests"; for a person others report to:
"My team's requests" (approve → the HR office, or refuse with the reason) – `lib/screens/attend_reqs.dart`. `lib/core/attend.dart` (the rules), `lib/screens/attendance.dart`, the native
channel `rcl/attend` (MainActivity.kt). **Not verified:** a real phone (GPS, camera, Developer Options), an iPhone – there the
phone's number is the app's own (kept in its files) and a punch taken without a network always waits for the HR Admin.

**Version 3.102.0 (12-11-2026 – a post made higher in the app; asked: "tya patticha size wadhwata yeil … fkt android and ios app
sathi"):** a post the Super Admin made higher for the app in the Portal ("Fit to strip" → "Height in the app": `fit.app.r`, down to
9 : 16) is shown in that shape on Home; the others stay the strip; from one to the next the height changes smoothly. The Android
Gradle Plugin is 9.1.1 (the stable Flutter of 12-11-2026 no longer builds with 9.1.0 – the 3.101.0 release stopped there and was
never published).

**Version 3.101.0 (12-11-2026 – one strip, fitted; asked: "fkt strip madhe thewaychi … app sathi mobile screen nusar wegli size … fit
to strip … web and app nusar set hoil"):** the Advertise Corner on Home is one strip of a fixed shape (1080 × 316 – as wide as the
phone); a post sits in it as the Super Admin fitted it in the Portal (its step 9: `fit.app` – the part kept in view and the zoom);
not fitted = from its middle. Banner and "Full screen" are gone.

**Version 3.100.0 (11-11-2026 – the Advertise Corner, asked: "Rachana Media & Celebration Hub … he aple advertise corner asel"):**
Home shows the posts the Super Admin set in the Portal for this site (`lib/ui/advert.dart`; the Portal's `/api/ads` `live`): a Strip
or a Banner under the top of Home, one after the other, a swipe for the next; a video plays by itself, muted (the sound button), only
while Home is the tab seen and the app is in front; a "Full screen" post opens once (✕). No post = Home as before. A "Card" post
shows as a Banner in this version; the app's own Super Admin screen for the posts is not built yet (they are set on the Portal's web
page). The release keeps the build's symbol files (90 days) so a reported fault's lines can be read.

**Version 3.99.0 (11-11-2026 – the top stays, asked: "app made je top la asel te frzz kar scrool krtana tyache aat jail"):** the
steps of the Diesel and Log Book entry forms, the name and buttons of Entries (and of one page's list) and Reports stay at the top
while the page scrolls under them; Home's small green bar stays the whole time the site's picture is scrolled away; Me shows his
name in a small bar once its green part is gone. The look only – no action, check or access changed.

**Version 3.98.0 (11-11-2026 – the Pill tab bar, his pick from the pictures: "1 number kru pill type ch"):** the bottom bar is a
white floating pill – the chosen tab opens into a soft green pill with its name, the others are their pictures only – and the
gold + is its own round button on the right (`screens/shell.dart` `_Bar`; the notch bar of 3.97.0 and the ripple fill of 3.83.0 are
gone). The same tabs, taps and +. Tests: `test/design_test.dart`; the other tests reach a tab by its key (`tab-entries` …).

**Version 3.97.0 (11-11-2026 – the new look, his designs 1–10, 12, 13 approved with the pictures: "all designs approved aahet te
banwayla chalu kar"):** each module has **its own colour** – the band at the top of its screens and its tile on Home (Machinery
green, Log Book purple, Diesel red, Store amber, Engineering teal, Purchase blue; `ui/theme.dart` `Tone`, `ui/design.dart`
`moduleBar` / `toneBar`); **Store, Engineering, Purchase** premium – the band with the module's picture and the site · role, the
tabs as round chips (`ChipTabs`), the figures on white cards with their 3D picture, the recent GRN / issues as cards, "Add item"
only on the Item Master; **Home**: "Today's work · आज काय बाकी" (approvals, the Log Book entries pending – the Dashboard's
count, his Store work and the items below minimum, Purchase's lines to order, the RFIs waiting for the IE, entries on the phone,
vehicle alerts – the modules' own calls, after Home's own, at most every 2 minutes; under the tiles, so a tile never moves under
the finger when the figures come), a **red badge** on a module's tile, and past the site's picture a **small green bar** at the
top as he scrolls back up (gone while he scrolls down to read); the entry forms: **the steps** (Machinery → Meter → Litres → Save; Log Book:
Machinery → Reading → Work → Save) and the **machinery saved last** on this phone as chips; the Dashboard's dates in **one row**
(Today | Yesterday | This month | 📅 – the rest under 📅); a **coloured strip** on list cards by their state (Approvals, the Store's
requirements / POs / GRNs / issues, RFIs, hindrances, MB, RFQs, POs); **grey shapes** while a module answers (never a made-up
wait); **Site mode** (My settings – this phone): bigger letters, buttons and lines; the bottom bar as a **centre FAB** bar (a round
notch for the gold +, a gold line under the chosen tab). Look only – every call, check and answer as before. Tests:
`test/design_test.dart`. Dark mode (his design 11) comes in its own update.

**Version 3.96.0 (10-11-2026 – motion, his brief "Enterprise UI Animation & Micro-Interaction Upgrade"):** every question / Delete box
(`ask`, `askNote`, `askLines`, `askChanges` and the other 30 boxes) opens with a **Scale Pop** – from 72 % with a small overshoot – and
closes with a fade and scale-down (`ui/motion.dart` `popDialog`, the same builder, the same answer, a tap outside as before); every new
screen **zooms in / out** on Android (theme `pageTransitionsTheme`), the iPhone keeps its own slide and swipe back. The phone's "remove
animations" stops it all. Visual only – no request waits for a movement. Tests: `test/pop_box_test.dart`.

**Version 3.95.0 (10-11-2026 – Purchase Phase 2 and Engineering 2B; with rcl-purchase step 3, rcl-store step 10, rcl-engineering
step 4):** **Purchase Orders** (`screens/purchase_work.dart`: an approved CS lists its POs – one a supplier × site – "Make PO": date,
delivery by, payment terms, the site's shipping address and contact, terms, remark, a GST % the supplier did not give typed here; the PO
– approved with the CS (G-6) – goes at once to the site's Store (D-2); the PO: what came at the site, the balance, each GRN and its check
with the PO, Share on WhatsApp, Send again, Cancel (before any GRN, with why); the list by state). **The Store** (`store_work.dart`): a
PO of the Purchase Department shows "From Purchase – PO-0001" and is read-only at the site (no Change / Cancel / Delete / Close /
Approve). **Measurement Book** (`screens/engineering.dart`, the Engineering Admin / Super Admin): MB pages (by status), a new page –
work, layer, side, the days of the reports → the stretches reported done and not measured, each quantity worked out (length × width ×
thickness), a width / thickness corrected with a remark, a stretch not approved by the IE left out (the Super Admin may, with a reason)
→ "Save as Measured"; a page: Check-measured (another Admin / the Super Admin – never one's own) or Send back (why), Change / Correct;
the abstract for the RA bill (up to the previous period, this period, cumulative). The printed PO / MB page stay on the web.

**Version 3.94.0 (09-11-2026 – Purchase Phase 1; with rcl-purchase's step 2 and the Store's `api/purinbox.js`):** **Purchase** –
its work in the app (`screens/purchase_work.dart`, Home → Purchase, the cards under the Dashboard): **Inbox – to order** (the approved
requirement lines of his sites still to order, from each site's Store; a line already in an enquiry shown with it; tick → "Make
enquiry"), **Enquiries (RFQ)** (status chips; the enquiry – lines, the suppliers asked, "Share on WhatsApp", "Mark as sent", "Change",
"Cancel enquiry" with why; the form – date, need-by, remark, each line's quantity, at least 2 suppliers), **Quotations** (each
supplier's rate, discount %, GST %, delivery days a line; freight, loading, terms, valid till; the net, the amount and the total
without GST as typed; the earlier versions), **Comparative Statement** (WITHOUT GST, L1 marked, each line given to its supplier by a
tap, "Why not L1", fewer than 2 quotations – why; who approves it by the amount; Save / Send for approval / Approve / Send back /
Reject; the decisions), **Waiting for my approval** (Purchase Admin / Super Admin), **Suppliers** (add / change; Block with why /
Approve again – the Admin) and the **CS approval limit** (the Super Admin). The same actions, checks and access as the web
(`api.pur` – Purchase's own sign-in by a Portal ticket, kept, a new one when it has ended). The printed enquiry and CS stay on the web.

**Version 3.93.0 (09-11-2026 – Engineering 2A; with rcl-engineering's step 3):** **Engineering** – its own screens for the first time
(`screens/engineering.dart`, Home → Engineering, when the site has the module): **RFI** (the waiting ones / approved / rejected / all;
"Ask RFI" – day, work, layer, side, chainage from–to or a quantity, note; the Engineering Admin / Super Admin records "IE's answer";
the person who asked or the Admin changes or cancels a waiting one), **Hindrances** (the last 90 days: how many, still on, days; each
with its stretch, side, works, letter; "Add hindrance"; the person who added it or the Admin changes / ends it) and **PPC** (the Admin
and the Super Admin: this month / last month – the site's PPC, week by week, person by person, the reasons for the work left). The
same actions as the web page (`api.eng` with the Portal's ticket for 'engineering'). My work, the dashboard and the strip chart stay
on the web.

**Version 3.92.0 (09-11-2026 – calls between sites, Face ID; with Mechanical update-217, no SQL):** **Calls with anyone of any site**
(`core/rtc.dart`, `screens/call.dart`): the Call list has this site's people as before and the people of the other sites ("Kiran (18B)",
`RtcUser.far`) – shown while they are at the app (or picked); a call's notification from a server where calls go between sites (`x`)
is answered where the app is – it no longer opens the caller's site (`core/push.dart pushAnySite`, `push_fcm.dart`). **The app lock in
the phone's own words** (`core/applock.dart lockHow / lockButton`, `LockGate.kind` – local_auth's getAvailableBiometrics): an iPhone with
Face ID says "Use Face ID or the iPhone's passcode." and "Unlock with Face ID" (Touch ID likewise); an Android phone says face,
fingerprint or both; "The phone could not open its lock" instead of "… the fingerprint"; an iPhone with no passcode is told where to
set one. What opens the app is the phone's own lock, as before.

**Version 3.91.0 (09-11-2026 – the HO features, part 2; with Mechanical update-216 and its database step 1zm):** **Vehicle Booking**
(`screens/vehicle_booking.dart`): a person with the page asks for a vehicle (from / until, places, purpose, people, the vehicle he wants);
those given "Vehicle Booking – approve" see every booking and give it with the vehicle and its driver, or say no with why; cancelled by
the person who asked (or one who approves) before it is over; messages from the server. **Vehicle Expenses**
(`screens/vehicle_expenses.dart`): toll / parking … typed, or the bank's **FASTag statement** (PDF, photo, Excel / CSV – its rows sent as
text) read by the AI, each line on the vehicle of its number, seen first, the ticked lines saved (never twice); each vehicle's total.
Both under Entries → Machinery (and as a start page). A site whose step 1zm is not run yet: the screens say so.

**Version 3.90.0 (08-11-2026 – the HO features, step C; with Mechanical update-215):** a fill at a site on fuel cards (HO) has a
**Pump bill** photo too (`core/photo.dart` 'bill', the Diesel Issue form – not at a site with stock; kept and shown as the other photos).
The **Maintenance Log Book** lists the machinery's **Tyres & batteries** (`core/report_defs.dart` kMaintLog – the server's maintLog
`tyres`): every bill line (or Store issue) that names a tyre or a battery, not a repair of one – when, which, what was paid, the reading
then, how far it has run since and how long ago. Nothing new to fill in.

**Version 3.89.0 (08-11-2026 – the HO features, step B; with Mechanical update-214):** the **Driver-wise Report** (Reports → Machinery;
`core/report_defs.dart` 'driver' – the server's rptDriver): each driver's days, KM / Hrs / trips (Log Book), fills and litres (a site on
fuel cards: their ₹), and machinery by machinery his average against the standard; "(no driver written)" at the end. The **Machinery Cost
Sheet** has **Maintenance (₹)** – its bills + the RCL Store's outward (an issue on debit not counted) – in the net cost and the ₹ / KM; at a
site on fuel cards the fuel cost is what its fills cost. Excel and PDF as every report.

**Version 3.88.0 (08-11-2026 – the HO features "ek sath … ho sathi pn ani other site sathi pn", step A; with Mechanical update-213):**
**vehicle alerts** at every site (`core/veh_alerts.dart`, `screens/veh_alerts.dart`): the server's getVehAlerts – papers expired / due
within 30 days, the service (Asset Master → **Service every** KM / Hrs / months, `screens/machine_form.dart`; from the last maintenance
bill marked Service), more diesel than the standard this month, a fuel card below its **Alert below ₹** (`screens/fuel_cards.dart`).
Shown in the bell ("Vehicle alerts", counted on its badge), as a line at the top of the Dashboard (a tap: the list), under each of HO's
cars in My Fleet and on a car's Vehicle Details; a low card red on Home and in Fuel Cards. Each part only for a person who may see it
(the server). The morning message (once a day after 08:00, to the site's Admins and the Super Admin) comes from the server.

**Version 3.87.0 (08-11-2026 – "RCL ERP – Premium Mobile App Redesign" Parts 1–3, with his picture; his answers: the new Home only
at HO, the app first; no server change, no SQL):** a site on fuel cards (HO) has its **own Home** (`screens/home.dart`, `screens/ho_fleet.dart`):
no site picture (a clean header – RCL ERP, greeting and name, Search, the bell, the AI, the site and Scan), the fuel cards' balance, then
**My Fleet** – each car its **photo alone** (the same photos the Super Admin / Admin set on the web or the Portal – read with
getCardDash of this month, Dashboard access; nothing is written on a photo), its **number under the photo**, make, model, kind, fuel,
**KM now**, Active / Inactive; chips **All / each kind**; a **list** (as his picture) or a **grid of two**. No tiles, no Modules grid
(the modules stay in ≡), no Today's Activity at HO (nothing of them is read there). A car opens **Vehicle Details**
(`screens/car_detail.dart`): the photo with nothing on it (Add / Change photo, Remove under it), the number, make · model, status; Fuel,
KM now, Engine Hrs (a machinery on hours) or its kind, its site; **Overview** – this month's fuel, running KM, average and ₹; **Quick
Actions** – Diesel Issue, Log Book entry, Maintenance (each form opens with **this car already chosen**; each only for a person who may
make it), **Vehicle History** (fills, Log Book days, bills – one list, the newest first; All / one kind; this month, 3 or 12 months);
Key Information; Recent Activity; then Fuel / Log Book / Maintenance as 3.86.0. The Dashboard's gallery: nothing written on a photo
either (its fuel, Inactive and "Add photo" under it). VTR, 18B and every site not on fuel cards: Home exactly as before.

**Version 3.86.0 (08-11-2026 – "HEAD OFFICE VEHICLE GALLERY & INTERACTIVE VEHICLE MANAGEMENT … Android App – Vehicle Gallery, Details
Screen and Camera Photo Upload"; his answers: the Super Admin sets / changes a car's photo from the Portal by its number, the Admin and
the Super Admin from HO too, a preview first; with Mechanical update-212):** a site on fuel cards (HO), Dashboard → Fuel cards & cars:
the cars as a **gallery** with their photos (2 a row on a phone, more on a tablet) – search by a part of the number, the make or the
model; **Gallery / List** (the list as before); a car opens its **details** (`screens/car_detail.dart`): its photo over the top, number,
make · model, fuel, kind, status, KM now; fuel filled, expense, average, by card / cash, fills; its fills, Log Book days and maintenance
bills of the dates (each only for a person who may see them – getCarDetail). The Admin / Super Admin: **Add / Change photo** – the
camera or the gallery (a computer: a file), turned upright and made a JPG of at most 1600 px (and 480 px) on the phone, shown first,
sent by "Save photo" (carPhotoSet); **Remove** asks first (carPhotoRemove; its file stays). The photos' links last 15 minutes: the
phone asks for new ones by itself when they end or a picture does not open, and keeps each picture by its own mark – the same photo
is never downloaded twice (`core/car_photos.dart`).

**Version 3.84.0 (04-11-2026 – "app madhech share application asa option de user jewa he dabel to other la whats app aso ki link madhe
to share ku shakel dusryala latest version app che … nantr dusra login krel"; his answers: in the ≡ menu, a download page at our address;
with Mechanical update-210):** Home's ≡ → **Share app** – the phone's own share (WhatsApp, a message …) with the link of the app's page
`<main address>/app` (always the latest version, the steps to install, then sign in) and one line in मराठी / English / हिंदी; a phone or
computer that cannot share: the link is copied, said (`core/app_share.dart`; the picture `outbox_tray` – Fluent Emoji, MIT).

**Version 3.83.0 (03-11-2026 – "app madhe aplela tab bar cha ui change kraycha … ripple fill … menu web plus app madhe push back … notification
gooey drop madhe"; the preview he OK'd; with Mechanical update-209):** **Ripple fill** – the tapped tab of the bar fills from its centre,
the one before fades (`screens/shell.dart`); **push back** – Home's ≡ / View All: the whole screen (page + bar) shrinks back and moves to
the right, the menu behind it (light, as before); a tap on the page, a swipe to the left, Back or a row closes it; a swipe from Home's left
edge opens it (`ui/push_back.dart`); **gooey drop** – every short message of the app (toast, the call's notices, the phone-lock warning)
is at the top: a drop falls, melts and spreads into it; colours and times as before; only its action (Help …) catches a tap
(`ui/goo_toast.dart`). Tests: `test/motion_test.dart` (+ pictures m1–m4).

**Version 3.82.0 (03-11-2026 – "jya diwshi diesel ghetley but tya day chi entry nahi mhanun dakhwat nahi tr as nko diesel ghetley ani
kam nasel tr te entry disayla hawi kam nasel tr 0 0 sagle rahu de all format sathi"; with Mechanical update-207):** in the Log Book print
(every format) a day with diesel and no Log Book entry is a row of its own in its date's place – its diesel and the reading at it, no work
("No Log Book entry – diesel issued"); the days, hours, trips and amounts still count the entries only (`lb_print.dart`; the fixture
`lbprint/web_sheets.json` made again by the web's own print, new case "diesel_days_207").

**Version 3.81.0 (03-11-2026 – "mala pratek format madhe diesel issue haw aahe ok jr tya gadila dilech nasel tr nko deu but dile aahe
tr haw aahe ani diesel diley reading nahi tr reading blank thew … sagle format la aple he lagu"; with Mechanical update-206, its second
part):** every Log Book format shows the diesel given – Format F, G (time sheets) and I (water tanker) get "Diesel qty" and "Reading
at diesel" when the machinery had diesel in the dates (none – not shown), Format H its reading the same way; a fill without a reading –
blank; Format I – an entry's diesel on its first trip only (`lb_print.dart`; the fixture `lbprint/web_sheets.json` made again by the
web's own print, new case "fill_fgi_206").

**Version 3.80.0 (03-11-2026 – "jith diesel issue diesel tith jr tya machine chi reading dilei asel tr ti dislich pahije"; with
Mechanical update-206):** the Log Book print (and a bill's Log Book) shows the reading given at every diesel fill – KM, Hrs or both,
whatever the fill has (not only the reading of the machinery's unit), each fill of the day, and with a fill on a day without an entry;
Format B and E with the refilling reading, Format H when a fill has one (`lb_print.dart`; the fixture `lbprint/web_sheets.json` made
again by the web's own code, with the case "fill_reads_206").

**Version 3.79.0 (03-11-2026 – after 3.78.0, the tank check – "mala vehicle compliance madhe pratek vehicle ch document upload krta yaw asa haway rc book pn ok ani
tya gadich tax invoice pn ok ani ha je kahi renewal hote te renewal wise asaw mhanje maghche document pn mala bghta yeil"; with
Mechanical update-205):** Vehicle Compliance – **📎 Documents** of each machinery (`compliance_docs.dart`): its RC Book and Tax Invoice
(the invoice of buying it – each one added is kept, the earlier ones stay) and each paper with every renewal of the history and ITS
files; each file Open / Print / Download; "+ Add …" (Edit). A renewal takes its PDF / photos after the dates (optional – Done with none
saves the date only). The history's 📎. Server: `getCmpFiles`, `cmpDoc`, `cmpFiles` (step 1zl in each site's Supabase).

**Version 3.78.0 (02-11-2026 – made as 3.76.0, its code notes say so – "jya gadyana diesel dile jatey tya pratek gadich tank check compulsory karaych aahe every 7 days …
super admin la access de …"; "ratri 12 nantr next day chalu hotoy ata 12 nko tr sakali 6 am nantr next day chalu hoil … portal madhun
site wise change kru shakel"; with Mechanical update-203):** Diesel Issue – a tank check due with the fill (Mechanical's `tankDue`: the
Super Admin's rule, counted from the last check) shows its box (the diesel found before filling, a reason when it differs); the fill is
not saved without it and goes with it (`tc`); "Multiple entries" – in the first row of the machinery. Super Admin → Sites → a site →
**Day & tank check**: the hour the site's day starts (06:00 unless set – the app's "today" comes from Mechanical) and the tank check
every N days for Own / Rental / Hired and machinery-wise (add / change / delete) – the Portal's `siteRulesGet` / `siteRulesSave`.
**Version 3.77.0 (03-11-2026 – "je party tax invoice ahe tya war debit amount nko dakhau tith direct ji abstract warti Net Work Done
Amount ji amount asel debit nantr chi tich tax invoice part dakhwel … ajun ek delet kelel bill eth nko show karu seprate thew month
wise"; with Mechanical update-204):** a bill made from now on (`txD`) – its Tax Invoice is of the Net Work Done Amount (D): no
deduction on it, the other deduction (C) taken off the vehicles in proportion (`txShares`, the web's; the fixture `web_round.json`
made again by the web's own code). RCL Drive: a deleted bill is not in Saved Bills but in its own tab, **Deleted Bills**, month by
month. (3.76.0 – the tank check – is its own piece of work.)

**Version 3.75.0 (02-11-2026 – "apan je bill banwato te point madhe yet … amount mala decimal madhe nko aahe round off amount hawwet
… ha bill madhe 2 sign wadhwayche aahet fkt abstract warti … verify by ho account ani checked by ho account"; with Mechanical
update-202):** a bill made from now on is in WHOLE RUPEES (`b['round']`) – every line, the diesel debit of each machinery, the other
deduction, GST and TDS rounded (below 50 paise down, 50 paise and above up: `r0`), so the totals add up; the Abstract, Tax Invoice,
Debit Note, the bill list and the bill's Log Book sheet (the bill's own amounts – `lbFig`) show rupees without paise. The Abstract:
"Checked By – Billing Dept" no more; under the General Manager the HEAD OFFICE – Checked By, then Verified By (HO Accounts). A bill made
before keeps its figures and papers (the tests of those bills: `round: false`); `test/round_test.dart` against the web's own code
(`test/fixtures/bill/web_round.json`).

**Version 3.74.0 (02-11-2026 – "jewa mi voice typing krtoy … mi bolalo Arihant City tr apla system tyala Aaryan City tr kadhi Aryna
Nagar as karte"; his choice: the site's word list; with Mechanical update-201):** voice typing writes the site's own words – what the
phone's speech wrote is put right with the names of Asset Master, Vendor Master, the places and works of the Log Book and the Super
Admin's words (`getVoiceWords`; `lib/core/sitewords.dart` = the web's same engine, checked against it: `test/fixtures/voice/`); of
the speech's guesses (up to 5) the one of the site is taken; a spoken word corrected by hand right after is learned for the site
(`saveVoiceFix`) – only when it sounds like what was heard. Rules of this site (Super Admin): the words and the corrections learned
(`saveVoiceWords`).

**Version 3.73.1 (02-11-2026 – "01-11-26 ch opening bagh as ka ale"; with Mechanical update-200):** Edit Log Book – after a tank
check the tank starts again from the diesel found (the server's `checks`), as the server saves it; the Log Book entry takes its
opening from the server (a tank check after the entry before: the diesel found).

**Version 3.73.0 (02-11-2026 – "ethun pudhe je kahi asel agodr testing hoil … mi kahi user la testing sathi deu shakel nantr … other la
pn app web stable deu shakel … je cuurent chalu aahe te bighdnar nahi"; "jewa stable war jaych asel tewa mala version wise button de je
dable ki auto app updet push hoil stable war web updet hoil"; with the Portal's step 7):** the **beta channel**. A **tester** (ticked
by the Super Admin in the Portal – its `me` says `user.tester`) takes the newest version with an app in it, a **beta** one (a GitHub
pre-release) included (`checkUpdate(beta:)`, `newestOf`), and his phone also listens to `rcl-app-update-beta`; the Portal gives him the
modules' beta links, so the app works with the beta servers (on the live data). Everybody else: the stable version (`releases/latest`),
as before. A label printed by a tester carries the live address (`labelBase`). The versions: `beta.yml` (the Portal's "New beta
version": the web modules' beta commits, the app when it changed, what is new from `WHATS_NEW.txt`, the testers told), `tell.yml` (the
Portal's "Give to everybody": every phone told), `tool/next_build.sh` (every build number above all the releases – `release.yml` too).

**Version 3.72.2 (02-11-2026 – "month end la … bill close karte weli tank check mandatory … jitki kami ti debit … tank capacity
mandatory"; with Mechanical update-199):** Machinery Billing – from the bill of 31-10-2026 on the **month-end tank check** decides the
diesel debit, as the web: opening (found at the check of the day before) + company diesel − the standard of the work = what should be
in the tank; above the Tank Capacity debited; a **Tank check** box on the bill for each machinery that needs one (Save / Change –
`saveBillTankCheck`; without it the bill is not submitted); found less → the shortage debited, more → nothing; a final bill debits
all of it. The Abstract, the Debit Note and the Log Book (the daily opening / closing from the opening, the tank check under it) say
so (`tankMonthEnd`, `tcText`, `billTc`). Tank Check: a machinery without its Tank Capacity says so (the server refuses the check).

**Version 3.72.1 (02-11-2026 – "tank capacity takli ani save krtoy tr nothing change as yetey"; with Mechanical update-197):** an edit
of a machinery compares every box of the form – Tank Capacity, Engine / Chassis Number, Engine Make and the papers (Tax, PUC, Permit,
Fitness, Insurance) were left out, so a change of only them said "Nothing changed." and was not saved (`kMasterDiff`, `masterChanges`).

**Version 3.72.0 (30-10-2026 – "supabase ani vercel madhe purchase department banau sagle site cha data tyatach asel … ani aata jas
aahe ekach link warti sagle kahi"; with the new rcl-purchase and Mechanical update-194):** **Purchase** on Home (and in the side
menu and the search) for whoever has Purchase on the site in the Portal: its own sign-in (a Portal ticket for `purchase`,
`api.purOpen`) and its **Dashboard** as the web's – the Purchase Department, his sites with Purchase (the one open now marked) and
his role (Purchase Admin / User, Super Admin). Nothing is saved from it. No Purchase on the site: no tile.

**Version 3.71.0 (29-10-2026 – "pratek kamamadhe … verification … approval … head office … super admin swatache portel madhun krel";
"pratek task approval nantr HO la nahi janar – konte jail konte nahi jail te super admin tharau shakel"; "500 MT cement … 100 MT …
PO balance … HO la full PO … site la balance"; with rcl-store's step 9 and the Portal's step 6):** the Store's **workflow** as the web's:
a requirement, a PO, a GRN and an issue / return first **verified** (one of the people given "Verifies …", never his own), then
**approved** ("Approves …"; the requirement's levels, the PO's approvers as before) – Verify / Approve / Send back (why) on each page,
"Waiting for you" above the GRN and Issue lists (`wfMine`, `wfDecide`), what waits for him on the Work tab and the Dashboard; a **PO's
balance** (ordered · came · balance on each line, the days it is open, its GRNs) and its **Details** screen (`PoDetailScreen`,
`poGrns`: each line's quantity and value, every GRN checked with the PO); a **bill checked with its PO** (rate after the Disc. %, GST %,
more than the PO still had, an item not on the PO – in the GRN form "PO Rate … · bill …" and "The bill is not as per the PO" before the
save; on the GRN, its print and at HO); **Head Office** on the Purchase page: the bills and the issues & returns the sites send
(`hoInbox`, ✓ Checked – `hoCheck`); a site that **buys itself** (Portal → Workflow: its requirements not to HO) – its Store Admin's "To
order" on the site's Purchase Orders; **Super Admin → Workflow** (a new tab): for each work of a site who verifies and who approves it,
and once approved Head Office Yes / No (`rulesSave`); the Store pages "Verifies … / Approves GRN / issues & returns". Tests:
`store_work_test`, `screens_test` (the Store's workflow, Super Admin – Workflow). Before the Store's step 9 at a site: the PO, GRN and
issue as before (no verification); an older Store server: as before.

**Version 3.70.0 (29-10-2026 – "indent number … RCL … VTR … financial year … mechanical / material purchase … 0001"; "site option
ahe portal madhe tithech site address and contact"; "vehicle che maintanace log book … attach"; "ekda banwaleli requirement edit delet
krta yeil … po banli aahe … adhi po delet"; with rcl-store's step 8 and the Portal's step 5):** a requirement is named by its **Indent No.**
(RCL/VTR/2026-27/M/0001 – `reqRef`, everywhere: the list, its form, photos, purchase, the PO's lines); **Change** and **Delete** as the
server says (`edit`, `del` – also after its approval: it waits for its approval again; never while a PO has it – "In PO 1"); the
requirement's **contact** (Contact name / number – the site's from the Portal to start with, changed in the form; on the print); a
machinery's **maintenance log book** – in the form "Attach the maintenance log book of … – written up to …" (ticked by itself), its own
screen (`ReqLogbookScreen`: Update / Take it out / Attach), printed after the photos as the Store draws it (`reqLogbookHtml`); a photo
**taken out** one by one (`reqPhotoDel`); a PO with nothing come **deleted** (`poDelete`); Super Admin → Sites: the site's **address,
contact name and number**. Tests: `store_papers_test`, `screens_test` (step 8, the site's contact). Before the Store's step 8 at a site:
as before (`edit` not sent – the rule of before).

**Version 3.69.0 (29-10-2026 – his "REQUIREMENT OF FOUNDATION BOLT": "requirement format ha fix kar format fkt logo dilay to pn fix kr";
his answer: as the PDF, the company's and the site's address kept; with rcl-store's):** **the Purchase Requisition Form as his paper** –
the Rachana logo | the company's name (its address under it) and "Purchase Requisition Form"; Project Name · Sub Project NA, Indent No. ·
Date, the Site Address; Sr No · Item Code · Item Description · Item Specification (line by line) · Unit · Quantity · Required Date;
"Remark:Require For :" what it is for, then its remark; Prepared By · Checked By · Approved By; one border round the page
(`reqPaperHtml` – the web's `reqPrint` word for word). No e-mail / CIN / GST / PAN rows on it any more (not on his paper).

**Version 3.68.0 (29-10-2026 – "supabase 2 second cha vishay … ERP mothi hotey … saving mahtwachi aahe but data real time disne user
laa he pn mahtwach aahe … niyojan tu kar"; with rcl-store's live):** **the Store's lists show another person's save by themselves** –
Requirements, Purchase (every site), Purchase Orders, Inward (GRN), Issue & Return and the Store's Dashboard figures (`StoreLive` in
`store_work.dart`): each asks only "what changed at this site?" (the Store's `live` – about 40 bytes; its server reads the database once in
2 s for every page of the site) every 2 s while the phone is used, every 15 s after 5 quiet minutes, nothing while another screen or a
sheet is over it or the app is in the background, and reads its list again only when something changed. Mechanical's screens: as
before (the heartbeat of 3.36.0).

**Version 3.67.0 (29-10-2026 – "jithe jithe type krun entry hotat ata prynt app madhe kuth hi ani new kahi yenar asel … tithe voice
mick banaw user apla voice madhe bolel … text madhe add krel … hindi english marathi"; his answers: the app and the website, words and
numbers):** **🎙 in every box of the app** (`ui/voice_box.dart`, over every screen from `main.dart` – a box added later has it by
itself): while a box where an entry is typed is in use and the keyboard is up (not a password, not a box only shown) a 🎙 sits above the
keyboard on the right. Pressed, the phone's own speech recognition (`core/voice.dart`) listens in **मराठी / हिंदी / English** (chips while
it listens; the one chosen is kept on the phone, else the app's language). What was said goes in **as if typed** (the box's own rules and
its screen's reaction): a number box gets the **number** – "साडे तीन हजार" → 3500, "बारा पॉइंट पाच" → 12.5, "डेढ़ सौ" → 150, "twenty
five" → 25 (`core/numwords.dart`, the same rules and cases as the web's `voice.js`); a phone box the digits said; a text box the words at
the cursor. Not verified on a real phone yet (the build's tests use their own listening).

**Version 3.66.0 (29-10-2026 – "requirement madhe attachment cha option add karaycha aahe attachment madhe material photo … multiple photos
… app madhun photo kadhla tri laptop web madhe yeil"; his answers: the whole requirement, many photos, in the print too; with rcl-store
step 7):** a requirement's **Photos of the material** – up to 10, from the camera or the gallery (no PDF), made ready as a Log Book photo
(upright, at most 1600 px, a JPEG of a few hundred KB) and sent to the Store when the requirement is saved (`reqPhotoUp`, then `reqSave`
with their list – each new one with the Store's proof). **Photos (n)** on a requirement: seen big; **Add photos** – who made it or the
Store Admin, while it waits or is approved (`reqPhotoAdd`: a requirement made on the laptop, its photos taken here – the laptop shows
them). In a Change (nobody approved it yet) a photo is taken out with ×. Its **print** has the photos on the pages after the form (who
added each, its day). HO Purchase sees an approved requirement's photos (another site's too). The same photos as the web's (the site's
file store). Before step 7 at a site: no photo box (as before).

**Version 3.65.0 (29-10-2026 – "requirement jewa mi banwato print gheto n ji print yetey tya war rachana address nahi site address nahiye ani
rachana logo nahiye"; with rcl-store):** the Purchase Requisition Form's heading as the PO's – the logo, the company's name and address
(Portal → Companies), Email ID / Contact / CIN / Web (Store Settings → Papers), GST / PAN – and a **Site Address** line (Papers → Site
Address, a new box there; else the Shipping Address).

**Version 3.64.0 (29-10-2026 – "pratek kam madhe edit no access view ani admin ha acess haway … diesle inward issue transfer madhe je back
dated entry karnar aahet tyanche sathi"; his answers: every page with a date; Admin = only that page's entries of an earlier day; with
Mechanical update-189 and the Portal):** a page with a date (Diesel Inward / Issue / Transfer, Log Book – its tank check too –, Breakdown,
Maintenance, Fuel Cards) has a 4th access **Admin** – Edit, and that page's entries of an earlier day. The date pickers of such a page
start any day for him (`Session.entryFirst(page:)` – `pageAdmin` from Mechanical's user, changed live by the sync); another page as a
user. Administration → Users & Access and the Super Admin's Pages (Mechanical) offer Admin on a page the server marks `dateAdmin`.

**Version 3.63.0 (29-10-2026 – his GRN picture: "iteam code ani name weg wegle de … bill madh discount pn kadhi kdhi dettat mg to kadhi
basic war asu shakto tr kadhi gst war … material ch shortage pn yet re mhanje po qty ste 10 ania ahe 5"; with the Store's step 6, rcl-store
#21):** a Store paper's line shows **Item Code** apart from the name (every form). **A GRN's discount** on a line ("Disc. (% or ₹)", on
**Basic** or **After GST**) and on the **whole bill** (the same choice) – the money as the Store's server works it out (`grnMoney` – its
`checkGrn`; the unit test has its own figures): each line's Basic, Disc., Taxable, GST, Gross; the bill's Basic · Discount (the bill's) ·
Taxable · GST · TCS · Gross. A PO line's Disc. % comes with it. **Against a PO** each line says PO Qty · Received before · Shortage after
this GRN (`poOpen` – a GRN being changed: its own PO, what came before it). Without step 6 the discount is not offered (a note). The GRN's
card and paper: the code, the discount and the net rate (the stock's), the bill's discount.

**Version 3.62.1 (29-10-2026 – urgent: "ek user aahe jo diesel issue krtoy app madhun tyan entry tyach phone warun keli ki save
zaleli disat nahi … tyachi id mi mazya phone madhe gheun ek entry keli tr lage entry diste"):** a half-filled entry brought back
(Diesel Issue / Inward / Transfer, Log Book – 3.31.0) brings back its date and shift **only when it was typed today**; one kept from an
earlier day comes back with today's date. Before, the old day came back unseen and every entry of that form was saved on that old day –
not in today's list (on another phone, without that half-filled entry, the same person's entries showed). **Then (asked: "admin ani super
admin fkt back dated entry kru shakto baki konich nahi … jo entry user karayla jail tyala auto aajchi date select aasel tyala date change
krta yenar nahi … modual wise"; the Log Book "kal + aaj"; with Mechanical update-187):** a user who is not the site's Admin dates an
entry only today – the Log Book (and its water tanker trips) also yesterday: the date pickers of Diesel Issue / Inward / Transfer, the
many-entries screens, Tank check, the Maintenance bill and a fuel card's payment start at that day (`Session.entryFirst`); a half-filled
entry of a day he may not use comes back with today. The Admin and the Super Admin any day, as before; the server refuses any other day
(update-187). Rules of the site: the label says the fixed rule ("0" – the Log Book too only today). **The Store** (its own rule, rcl-store
#19): a Store User's requirement, PO, GRN, issue and return dates start today (`StoreKit.entryFirst`; the Super Admin from his Portal ticket
– `superAdmin`); a requirement / PO he changes keeps its own date. Engineering has no screens in the app yet (its rule is on its server).
**With Mechanical update-188 (his answers: a Maintenance bill's and a card payment's date "फक्त आजची तारीख"):** "Read the bill (AI)" of a
user puts the bill's date only when it is today's (the Admin's: the bill's own date); the app left open past midnight moves "today" on
with the live sync (`Session.liveTick` – the server's `today`), so a user's dates follow the new day.
Not verified: his phone itself.

**Version 3.62.0 (29-10-2026 – the Store's step 5 as the app's own screens: "he amche company che format ahet mala je po bantil
requiremet bantil te same ya format amddhe hawet" … "PO approve karaychi payri kara"; with the Store's PR #18 and the Portal's PR #26;
needs the Store's database step 5 at a site for the PO's own fields and its approval; on 3.61.0; not released yet):** **A PO in his
Diesel PO's format:** each line its **Disc. %** and **HSN** (the item's HSN filled in; the line's amount less its Disc. %, as the web's
`lineMoney`); **Credit Period (days)**, **Site Contact**, **Shipping Address**, **Total Freight Charges**, **Total Load / Unload Amount**
and **Terms And Conditions (one a line)** – a new PO starts with the site's Site Contact, Shipping Address and Terms; the total with the
freight and load / unload; "– it waits for its approval." A site without step 5: those fields are not asked and it says so. **Its
approval:** "Waiting approval – who", "Rejected – why – who", "Approved by …" on each PO; **Approve** / **Reject** (why is needed) for one
the Super Admin gave "Approves purchase orders" (`poDecide`, never his own). **Print** – the PO in his format (`poGet` → `poPaperHtml`,
`lib/core/store_papers.dart`: the heading with e-mail, contact, CIN, web, GST, PAN; Supplier Details from the Vendor Master; PO Details;
the columns; Total Disc. / Gross / GST / Freight / Load / Unload / TOTAL AMOUNT; Amount in word; the terms; Prepared By / Approved By)
and a requirement's **Purchase Requisition Form** (`reqPaperHtml`: Indent No., Checked By the levels before the last, Approved By the
last) – the logo as the web's (the company's own, else the Rachana logo, else its name). **Opening stock & Numbers → Papers – Purchase
Order and Requirement** (the Store Admin, `papersSave`): Numbers start with (RCL/VTR → RCL/VTR/PO/2026/0001), Email ID, Contact, CIN No,
Web, a new PO's Site Contact, Shipping Address and Terms. **Super Admin:** "Approves purchase orders" (None / Yes) among a person's Store
pages, with the Portal's note. Words in English, मराठी, हिंदी. Not verified: a real phone's printing of the new papers, iPhone.

**Version 3.61.0 (29-10-2026 – "mala mazya app madhe ai khup powerfull banwaych aahe user live bolu shakel sadhya ai thinking krte te
tyan nahi kel pahiej … ai la swatachi memory asel chat history asel … live jas 2 person kas boltat tas bolu pn shaktil fast response
currect answer … fkt aik site wise asel"; with Mechanical update-186 – it needs update-186 live: without it the answer comes in one piece,
as before; not released yet):** **The answer word by word:** each step of a question is asked at Mechanical's new `/api/ai` (its lines
of JSON read as they come, no further than the last one – `Api.aiStream`); the words appear in the bubble as they are written (no
"Thinking…", at most ~15 pictures a second); a step that asks for look-ups drops what it wrote before them; the Admin's chip adds "first
words N s". The way back is the answer in one piece (`getAiReply`), as the web: AI_NO_STREAM (Gemini, an older server – for the rest of
the chat), a stream cut after words (`cut` – asked once more), a line lost, no connection; the service's own answer (busy before a word,
no credit, a key) is said, not asked twice. **Talk:** each finished sentence is said while the rest is still written (the web's
`AI_SQ` / `aiSayFeed` – proven against its own code: `web_say186.json`; . ! ? । before a space or a new line, a number's point no end,
a page button not said, ~650 characters then "The rest is on the screen."), then it listens again by itself; **🎙 (or a tap on
"Speaking…") while it speaks stops it and listens at once** – during a question still being answered nothing more of it is said; Stop
ends the talk; a question typed during a talk is said too and the talk then listens again; New chat / a chat opened again cut the speech
and the talk goes on. **Its own memory:** "remember …" / "forget …" are the server's look-ups (`aiLookup` – "Memory – kept", "Memory –
taken out"); a note it just kept is shown under the answer – "Kept in memory: …" with **Take it out** (`aiMemoryDel`); **Memory** (top of
the assistant) lists his notes, × takes one out. **His chats:** kept after every answer (`aiChatSave`: his questions, the answers as
plain words, "Looked up" – not the screen's own notes); **History** lists them (`aiChats`, newest first, title, date-time, n questions);
one opens again (`aiChatGet`) and goes on as the same chat ("Opened from History (…) – ask on; the figures are looked up again."). Only
his, only this site; a site without step 1zk says what to run. The web's help and words again (`web_help.json`, `web_mr` / `web_hi`).
Not verified: a real phone (its voice, how quickly it hears), iPhone, the words coming one by one through the live Vercel.

**Version 3.59.0 (28-10-2026 – "auto gst ka add krt aahet kuthe 6 kuth 2.5 tr kuthe 14 as nko … old import tyat tr ajibat karu nko as it
is rahude … kadhi kadhi ai service slow asa pn error ywto … konte vichle / asset ch maintanace log book add aahe kadhi prynt updeted aahe
… show dable ki distey but prt hide pn krta yaw … vendor name tr tith company name … owner name … vendor che attachment … adhar pan gst
… udyam bank details … print or download … asset master madhe papers fkt own"; with Mechanical update-183, update-184 and update-185, the
Store's store-ask and Engineering's eng-ask; on top of 3.58.0; not released yet):** **The old log book as it is:** its import keeps each line's **GST ₹ as in the file** (`gstAmt` – no GST %
made from it, no "odd GST %" to look at; proven against the web's own code again: `maint_logbook.json`, `maint_heads.json`); a bill of
the old log book keeps it in the bill's form ("GST ₹ as in the old log book – a GST % typed takes its place") and in a line's Edit ("GST
₹ (as in the old log book)"); the log book shows **"GST Amount"** (no CGST / SGST % columns for it). **The AI slow / busy:** a PDF page
read **in parts** (25 rows an answer, the next after the last row given), asked again by itself (the quicker model, then after 8 s and
20 s, fewer rows when cut); still busy – stopped at that page, the pages before kept: **"Continue reading (from page N)"**; the names
asked again by itself. **Log book status** (Maintenance): every Own machinery – "Not added yet" first, the others "✓ Up to <its last
bill>", bills, from, ₹; Show All / Not added yet / Added; a machinery opens its log book Start to end (`maintStatus`). **Hide log book**
on the log book shown. **Vendor Master** (Mechanical update-184, step 1zj): **Company Name** (the vendor's name) and **Owner Name**; its
**documents** – Aadhaar, PAN, GST certificate, Udyam, Bank details (cheque / passbook), Other – each a PDF or a photo (`vendorDoc`),
saved with the vendor; the list's **Documents (n)** – each opened, printed (a photo: the phone's printing; a PDF: the phone's PDF reader)
or downloaded (saved / shared) – `getVendorDocs`; a site without step 1zj: the form says what to run, the vendor saved as before. **Asset
Master:** the papers only for **Own** machinery. **Vehicle Compliance:** only Own machinery (no ownership choice); the import says which
machinery were left out (not Own). **Ask** (Mechanical update-185) now also answers about maintenance, bills, payments, vendors, BOQ,
papers, breakdowns, fuel cards, inward, transfer and machinery cost (the server runs those look-ups – `aiLookup`, with his own access)
– and the **Store** and **Engineering** of the site (store_… asked of the Store – api/work `aiLook`; eng_… of Engineering – api/eng
`aiLook`, its own sign-in by a Portal ticket; no such module for him at the site: said so). The web's help and words again
(`web_help.json`, `web_mr` / `web_hi`). Not verified: a real phone.

**Version 3.58.0 (28-10-2026 – "admin or super admin gadich log book maintanace ch delet pn karu shakel as de … new requirement
banwatana brand ha option asawa material specification asaw … new grn kartana new grn number auto yeil ok ani manually pn edit krta
yeil"; with Mechanical update-182 and the Store's step 4 – rcl-store `store-grn-list-brand`; on top of 3.57.0; not released
yet):** **Maintenance Log Book → "Delete this log book"** (red; the Admin / Super Admin only): all the maintenance bills of that machinery
in the dates shown (or Start to end) – asked with their number and ₹, the machinery number typed to confirm (a wrong one: "Not
deleted"); the server deletes only when it still has as many bills as shown; each bill in the Activity Log; the Store's issues and the
fuel stay (`deleteMaintLog`, as the web). **Store:** each item of a **Material Requirement** and of a **PO** its **Brand** and **Material
specification** (a PO made from a requirement takes them; shown in the lists and printed on the PO). **New GRN: the GRN No** comes by
itself (the next – `grnNext`) and can be changed by hand where the site has the Store's step 4 (a number already used: refused, the next
free one back in its box; before step 4 it stays the next); Clear brings the next again. The help of the web again (`web_help.json`: the
update-182 rule at the end). The phone keeps its own list of the maintenance bills (the web took its list out – the bills are in its log
book).

**Version 3.57.0 (28-10-2026 – the Store's old inward register, "auto vendor and item banayla hawet … duplicate entry mala dakhaw mi
swata delete krel … je GRN number chalu aahet tech continue hotil … ji excel diley tech column GRN / inward madhe de"; with rcl-store
`grn-import-register` and Mechanical update-181; on top of 3.56.0; not released yet):** **Store → Work → Inward (GRN) → Import from
Excel** (the Store Admin): his register (any sheet order – the register's sheet found, the Summary left; a GRN's details on its first
row carried to its rows) read **word for word as the web** (`core/grn_reg.dart`, proven against the web's own `public/grnreg.js`:
`test/fixtures/sheets/grn_reg.{xlsx,json}`, made by `tool/grnreg_fixture.js`). **The check – nothing saved** (`screens/store_reg.dart`):
GRNs to import, already in the Store, new suppliers, new items, duplicate rows (each Delete / Undo, "Delete all", "Keep all" – kept
when not deleted), rows to look at (each "Correct this row": GRN date, supplier, material, qty – checked again), the AI's names written
in more than one way (ticked one by one or "✓ all"), notes, the next new GRN, **Excel of the check**; **Import** a part at a time
(suppliers 500, items 1,000, GRNs 150 / 3,000 lines – the same actions as the web: regInfo, regNames, regVendors, regItems, regGrns);
a stop is said, Import again goes on (never twice). What he chose is kept for the file while the app is open (the web: in that browser).
**The GRN list in his register's columns** (GRN No as in the file – "342-A" –, Challan No, Invoice No., Invoice Date, Vehicle No, TCS,
PO No; each material its Qty, UOM, Basic Rate, Taxable, GST, Gross, Remark); a line's **Remark** in the GRN form and the print; the
Import format his columns. **Vendor Master** (Mechanical update-181): a **Material Supplier** (made by the Store's import) marked, the
**Type** filter (All / Machinery & billing / Material suppliers (Store)), its **Vendor type** in the form (where the site keeps it); not
offered for an asset's owner, a BOQ, a payment or the ledger – unless it has machinery or a BOQ. **The GRN form: Clear** (as the web's
new GRN form of his picture, rcl-store `grn-form-look`) – asked first; a new GRN empty again, a GRN being changed back as it is saved.
Not verified: a real phone.

**Version 3.56.0 (28-10-2026 – "kahi pdf madhe heading maghe pudhe aahet tr … auto identify krun … kontya hi gadichi log book
maintanace wala ek ek entry mala edit or delet krta yawi"; his answer: each line on its own; with Mechanical update-180; not released
yet – as he said):** the **Maintenance Log Book** of any machinery → **Edit / delete a line** (Maintenance Edit): its bills, each with
its lines; each line its **Edit** (its own screen: Particulars, Paid by, Qty, Uom, Rate, Disc %, Amount, GST % – a Paid line's ₹ from
Qty × Rate − Disc %, a free line ₹ 0; the rest of the bill stays as it is) and **Delete** (asked first; the only line of a bill: the
whole bill, said first); a line changed by someone meanwhile is refused by the server – said on the screen (`screens/maint_lines.dart`,
`updateMaintLine` / `deleteMaintLine` – the same server actions and checks as the web). **The old log book's import**: an Excel with
its headings in any order and named in many ways (Bill Date, Supplier, KM, Item Description, Taxable Value, CGST 9%, SGST 9%, Net
Amount …) read by their words – the web's rules word for word (`core/maint_import.dart` `mliField` / `mliRows`, proven against the web's
own code: `test/fixtures/sheets/maint_heads.{xlsx,json}`); a PDF read by the AI sends the headings of the page before with the next
page. The web's help (the new messages) taken into the app. Not verified: a real phone.

**Version 3.55.0 (28-10-2026 – the Store's step 2, "sagle banwayla chalu kr"; with rcl-store `store-work`, the Portal and Mechanical
update-178):** **Home → Store** has a **Work** tab – the pages of the Store's work he was given (as the web's menu): **Material
Requirements** (the filters Open / Waiting for me / Pending / Approved / …; Approve – one or the ticked –, Reject with why, Details,
Change, Cancel, Close; a new one: date, needed by, for site work / a machinery / office, its items with the stock now),
**Purchase – every site** (HO Purchase – "Store Purchase": the approved lines still to order of every site, ticked → that site's
PO; the POs of every site), **Purchase Orders** (this site's; only what is still to come), **Inward (GRN)** (against a PO – its lines
still to come – or direct; supplier, invoice, challan, vehicle, TCS; more than the PO asked first), **Issue & Return** (to site work, a
sub-contractor, a machinery with its reading – into its maintenance log book –, the office; location, side, use for, receiver,
returnable and serial no, on debit with GST; a Return of what is still out), **Stock & Reports** (stock, statement, item ledger,
GRN / issue registers, consumption, returnable out, requirements, purchase orders – shown, Excel, print), **Opening stock &
Numbers** (the Store Admin). A party's name nearly one written before is asked ("Use …"). Prints of a PO (its site's company on top),
a GRN and an issue. The Store Admin imports his GRN / Issue registers (Excel – checked row by row first). The Dashboard shows the
work's figures (stock value, below min stock, waiting for my approval, POs open, GRN / issues today, the recent ones). Everything
through the Store's own server (`api/work` – `Api.store(…, path: 'work')`), the same checks and access as the web; `screens/
store_work.dart`. Super Admin → a user's Store pages: the new pages, **Approves requirements** (Level 1 – 5) and **Store Purchase**
– these two also for a Store Admin; the Portal's warning when the Store was not told who approves. Maintenance → **Fetch outward
(Store)** says how many issues of the RCL Store are in the log book (a site without the Store's step 2: said so). Not verified: a
real phone; the live Store (its database step 2 is run by him).

**Version 3.54.0 (28-10-2026 – "pending log book je aahet te mala period wise print krta yawet dashboard warun pn ani log book netry
madhun jith diste pending tithun pn", with Mechanical update-179):** the **Pending Log Book printed for a period** – **Dashboard → Log
Book → Pending Log Book → Print** (its From / To, Ownership and Vendor taken over) and **Log Book → "N machinery without Log Book" →
Print** (that date): a screen of its own (`screens/pend_print.dart`) – one date, a month or a period (from – to); all machinery or an
Ownership, an Owner / Vendor, one machinery – then **Print** (the phone's printing / Save as PDF) or **Excel**. The print
(`core/dash.dart` pendPrintDoc, as the web's): each machinery – Own, Rental, Hired, then its owner – with its pending days and their
dates as runs ("23-10 → 28-10 (6), 30-10"), the totals, "counted up to today" for a period that goes past today. From the Dashboard the
Dashboard's list (pendingLog); from the Log Book screen logPending for that period (Log Book access – the server takes a period since
update-179). The web's new words taken again. Not verified: a real phone's printing (the build draws the screens).

**Version 3.53.0 (28-10-2026 – "jewde active aahet own rachana vehicle te mala import karaych aahe as it is jas asel tr"; then "aple
app madhe powerful Claude AI aahe so import kartana full scan duplicate sagle kahi find krun import kasel name correction …", with
Mechanical update-173; "he admin la fkt nahi user la pn disu de", update-174):** **Maintenance** has, for everyone with Maintenance
Edit (not only the Admin), **"Import the old log book (Excel or PDF)"** (a person whose Maintenance is under verification: his import is
sent, said as sent): his **Excel** (a sheet a
machinery, read as the web reads it – a bill = the rows of one date and party, a merged date the row's above, a reading on the bill's
first row, each line as it is with its GST % from its GST Amount, a ₹0 line kept as FOC), a **PDF or a photo of a page read by the AI**
row by row (2 pages a call, one page when its answer was cut; each machinery's table a sheet), or **"Download the format (Excel)"** (a
sheet for each Own machinery on the site, its number in row 3, the heading). A card a sheet with its machinery (the **Own** ones on the
site today; it can be changed or set to "– not imported –"), rows, bills, the file's total and the total as it will be kept, **the lines
that do not add up** (Qty × Rate ≠ Amount, Amount + GST ≠ Amount With GST, an odd GST %); **the names written in more than one way**
(Party Name, Particulars, Uom – the AI's list, nothing ticked: he ticks, or types another name); **Check** (nothing saved – each mistake
with its row), then **Import** (asked first; one machinery all of it or nothing; **a bill already there** – the same machinery and date,
its lines or its total to ₹1, whatever its party is called – is left out **and listed**). The same server actions as the web
(readMaintLog, maintImportNames, checkMaintImport, importMaint). Then (28-10-2026, Mechanical update-175): **every Own machinery** –
on the site now or not (marked "not on the site now") – and its bills before its Active From; the names' list goes once all is imported;
the **Maintenance Log Book "Start to end"** (from its first bill, no limit of days) and the bills **"Start to end"** (every bill – each can
be changed or deleted, also an old one); **"Fetch outward (Store)"** – the Store's Issue is not built yet: said so, then the log book start
to end. The web's help and words taken again.

**Version 3.52.0 (27-10-2026 – "pdf print keli ki gst raw madhe ka dakhawat aahe heading madhe aahet gst tr", with Mechanical
update-172):** the car's **Maintenance Log Book** (screen, Excel, PDF) shows no GST row: a bill saved before 3.51.0 with its taxes as lines
of their own ("CGST @ 9%", "SGST @ 9%", "GST 18%" or "IGST 18%" – one rate) has them on its items – by the tax's % when that makes the
bill's tax, else in the items' proportion – each item its CGST / SGST in the heading's columns; the bill's total stays what was saved.
A line's name is written without its kind after it ("Oil filter", not "Oil filter (Warranty)") – Paid by is its own column. "By work /
part" (the server's) has no CGST / SGST work either. The web's help and words taken again.

**Version 3.51.0 (27-10-2026 – "gst row madhe nko heading madhe ghe 9 9 18 … koni paid kel insurance claim aahe nahi service ch
bill ahe ka as sagle hawa entry krtana pn ani log print madhe pn", with Mechanical update-171):** each line of a maintenance bill
has its **GST %** (one number – CGST and SGST are half each) – the card shows its GST ₹ and its amount with GST, the bill total is
with GST; no tax lines any more. Each line says **Paid by**: RCL, Insurance, Warranty, FOC or Service Plan – a line paid by the
insurance turns the insurance claim on by itself and "Paid by the insurance" is those lines with their GST (not typed). The
**Maintenance Log Book** has the GST rates in its heading (CGST 9% · SGST 9% … for each rate), then "GST 18%" (or GST Amount when
there are several rates), Amount With GST, and on every line **Paid by · Insurance claim (Yes / No) · Service (Yes / No)** · Total;
the tax lines of the bills of before go into their CGST / SGST column. A bill with GST or lines paid by the insurance can be
changed only by this version (the server asks an older app to update).

**Version 3.50.0 (27-10-2026 – "mala log book as hawa aahe ya format madhe … party name … jr direct bill marle tr party ch name yeil",
with Mechanical update-170):** Maintenance is at **every site**, for every machinery (when the page is given): a bill's **Party
name** (the garage / shop of a direct bill), its **Current reading** (KM / Hrs), each line its **Uom** (Nos, Ltr, Kg … offered).
The **Maintenance Log Book** is in his format (Roller No-03): Sr No · Date · Party Name · Current Reading · Particulars · Qty · Uom ·
Basic Rate · Amount · GST Amount · Amount With GST · Total – a row a line, the tax lines in GST Amount, the insurance's part its own
row; at a site on fuel cards the fills follow, then "by work / part". The RCL Store's material comes in when the Store has its Issue.

**Version 3.49.0 (27-10-2026 – "kahi material warranty madhe aste kahi paid aste kahi discount deun aste tr sagle kahi yeyla hawa
… type pn krta yayla hawa", with Mechanical update-168):** a maintenance bill keeps EVERY line of the garage's bill: each line is a
card with its work / part, its **kind** (Paid / Warranty / FOC / Service Plan), **Qty, Rate, Disc %** and **₹** – a Paid line's ₹
is worked out from Qty × Rate − Disc % (and can be typed), a free line is ₹ 0 with its worth shown in green. Under the lines: the
bill total, what the free lines are worth, and an **insurance claim** (the company, the claim no., what the insurance paid) – the
car's cost is **what we paid**. "Read the bill (AI)" puts the car from the bill's number, every line with its kind and the
insurance; the list, the bill's sheet, Change and the car's Maintenance Log Book show we paid / the bill / the insurance / the free
worth, as the web. A bill with free lines or an insurance part can be changed only by this version (the server asks an older app
to update).

**Version 3.48.0 (27-10-2026 – "Claude API lawaychi aahe … all app madhla AI perfect chalayla hawa", with Mechanical
update-167):** the server's AI is **Claude** when the Admin puts its key (ANTHROPIC_API_KEY) in Vercel – the assistant, the
meter / pump photos and the maintenance bills go to Claude through the same server actions (the app's conversation is the same;
the server puts it into Claude's words). In the app only the words changed: "Test the AI service" names the service ("Service:
Claude") and, when no model answers, says to look at the key and the credit in Claude Console; no key on the server names
ANTHROPIC_API_KEY; the web's help for the new messages (no credit left, a key not accepted) and its Marathi / Hindi words taken
again. The photos the PHONE reads itself (ML Kit, 3.28.0) are not changed.

**Version 3.47.0 (27-10-2026 – "fuel card number / details takayla option nahiye te baanaw", with Mechanical update-166):** a fuel
card's **details** – Bank / company, Name on the card, **Expiry** (month / year, typed as 08/2029), Customer / Account ID – in the card's
form (Fuel Cards → a card → Change card, or + Card); the tile shows its bank / company and a mark **"Expires 31-10-2026"** (amber –
within 30 days of its last good day) or **"Expired 08/2026"** (red), also on the Dashboard's cards; its sheet shows every detail. The
number stays **only its last 4 digits** (his choice) – the server refuses a whole card number typed into any box. `FuelCard.issuer`
/ `holder` / `expiry` / `custId` / `expDays` (the server's days to its last good day), `cardExpNote`.

**Version 3.46.0 (27-10-2026 – step 2 of HO, the Maintenance Log Book, with Mechanical update-165):** at a site on fuel cards the page
**Maintenance** (its own screens, `screens/maintenance.dart`; access: the Portal's page "Maintenance" – Edit / View, blank = none):
the bills of the dates (and of one car) with their total; **one bill of a car** – date, car, garage, bill number, KM, **Service** (its
KM is needed), remark, its **lines** (each work / part with its ₹, a discount a minus line, the words typed before offered) and its
**files** (PDF / photos, up to 10 – the Log Book's attachment box, sent with `maintFile`); **"Read the bill (AI)"** reads the last
file added (`readMaintBill`) and fills the empty boxes and the bill's date (blue – the person checks every value; lines typed already
are replaced only when he says so; the bill's vehicle not this car is told). The same bill number of the same garage for the car is
asked first ("Saved before?"). A bill opens with its lines and files (`getMaintFiles`), Change, Delete. **The car's Maintenance Log
Book** (`report_defs.dart` `kMaintLog`, the server's `maintLog`): every fill (its card or Cash) and bill by date, fuel / maintenance /
all costs, KM of its Log Book, ₹ per KM, the last service – on the screen, Excel and PDF (no fuel to choose: the car has its own).
Entries, the start page and Help list it only at a site on fuel cards. Every other site exactly as before.

**Version 3.45.0 (27-10-2026 – "ho madhe diesel stock hot nahi ek card dilelel aahet … card cha opening balance takel nantr apli
system auto amount debit dakhwel", with Mechanical update-164):** a site on **fuel cards** (HO – the Super Admin, Portal → Sites →
Diesel places → "Fuel cards – no stock"; Mechanical tells it in `getInit` as `fuelMode: 'card'`) keeps **no diesel stock**: Home shows
every Active card's balance (opening + payments onto it − the fills paid by it; a card short of money in red) in place of the stock;
Entries has Diesel Issue and **Fuel Cards** – no Inward, no Transfer, no "Multiple entries" / Excel; a **Diesel Issue** is paid by one
of the car's cards (its balance shown, the balance after the fill – short is still saved, in red) or **Cash**, with its **Amount (₹)**
and rate (₹ read from the dispenser photo); no Register photo. The page **Fuel Cards** (its own screen, `screens/fuel_cards.dart`):
the cards (name, kind, last 4 digits only, opening balance and date, cars – none = every car, Active), the payments / recharges onto
a card with receipt photos, a card's statement. The **Dashboard** at such a site: the cards' balances and each car – KM, fuel and ₹
(by card / cash), average, last fill (`getCardDash`); Reports → Overview's cost is the ₹ of the fills; no stock reports. The
assistant: a fill is made in its form; the stock question gives the cards. `Session.cardSite` / `cards` / `card` / `payFor` / `kCash`,
`FuelCard`. Every other site (VTR, 18B) exactly as before. The web's help and words taken again.

**Version 3.44.0 (26-10-2026 – "petrol cng he field banaw ani ha electric ha pn thew future madhe ya gadya pn yenar aahet", with
Mechanical update-163):** **fuel** – every machinery has one (Asset Master → **Fuel**: Diesel / Petrol / CNG / Electric; none =
Diesel – also "Multiple machinery", the Excel import, its card and details) and every diesel place holds one (the Super Admin, Portal
→ Sites → Diesel places; Mechanical tells them in `getInit` as `placeFuels`). A **Diesel Issue** offers only the places of the
machinery's fuel (both "Multiple entries" too; a site with more than one fuel always shows "Fuel from"); an **Electric** machinery
gets no fuel (a red line); a **Transfer**'s To is of the From's fuel (also its grid rows); CNG in **kg** ("Kg", the stock, the
balances, the cards). The Excel checks: "runs on Petrol – not at DIESEL CARD", "From Petrol, To Diesel – not the same fuel". **Never
added together:** Home shows the first fuel in big and the others under it; the lists' day totals per fuel; the **Dashboard** and
every **report** of a site with more than one fuel have a **Fuel** choice – one fuel at a time, in its own words and unit (`FuelScope`
in `ui/t.dart` turns "Diesel" into its name and the litres into kg for CNG; `fuelDoc` does the same for a report's print and Excel);
the Daily report shows each fuel's stock, received and issued one after another; Reports → Overview's diesel figures (consumed,
cost, the trend) are Diesel's only. The assistant's diesel entry takes a place of the
machinery's fuel. A site whose places are all Diesel (VTR, 18B) looks exactly as before. `core/fuel.dart`; `Session.placeFuels` /
`placeFuel` / `siteFuels` / `multiFuel` / `fuelPlaces` / `fuelProblem` / `transferTos`; `Machine.fuel`. The web's help taken again.

**Version 3.43.0 (26-10-2026 – "user wise konala konte source cha access deycha … jya user la jyacha access asel to tyach madhun
issue kru shakel same transfer la pn … inward la nko", with Mechanical update-162):** his **diesel sources** – the places the Super
Admin gave him in the Portal (Users & Access → Pages → Diesel sources; Mechanical tells them in `getInit` / `sync` as `user.dsrc`).
A **Diesel Issue** (one entry, "Multiple entries" – both kinds, an Excel file) and the **From of a Diesel Transfer** (one entry,
"Multiple entries", an Excel file) offer only them; given some, the Issue shows its source even when there is one (he sees where the
diesel comes from); none given: a red line says so. The **To** of a transfer, **Diesel Inward**, the lists and reports: every place
(as before). Nothing chosen for him / an Admin: every place, as before. A change in the Portal reaches the open app at the next sync.
The assistant's diesel entry takes his own source when he names none. Mechanical refuses another source whatever the app sends (its
message has its help). `Session.dsrc` / `mySources(page)` / `ownSources(page)`; the import checks (`issueProblems`,
`transferProblems`: "… – not your diesel source"). The web's help taken again (`assets/help/web_help.json` – also the help rules of
Mechanical updates 157, 158 and 161 that had not been taken yet; `test/fixtures/help/web_fix.json` from the web's own rules).

**Version 3.42.0 (26-10-2026 – "mala app war pratek gostich realtime notification jayla haw app band aso ki chalu app updet pasun te
sagle kahi"):** the notifications come AT ONCE through Google Firebase (FCM), whether the app is open or closed (Android): a call –
its ringtone with **Answer** (the app opens at the call's site and answers) and **Decline** (said to the caller); answered on another
device – the ring stops; a missed call; verification and approvals (waiting for you, the next level, approved / rejected, sent back,
answered, sent again, a reminder – pressed: Approvals at that site); and every phone with the app is told **"RCL ERP <version> is
ready"** when a version is released (the topic `rcl-app-update` – `release.yml` → `tool/fcm_topic.sh`, the GitHub secret
`FCM_SERVICE_ACCOUNT_JSON`). Shown in the app's language. `core/push.dart` (what each message shows – tested without the plugins;
the phone given to Mechanical at a site once a day – `fcmSave`, Mechanical update-161 keeps it at the first site so every site
reaches it; taken off FIRST at Sign out – `fcmOff`), `core/push_fcm.dart` (Firebase: start, the open app's messages, pressed
notifications), `main.dart` (`pushInBackground`, `pushActionInBackground` – the app closed), `alerts.dart` (the call / missed /
update channels; an approval uses the SAME number as the 15-minute check, which stays – one thing is never told twice). A pressed
notification waits in `ScanLink` like a QR code: after the sign-in, the fingerprint, at its site (another of his sites opened by
itself). While the app is open: the open site's ring on the app's own ring screen (asked at once), a new version on Home's Update.
Firebase's settings (`android/app/google-services.json`) are written by the build from the GitHub secret `GOOGLE_SERVICES_JSON`
(never in git – `.gitignore`); without them the app is built as before (the Gradle plugin `com.google.gms.google-services` 4.5.0 is
applied only when the file is there); a release checks the file is for `in.rachana.rcl.rcl_mobile` and that the APK carries it.
`USE_FULL_SCREEN_INTENT` (the ring on a locked phone). iPhone: not yet (needs the Apple account's push key).

**Version 3.41.0 (25-10-2026 – "google scanner mobile scanner madhun jari scann kel adhi app kade jaw app nasel tr browser kade ok
ani complete process zal shiway madhech cut hou naye"):** the QR code of "Scan with Mobile" (Log Book attachments on the computer,
Mechanical update-160: `…/scan?cap=<code>&site=<site>`) opens in THIS app whoever reads it – the phone's camera, Google Lens or the
app's own Scan; without the app on the phone it opens in the browser, as before. Android App Links: `AndroidManifest.xml` (an
`autoVerify` intent filter for `https://oneclicksolution-erp.vercel.app/scan`, Flutter's own deep links off – also in
`tool/patch_platforms.py`) with the web's `/.well-known/assetlinks.json` (this app's package and its signing fingerprint); the
links are read with `app_links` (`main.dart`: the link the app was opened with and every later one). `core/scan_link.dart` keeps
the code until it can be opened and `screens/scan_link_layer.dart` opens it over every screen: after the sign-in (signed out),
after the fingerprint (locked), at the QR code's site – another of HIS sites is opened by itself (the screens of the site before
are closed), a site not given to him is said – then the photos screen (`CaptureScreen`, the server checks the person, the site
and the code as before). The same link twice is opened once. Not cut midway: the app's own camera, gallery and file box (entry
photos, Scan with Mobile, the plate, a photo in a call's chat, an Excel file, his photo – `AppLock.whileOutside`) are not "away" – the lock asks again only after 10 minutes there (1 minute for another app).
iPhone: the link opens in the browser for now (Universal Links need the Apple team – not done).

**Version 3.40.0 (25-10-2026 – the app icon, "1 banaw"):** the app's icon is option 1 of the six shown – the navy of the approved
design (#0B3A66 → #022646 → #06111C) with the white rounded tile and the red / dark R in its middle (as on the start screen); the old
green fuel-pump icon is gone. The R is traced from the logo picture into sharp shapes and drawn at every size. Android: the legacy
icons (`mipmap-*/ic_launcher.png`, rounded), the adaptive icon's front (`drawable-*/ic_launcher_foreground.png`, the tile and the R) on
a navy gradient (`drawable/ic_launcher_background_navy.xml`, `mipmap-anydpi-v26/ic_launcher.xml`); iPhone: every size of
`AppIcon.appiconset` (square, no see-through – iOS rounds it). The sources for `flutter_launcher_icons`: `assets/icon/icon.png`,
`icon_fg.png`, `icon_bg.png` (not in the app's assets).

**Version 3.39.0 (25-10-2026 – "aple app madhe new screen ali aahe tri pn old screen diste … old screen purn pn remove kr"):** the
old green screen is gone. **The app lock** (the fingerprint / face / PIN not given, or wrong) and **"No connection"** are on the
approved design of the opening (`screens/splash.dart`: `SplashScene` – the navy, the PQC road, the mark and RCL ERP at the top – with
their own card at the bottom: `SplashPanel`, the red `SplashButton`); what they do is as before (Unlock asks the phone again, the
phone's answer shown in the card; Try again). **Which site** is on the navy of the design (`SplashBackdrop`). The old moving green
background (`Backdrop` in `ui/brand.dart`) is removed. On a screen too short for both (a phone held across) the words at the top give
way and the card scrolls – its button always on the screen. **Faster opening** ("app opening slow zal aahe new screen ale pasun …
ultra fast"): (1) with the sign-in kept on the phone, the Portal's "is he still signed in" and the kept site's first lists (getInit)
are asked **at the same time** (`Session.start`, `Api.callOnce`) – one wait instead of two; the site's answer is used only when the
Portal says he still has that site at that address (else dropped, asked the normal way; a refused one is asked again with the
renewal); the language is read meanwhile; (2) the still part of the opening screen is drawn **once** (a `RepaintBoundary`) – only the
bar is drawn again while it moves; the photo's fade is in the picture itself (its own alpha, `pqc_road.webp`), no mask on every frame;
(3) the kept site and the site's address are written to the phone's safe only when they change. Tests: `splash_test.dart` (the card
on 4 sizes), `session_test.dart` (asked at once; signed out → dropped; a site no longer given → Which site; a refused answer → asked
again); pictures `58_lock.png`, `0_no_network.png`, `2_sites.png`.

**Version 3.38.0 (25-10-2026, with Mechanical's update-159 – asked at 18B: "/ nko … jyach tyach seprate ale gel transfer"; "jo
stock point asel tithun transfer asel trch"):** with one stock point chosen, Dashboard → Day-wise diesel stock and its stock cards,
and Reports → Daily Inward & Issue show a **"Received from" and a "Sent to" column (line) for EACH other stock point** – never
"A / B" together (at 18B: CAMP PUMP, DISPENSER - MH12ZE-1739, DISPENSER - MH12WJ-1381); every column always, 0 when nothing moved.
The server's answer carries `tinBy` / `toutBy` (Ltr by the other stock point) and `others`; `tin` / `tout` stay the totals (an older
answer: the site's places, 0). VTR (two places) reads as before. The Transfer list's filter is **"From (stock point)"**: only the
transfers sent FROM it (the server's `getTransfers`, and the day list of the Transfer page). `core/dash.dart` (`peersOf`, `byPeer`,
`locationCards`, `ledgerTable`, `ledgerHelp`), `core/report_defs.dart` (`kDailyReport`), `screens/entries.dart`,
`screens/entry_more.dart`; tests in `dash_test.dart`, `reports_test.dart`.

**Version 3.37.0 (25-10-2026 – the approved "RCL ERP Premium Splash Screen"):** the app's first screen (while the kept sign-in is
checked and the site is opened) is the approved design – dark navy, the photo of the PQC road (finished concrete on the left, the
paving on the right), the Rachana mark on its white tile, **RCL ERP** (RCL red, ERP white) with its red line, INTEGRATED
CONSTRUCTION MANAGEMENT, and at the bottom "Preparing your workspace..." with its bar. The bar is the **real** opening
(`Session.boot`: the kept sign-in read 15 %, the sites from the Portal 40 %, the site opened 50 %, its sign-in 70 %, its lists 100 % –
100 % only when the app is open), moving smoothly between the steps (at once with "less motion"). The logo, the words and the bar
are drawn by the app (sharp on every screen); only the road is a picture (`assets/splash/pqc_road.webp`, 852 × 990, 196 KB, shown
as soon as it is read – the screen never waits for it). Sizes follow the design's width, so a small phone, a large one and a tablet look
the same, clear of the status bar and the navigation bar. The phone's own launch moment is the same navy
(Android `launch_background`, Android 12+ `values-v31` without an icon, iPhone `LaunchScreen`), so no white or green flash. Fonts:
Montserrat 400 / 800 (Latin letters only, OFL). Nothing of the sign-in, the access, the screens after it or the servers changes.
`screens/splash.dart`, `core/session.dart` (`boot`), `main.dart` (`Gate`); tests in `splash_test.dart` (the steps, the figure, every
screen size; pictures `00_splash*.png`). **No Windows app any more** (asked 25-10-2026: "app fkt android ios sathi"): the
Windows jobs of `build.yml` and `release.yml` are switched off (`if: false`) – a release is Android only; computers use the web ERP.

**Version 3.36.0 (24-10-2026, with Mechanical's update-156 – "Concurrent Updates साठी Version Checks आणि Conflict Detection"):**
every edit screen sends the version of the entry it opened, as the web page does – Diesel Issue (since update-145) and now Inward,
Transfer, Payments, Asset Master (one, many at once, delete, delete many), Vendor BOQ (change, delete) and Vendor Master (change,
delete): an entry someone else changed after it was opened is refused with who changed it; nothing is saved (`forms.dart`,
`entries.dart`, `bill_money.dart`, `machine_form.dart`, `machinery.dart`, `boq.dart`, `vendors.dart`; test `version156_test.dart`).

**Version 3.35.0 (24-10-2026, with Mechanical's update-155 – "Smart Cache … Smart Data Sync … User B ला सक्रिय Screen वर शक्यतो 2
सेकंदांत Update … API Calls आणि Egress कमी करणे"):** the app keeps the last answer of each question **in memory only** (never on the
phone's storage) with its fingerprint; asked again, the server answers "the same" (a few bytes), only the parts that changed, or the
whole answer – the app rebuilds it and checks it against the server's SHA-256, and asks whole again on any mismatch (`core/answers.dart`,
the same pieces and patch as the web page's; `Api._rpc`). Emptied at sign-out, at another site and at a new sign-in; a refusal drops
it. **Live sync as the web:** Home and Entries every 2 seconds (was 15), Reports and Me every 5, after 5 minutes without a touch every
15, nothing in the background and at once when the app comes back, a tab is chosen or the screen is touched after a quiet spell
(`Session.liveGap`, `touch`, `showing`). **A tab that is not seen does not load:** Home and Entries load after others' changes only
when they are on the screen (and only for what they show) – else the moment they are seen again (`ui/live.dart`, `appRoutes`).
**What the screens keep** (a day's Entries and Log Book, the pending list – now kept per site) is emptied at sign-out and at
another site (`Session.memoryClears`). **No answer at all:** a question and a numbered save are sent again (as before); a change
without a number only when the server said it did not start it (busy, another save running). **Android:** the 15-minute alarm does
not fetch the Approvals list while the app is open and asking (`live_at`). Tests: `answers_test.dart` (replays what Mechanical's own
`server/delta.js` answers – `test/fixtures/answers155.json`).

**Version 3.34.0 (24-10-2026, with Mechanical's update-153 – "Universal Smart Attachment … PDFs supported … multi-entry linking, no
duplicate uploads … up to 10 per entry (configurable)" and the photo correction):** a Log Book entry (new or changed) has
**Attachments – photos or PDF**: 📷 Camera, 🖼 Gallery, 📄 PDF; each photo is made ready on the phone (upright, at most 1600 px, a JPEG
of a few hundred KB) and ✎ corrects it before it is sent – ⟲ ⟳, straighten, the four corners (a cut, or a photo taken at an angle
made straight), ✂ a suggested cut of the paper (shown – used on "Use this"), Whole photo, Reset, Original quality, Use the original
file. Only one copy of a photo is ever sent; the same file twice in one entry is refused. The files are sent when the entry is saved
(`uploadAttachment` – the server keeps each file once under its SHA-256) and the entry keeps their fingerprints; a change sends the
whole list with what it had when opened (`attWas` – changed by someone else meanwhile → refused, nothing lost). The entry card shows
📎 n and its details open the files. **Scan with Mobile:** the web's QR code read by the app's scanner opens the capture screen –
the same person, the same site – and the photos taken there show on the computer, which saves them with the entry (`capClaim`,
`capAdd`). **Bills:** View / Print of a saved bill ends with the annex of its Log Book's files AS SUBMITTED (each file once, with its
entries and fingerprint); RCL Drive → **Files**: one ZIP of them, each checked against its SHA-256, with `FINGERPRINTS.txt`.
Administration → Rules of this site: the number of attachments of one entry (1 to 20, 10 unless set). `core/attach.dart`,
`screens/attach_box.dart` (`AttachStrip`, `AttViewer`, `AttEditor`, `CaptureScreen`), `logbook.dart`, `label_scan.dart`,
`bill.dart` (`billAttHtml`), `bill_print.dart` (`billFilesZip`), `bill_drive.dart`, `admin.dart`, the print style `.bill-att`; tests in
`attach_test.dart` and `screens_test.dart`.

**Version 3.33.0 (24-10-2026, with Mechanical's update-152 – "Once a Logbook Entry has been approved, or it is included in a submitted
Machinery Bill: ONLY SUPER ADMIN CAN …"):** an entry approved in verification is marked **✔ Approved** (Log Book list, its details, Edit
Log Book) and locked like a billed one: anybody else's change or delete is refused by the server and offered to the Super Admin
("An approved entry – send it to the Super Admin?", with the reason); Edit Log Book shows it read-only. **The Super Admin's** save of
a locked entry (approved or billed) asks **"Locked entry – give the reason"** (the server's SA_REASON) and goes again with it, as a
new save – the reason is kept with the entry's history. **Bills:** only the Super Admin has Delete (RCL Drive); a deleted bill is
kept, shown **Deleted** (who, when, why; "DELETED" across its papers) and its entries stay locked. `api.dart` (`crApproved`,
`saReason`, `askReason`, the reason sent as the 4th part of the call), `main.dart` (`askReasonBox`), `log_edit.dart` (`apLock`, the
lock texts as the web's), `logbook.dart`, `entries.dart`, `bill_drive.dart`, `bill_print.dart`, the print style `.deleted`; tests in
`session_test.dart`, `log_edit_test.dart`.

**Version 3.32.0 (24-10-2026, with Mechanical's update-151 – "bill final zalyawar nantar kuni logbook photo badalla tari june bill
badalta kama naye, karan te arthik purawa asto"):** a saved bill's Log Book is shown **as it was submitted** – the evidence the
server kept with the bill (its entries, its machinery as it was, its BOQ / diesel / rates and Idle choice), never the Log Book of
today: RCL Drive → View / Print and Log Book, Bill Summary, the Vendor Ledger and the print after Submit. On top: "Log Book as
submitted with RA Bill … Evidence check ✔" (or "EVIDENCE CHECK FAILED … Tell the Super Admin"); the Log Book print of such a bill
asks no diesel rate (the bill's own). A bill submitted before has no evidence: its Log Book is today's, and the paper says so, with
how many entries changed after it was saved. `bill.dart` (`evNoteHtml`), `bill_print.dart` (`SavedLog`, `savedBillLog`,
`savedBillLogSheets`), `log_print.dart` (`printLogBook`: `fixed`, `machines`, `note`), `lb_print.dart` (`note`), the print style
`.ev-note`; tests in `bill_test.dart` (the web's own note texts as the fixture `test/fixtures/bill/web_ev_notes.json`) and
`log_edit_test.dart`.

**Version 3.31.8 (24-10-2026, with Mechanical's update-150 – "asset sathi qr … owner wise machine wise sigle or bulk mdhe print kru
shako a4 page war multiple jastit jast 6 to 8 qr"; his answer: 8, 2 × 4):** Asset Master ⋮ → **QR labels** chooses which labels:
an **Owner** (all its machinery ticked), **Find**, a ticked list (**Tick all shown** / **Untick all shown**; one machinery or many,
of any owners), "n ticked – p pages"; **8 labels on an A4 page (2 × 4)** – the code bigger (50 mm) on the left, the customer, the
number and name · type on its right – exactly the web's sheet. `machinery.dart` (`_QrPick`), `more_imports.dart`
(`qrLabelsHtml`, `kQrPerPage`, `qrSub`); tests in `more_imports_test.dart` (the web's own sheet as the fixture
`test/fixtures/qr/web_labels150.json`), `screens_test.dart`.

**Version 3.31.7 (24-10-2026, with Mechanical's update-149 – "log book mdhun ekadi entry debit to keli jate tr tyach wegle record
rahaw … filter import export print rate change … app mdhe"):** Reports → Financial → **Log Book Debit Statement**: the Log Book
entries charged to a party ("Debit to") – a summary, one line per party, then every entry party by party (date, shift, machinery,
measured by, quantity, work, its Debit Note, rate, amount); filters: dates, a party, one machinery (blank = all). **Change rates**:
the rate of one entry, or "Rate for all shown" → "Put on all shown", then save (an entry in a Debit Note keeps its rate). **Import
party + rate (Excel)**: Date, Shift, Machinery, Debit to, Rate – each line is a saved entry (a blank Debit to keeps its party).
Both ask first and go to the server's `saveLogDebits` (all or nothing, every check of a Log Book change); Excel and Print as every
report. Log Book View access: the statement only. `report_defs.dart` (`ldebit`), `report_screen.dart` (`_ldRates`, `_ldImport`,
`ldImportRows`, `kLdCols`), `home.dart`; tests in `reports_test.dart`, `screens_test.dart`.

**Version 3.31.6 (24-10-2026, with Mechanical's update-148 – "details mdhe attachment disayla haw"):** Approvals → Details shows the
entry's **photos / bill copies themselves** (small; pressed – full size, as the photos of a saved fill), named (Dashboard, Dispenser
litres, Bill copy …) – no longer a table of their file names. `approval_details.dart` (`_Pic`); test in `screens_test.dart`.

**Version 3.31.5 (23-10-2026, with Mechanical's update-147 – "approval detna details madhe sagle bghta yaw ki entry mdhe ky ahe fkt
diesel nhi sagle approval mdhe … bulk approval asel tri"):** Approvals – **"Details"** on every request opens the entry in full
under its card (the server's `approvalDetails`: who sent it and what it does, every field with its name, its rows as a table that
scrolls sideways, the machinery with its name, photos / bill copies counted, for a change of a saved entry what is saved now);
**"Details of all"** opens every one; several ticked → **each one in full** in the question before Approve / Send back / Reject.
Asked once per version of the request (decided or corrected → asked again). Only reads – the server decides who may see it.
`lib/screens/approval_details.dart`, `approvals.dart`; test in `screens_test.dart` (fake server `approvalDetails`).

**Version 3.31.4 (23-10-2026, "app madhun baher al ki updet hoych band hot nantr app prt chalu krun prt sagle 0 pasun start hot tr as nko
… background la app updet chaluch asel ani complte al ki konte hi screen war aso mi install karaychi as ek pop up eil"):** Android –
Update hands the download to **Android's own Download Manager** (`android/…/UpdateKit.kt`, channel `rcl/update`): it goes on when
the app is left or closed and after the network comes back; pressed again while it goes, it is **not started again from 0**. Its
progress is in the phone's notifications and in the box "Updating" (it may be closed – "Keep working"). When it is there and its
fingerprint (SHA-256) is the release's: **"Update … is ready – Install?" over whatever screen of the app is open**; the app away:
the notification "update ready – tap to install" (`UpdateDoneReceiver`) opens the app, which asks. "Later": asked again when the
app is opened again. Installed: its file goes. A phone whose Download Manager cannot be used: the download inside the app, as
before. `lib/core/update.dart` (`startBgUpdate`, `updateWatch`; `main.dart` – when the app opens and comes back);
`test/update_bg_test.dart`. The file path `external-files-path` (filepaths.xml), the receiver in the manifest
(`tool/patch_platforms.py` the same). The Windows app and the iPhone: as before.

**Version 3.31.3 (23-10-2026, "jewa user landscap madhe rotate krto tewa pn ha box rotate hoyla hawa … fkt box ha rotate hoyla
hawa"):** the live reading of a photo (Dashboard, Hour meter, Dispenser litres – `lib/screens/scan.dart`) with the phone held
**sideways**: the screen stays upright on the phone (as a camera app's), the **box turns with the phone** and lies across the
meter as the person sees it (as wide as the long side); the digits are read the way they stand; the photo is kept as the person
saw it (turned upright before its band). How the phone is held comes from its accelerometer (`sensors_plus`; flat or between two
ways the box stays as it was); the rules and their tests: `lib/core/scan_rules.dart` (`turnOf`, `guideFor`, `guideOnScreen`,
`readTurn`, `uprightTurn`), `test/scan_rules_test.dart`. Upright: exactly as before. iPhone: `NSMotionUsageDescription` in
`Info.plist`. No server change.

**Version 3.31.2 (23-10-2026, with Mechanical update-143 – "1 day madhe multiple entry ghet nahi … multiple entry hou de; jar same data
bharat asel tr te duplicate hoil ani jr same data nasel tr duplicate honar nahi"):** a new Log Book entry for a date and shift that
is **already saved** is no longer refused – the server adds it to that entry as its next work (`lib/screens/logbook.dart`, `addTo`
of getLogRowPrefill). The form says so ("This day is already saved – this entry is added to it as work 2"); its Start is the saved
Close; the diesel of the shift is shown as already on the saved entry; no ½ day and no Split on such a work (one work per row); the
same work as the saved last one is refused on a machinery that is not on hours only. The same work twice is refused by the server
("already in the saved entry of this shift"). The assistant says it too. The prefill is asked with `{add: 1}` and such a row is
sent with `add: 1`: the server adds only rows so marked (an older app is refused as before). The web's help
(`assets/help/web_help.json`) taken again from the web page (`tool/web_help.js`), with its fixture
(`test/fixtures/help/web_fix.json`); the assistant's fixture (`test/fixtures/ai/web_ai.json`) made again from update-143's page –
the only change is `{add: 1}` on its 27 prefill calls. **With Mechanical update-144** ("ase error nko n yeyla" – his JCB in Edit
Log Book: Bucket by Time 14:00 – 18:00, "+ work in this shift" Breaker by Time 09:00 – 13:00): Edit Log Book (`lib/core/log_edit.dart`)
no longer says "the rows of this shift are all by Time" for a machinery on hours – the shift is sent as ONE entry by Time, its times
the rows' times in the order of the shift (`timeSpans`), its rows in that order; two rows at the same time are red ("is at the same
time as row N … a machinery does one work at a time"). The web's help taken again (+1 rule).

**Version 3.31.1 (20-10-2026, "AIK N OK AHE SAGLE FKT COLOUR THODE DIM DISAT AAHE APP THODI ENHANCE KR"):** the same colours a
little brighter and fuller (`lib/ui/theme.dart`): the greens and the gold stronger, the cream page lighter, the soft tiles
fuller, the grey words darker; gold words (View All, Forgot password?) in a deeper gold that is easy to read; the green of the
opening, lock and site screens the same family. Nothing else changes.

**Version 3.31.0 (20-10-2026, with his picture of the five screens and his two photos: "HE BGH SAME AS IT IS HAW AAHE MALA SAME"
– "TAS DARK EKDAM NKO"):** **the new look** of every screen.
* Colours (`lib/ui/theme.dart`): a forest green that is not too dark, a warm cream page, gold for the + and the links; every chip the
  same pill. One spacing for every screen (`Sp`): the page's edge 16, a name and its box 8, one part and the next 16, chips 10 –
  the Marathi word on the same line as the English one; a thin line under a page's bar when the page goes under it.
* **Sign in**: his photo (an excavator under the bridge) with the Rachana logo, RCL ERP and English / मराठी / हिंदी; Welcome Back,
  the email and the password, Remember me (the email kept on this phone), Forgot password?, "Build • Manage • Move Forward".
* **Home**: ≡ (every module he may open, Call, Approvals, My settings, Help & Support), RCL ERP, search, the bell (approvals, missed
  calls, entries kept on the phone, a new version), the robot; his photo (an excavator loading a tipper) with "Good Morning,
  Sujit 👋"; the site and Scan; the green stock card – the change since the start of the day (the Dashboard's opening) and the
  stock of each place in one bar; the four tiles; Modules (View All); no Rachana logo at the bottom any more.
* **The bar at the bottom**: green and rounded, the chosen tab in a pill (Reports gold), the gold **+** – a new entry (Diesel Issue,
  Inward, Transfer, Log Book entry, a tanker trip, Breakdown, Store – only the ones he may add).
* **Back**: one step back, to where he came from – a diesel page goes back to the Entries list; the tab he came from; on Home a
  second Back leaves the app.
* **The robot (Ask)** at the top right of every page (the red dot of the daily summary on it).
* **Your Entries**: All · Diesel · Machinery · Log Book · Store; each page a card with what it is for (Breakdown, Tanker Trips and
  Store there too).
* **Reports**: This Month / Last Month; Overview – Diesel Consumed (issued), Diesel Cost (the inward bills), Machinery Running
  (machinery that worked), Breakdowns (begun), each against the same number of days just before; the diesel issued in the last 7
  months; Quick Reports. Diesel · Machinery · Financial – his reports. The server's own answers (getDashboard, logDashboard,
  getBreakdowns) – nothing new on the server.
* **Me**: the green top with his photo (✏️ – My settings) and the robot, RCL ERP and his role; App Version; My Settings; Approvals;
  Help & Support (ask the app, the guides of the pages); Sign out.
* **A half-filled entry kept** (`lib/core/draft.dart`): what is typed in a new Diesel Issue / Inward / Transfer or a new Log Book
  entry stays on the phone; the form opened again brings it back ("Half-filled entry brought back" – Start new). Saved, kept for
  the network or sent for verification: gone.

**Version 3.30.0 (20-10-2026, with his photo of a dashboard "7087.0" that 3.29.0 read as 70820: "HE BGH AS HOTE BARYA PAIKI FAST
AAHE HE BUT AJUN PN PERFECT NAHI"):** **the seven-segment reader** (`lib/core/seven.dart`). An LED / LCD display's digits are read
by their 7 segments and its decimal point. ML Kit only finds where the number is and counts its digits; it reads such digits badly
(a "7." became a "2") and loses the point.
* How the reader works:
  * a few thresholds (also the one between a glowing LED's core and its glow) and a few slants (italic digits);
  * a tilted picture is straightened;
  * a digit counts only when its segments are clearly on or off – printed digits are not taken, ML Kit's reading stays;
  * the reading most of those looks agree on, with ML Kit's count of digits, is the one taken.
* Where it is used: in the live reading (in the background, every look) and on a photo read afterwards.
* A clear segment reading counts as sure: 2 agreeing looks take the photo.
* A reading with a point also fits a machinery whose records were always kept without it (7087.0 → 70870).

**Version 3.29.0 (20-10-2026: "ocr kadhi kadhi kam krte tr kadhi kadhi krt nahi kadhi kahi chukich reading ghete … point nantrch
number show nahi kt dispeser litre cha photo ghetla ki te pn auto ani perfect yet nahiye he sagle adchani fix kr ani ha jya gadich 2
engine yet tith 2 reading takayla lahtat ek km ani ek hrs tr ase 2 photo weg wegle gheta yawet"):**
* **The live reading** (`lib/screens/scan.dart`, its rules in `lib/core/scan_rules.dart`). The Dashboard, Hour meter and Dispenser
  litres photos are taken with the app's own camera:
  * a box on the screen – only the text inside it is read;
  * the phone reads about three times a second; every other look is on a softer copy, so the segments of LED / LCD digits join;
  * the reading is shown big as it is read;
  * the photo is taken **by itself** when the same number was seen again and again – twice when it fits the last reading or
    litres × rate = amount agreed, else three times. One wrong look is never taken;
  * the round button takes the photo at any time; the light is for a dark cabin or the night;
  * the phone's camera app is used as before when the camera cannot be opened in the app.
* **The rules** (`lib/core/ocr_read.dart`):
  * the digit after the point is kept, also when the reader gives it apart (45173.4, not 45173);
  * digits read apart (45 173) or as letters (D, Q → 0; G, b → 6; g, q → 9; T → 7);
  * a dispenser's points not seen (472500 / 5000 / 9450 → ₹ 4725.00 = 50.00 L × ₹ 94.50 – two decimals as a display shows);
  * a tanker bill in KL read as it is.
* **The Hour meter photo** (with Mechanical update-139): a machinery measured by **KM and Hrs** has a 5th photo. The Dashboard photo
  gives the KM, the Hour meter photo gives the Hrs. A machinery with one reading keeps the 4 photos.

**Version 3.28.0 (20-10-2026: "ata aplela app madhe ocr jodaych aahe mhanje google gemini api nahi ani te ocr khup fast asawi";
his choices: the Diesel Issue photos and the Diesel Inward bill; the web keeps its Gemini):** **the phone reads the photos itself**
(Google ML Kit text recognition, on the phone – no internet, nothing paid, no Gemini; `lib/core/ocr.dart`, the rules in
`lib/core/ocr_read.dart`):
* **Diesel Issue – Dashboard photo → KM / Hrs:** the number that fits the machinery's last reading (not below it, not more than it
  can run since then – the server's own rule); the tenth digit in another colour is understood. No last reading: one clear long
  number only. **Dispenser photo → Litres:** litres × rate = amount picks the litres; else the number by Litre / Volume / Qty.
* **Diesel Inward – bill copy (camera or gallery) → Bill No., Litres, Rate** (litres × rate = amount; a tanker's KL and ₹ per KL
  become litres). A line under the copies says what was read.
* Only empty boxes are filled (or ones the phone filled); a filled box is blue – "check it"; a number that does not fit is not
  put. The computer app (Windows) has no such reader: there the Diesel Issue photos are read by the server's AI, as on the web.

**Version 3.27.0 (20-10-2026: "ॲप उघडायला Fingerprint / Face lock … KR PERFECT"; his choices: for everyone, on by itself, asked
again after a minute away):** **the app lock** (`lib/core/applock.dart`, `lib/core/lock_gate.dart`, `lib/screens/lock.dart`):
* The app opens with a kept sign-in → **"RCL ERP is locked"** and the phone's own box at once: **fingerprint / face – or the phone's
  PIN / pattern** (Android BiometricPrompt; iPhone Face ID / Touch ID; the computer app Windows Hello). Nothing of the ERP is seen
  before. Not him / cancelled → still locked, **Unlock** asks again.
* **More than a minute away** (another app, the screen off) → locked again when the app comes back (also over a call's green bar;
  the call itself goes on). A password typed just now is not asked again. It cannot be switched off.
* A phone with **no screen lock** at all is not stopped (the work at the sites goes on): a red line asks to set a PIN / pattern /
  fingerprint. The fingerprint / face never leaves the phone – nothing goes to the server.
* Android 7 or newer (local_auth); the app's Android window is a FragmentActivity with the AppCompat themes.

**Version 3.26.0 (19-10-2026, with Mechanical update-137: "JR SAMAJ EK USER APP WAR AAHE ANI EK USER WEB WAR TRI SUDHA CONNECT HOYLA HAW
TE PN PROPER" – "SAGLE KAHI KARTA YAW", Android first):** **calls between the app and the web** (the web's screen share, spoken by the
app – the same server actions rtcUsers / rtcSend / rtcMissed / rtcWa and the heartbeat "sync" {r}; `lib/core/rtc.dart`):
* **Home → the call button** (a number on it = missed calls): who is at the app now (as the web's list), missed calls with **Call
  back**; **Voice call · Video call · My screen** → **Call** (one person; the web joins the app's call, the app joins a web call of up
  to 3).
* **A call comes in** (from the web or another phone, while the app is open): its own screen over the app, the phone's ringtone –
  **Accept · Decline · Reply** (the web's three short replies). Answered on his other device → it stops here.
* **The call:** the other's screen or back camera big (pinch to zoom), the faces in a row (his and mine – "You"), the time and the way
  (direct / relay), the page he is on; **Mute · Camera** (front / back, light) **· Screen** (the phone's own screen – Android asks
  "Start now") **· Chat** (text and photos) **· More** (speaker / earpiece, low data) **· End**. **Back keeps the call on** – a green bar
  on top of the app goes back to it; the notification "Call is on" keeps the voice (and the screen) going while another app is open.
* The pictures as on the web (update-136): a screen sharp, a camera smooth, the voice first; low data by itself on a poor network.
* Not yet: the ring while the app is closed (Firebase – the next step); the iPhone and the computer app have no calls yet.

**Version 3.25.0 (19-10-2026, with Mechanical update-134: "super admin user ni kelelI konti hi entry mg ti save aso approval
madhe aso ki retuen aso ki reject aso konti hi entry delet kru shakel … single date or ya period wise"):**
* **Diesel Issue ⋮ → Delete entries – Super Admin** (the Super Admin only): a date or From – To, who entered it, a machinery → the
  saved entries and the ones waiting for verification / returned / rejected, each with a tick → **Delete ticked** (all together or
  none; one of a submitted RA Bill or a closed month cannot be ticked – it says why). **Deleted entries** are kept whole → **Bring
  back ticked** (the same entry, its ID; checked again). The same server actions as the web (superDelList / superDelete /
  superRestore).

**Version 3.24.0 (19-10-2026, with Mechanical update-133: "jewa app la update detos n tya madhe kay new ale he 3 language madhe
dakhaw … next time update pasun", "je boq bantat je amendment bante tya warti work order number date he sagle yeu de … proper
amendment watayla haw"):**
* **The update question shows what is new** in the update in English, मराठी and हिंदी (the release's notes between
  `<!-- rcl-new -->` and `<!-- /rcl-new -->`, written by the release; shown as written, whatever language is chosen). A phone still
  on 3.23.0 shows only the name for the update to 3.24.0 – from 3.24.0 on, every update says what is new.
* **Vendor BOQ → Print:** the work order number and date on top. **An amendment prints as an amendment letter**: To the vendor
  (address, contact), Subject, Reference (the work order of the BOQ), "with effect from", Annexure-I with each machinery's earlier
  rate (till the day before) and the new rate, the vendor's details, all versions, "For and on behalf of …", accepted by the vendor.

**Version 3.23.0 (19-10-2026, with Mechanical update-132: "mala disayla haw old kay hot nantr amendment zali kadhi … boq period wise
ani vehicle wise"):**
* **Vendor BOQ → a vendor → "Rate history – machinery-wise":** for each machinery, period by period (from – to), the rate, which
  BOQ or amendment gave it (with the work order), and what changed ("Changed – was …"); the old rate ends the day before an
  amendment starts – exactly the rates the bills take.
* **Make amendment** from any date on or after the BOQ start – also after the BOQ ends (that machinery goes on at the new rate; the
  others stay as they are). Keep only the machinery whose rate changes.

**Version 3.22.1 (19-10-2026, with Mechanical update-131: "send any way he option nko aahe chukicha data approval sathi gelach nahi
pahije … user correct krel tya nantr … send hou shakel"):**
* **No "Send again anyway":** an entry going for approval with a reading that does not fit is a mistake – said in full (the row,
  the fill before or after it and its date); it is corrected first ("Open & correct"), then sent. Nothing wrong goes for approval.

**Version 3.22.0 (19-10-2026, with Mechanical update-130: "jy entry pathwale hote te mala open krun edit pn krta yaw kay kuth
chukley te pn samjayla haw"):**
* **Open & correct:** his own Rejected or Returned **Diesel Issue** entry (One entry, Multiple entries by date or by machinery)
  opens in the app's own form it was made in, as it was sent: on top why it came back and what is wrong now; the wrong rows
  marked with the reason. He corrects it and presses **Send again (VF-…)**: he writes what he corrected; it goes to
  verification again – the same request, from level 1 – and is saved when approved. Still wrong: marked again, nothing sent.
  The photos sent with one entry stay with it. **Stop correcting** leaves it as it was. "Send again" (as it was) stays too.
* **Approvals:** a corrected entry shows **Corrected by …** with what changed (before → after); its steps list the changes.

**Version 3.21.1 (19-10-2026, with Mechanical update-128: "ata user prt tya entry krt basnar nahi … jyana return zaley tith tyana
option asel send to approval or verification data loss nko"):**
* **Send again:** an entry of his that was Rejected, or Returned (approved, but the save refused it), shows why it was not saved
  and a **Send again** button (in "My entries in verification" and in Approvals); **Send all again (n)** sends all of them. He
  writes why; the entry goes to verification again exactly as it was sent (the same lines and photos), from level 1 – nothing is
  typed again. Mechanical checks it as a save first: one that would be refused again is told and stays as it is (nothing lost).
* **Warnings, not mistakes** (with Mechanical update-129): when the save only has warnings (e.g. a KM / Hrs reading lower than
  the last one), they are listed – "Please check – warnings, not mistakes" – and **Send again anyway** sends the entry with them
  confirmed (as "Save anyway" on the web); Cancel changes nothing. A mistake is said in full and is never passed.

**Version 3.21.0 (19-10-2026, with Mechanical update-126: "dashbord war opening closing received je numbers … kuth hi click kel ki
tyanchi entryies open hotil ek mast motha dialogbox … fkt show hotil"):**
* **Every number of the Diesel dashboard can be tapped:** Opening stock, Received, Issued, Closing stock, Stock now, Issued
  today, Machines fuelled, Issue entries, Average per entry. A tap opens a big sheet with the entries behind that number. It is
  only shown; nothing can be changed there. The big number on the sheet is the number on the card.
  * Opening / Closing stock: each diesel place, with Opening + Received + From another place − Sent − Issued = Closing.
  * Stock now: each place, with its tank size and how full it is.
  * Received: the Diesel Inward entries of the dates. An opening stock entered on or before the start date is part of the
    opening, as the server counts it.
  * Issued / Issue entries / Average: the Diesel Issue entries of the dates. Issued today: today's entries. Machines fuelled:
    machine by machine.
* The rules are in `numDetail` (`lib/core/dash.dart`), the same as the web's box (`kdBuild`). The sheet is `_numSheet` in
  `lib/screens/dashboard.dart`.
* The same server actions as the pages (getInwards, getDieselIssues), so the same access: a person without that page is told
  so in the sheet.

**Version 3.20.1 (18-10-2026, with the Portal's "a sign-in stays until Sign out": "app madhun pn auto log out nko aahe"):**
* **No sign-out by itself.** The Portal now keeps a sign-in until "Sign out" (no 6 hours, no 30 days). The app already renews
  its Mechanical and Store sign-ins from it by itself.
* **No network when the app opens, or while a site opens** (or the server is not reached – 502 / 503 / 504): before, the app
  showed the sign-in (the kept sign-in stayed, but it looked like a log-out). Now it shows **"No connection – you are still
  signed in"**. It tries again by itself every 10 seconds, and at once with **Try again** (`Stage.waiting`, `Session.tryAgain`,
  the `Waiting` screen in `lib/main.dart`).
* The sign-in screen shows only when the Portal says it does not know him any more: "Sign out", or the Super Admin switched him
  off or gave him a new password. That is as before.

**Version 3.20.0 (18-10-2026, with Mechanical update-124: "tax invoice war debit as nko … fkt month ani tya month chi
amount"):**
* **The party's Tax Invoice** of a bill made from now on (Make Bill marks it, `txNet`) shows:
  * each vehicle "FOR THE MONTH OF SEPTEMBER 2026" (or "FOR THE PERIOD …" when the bill is not one whole month);
  * its amount AFTER its own diesel debit;
  * no hours, days, rate or diesel line;
  * GST on that amount, and no TDS (that is on the Abstract).
* The Abstract, the Debit Note and every figure are as before.
* A bill made before (RCL Drive) keeps its papers exactly as they were.
* The web's own code (`txPeriod`, `taxInvoiceHtml`) is ported in `lib/core/bill.dart` and checked against it to the character:
  the new papers, and the papers of the same bills without the mark.

**Version 3.19.1 (17-10-2026: "android warti app updet krtana khup slow hote te speed up kr"; with Mechanical update-123):**
* **A smaller Android update.** The APK was 95 MB:
  * 18 MB were the emulators' part (x86_64) of ML Kit – of no use on a phone;
  * every phone also downloaded both the 32-bit and the 64-bit parts.
* Now the build keeps only the phones' processors (`ndk.abiFilters`), and the release also carries **one APK per processor**
  (`rcl-erp-<v>-<b>.arm64-v8a.apk` / `.armeabi-v7a.apk`, the same version code, their fingerprints in "apk").
* The app's update downloads **only its own** file (`appAbi`, `parseRelease`). The file for every phone stays for the first install
  and for the apps before 3.19.1: it is uploaded first and its name sorts first, so they take it as before.
* **Company & site** (Admin) no longer has the opening film's link and tick, as the web (Mechanical update-123: the film is gone).
  The values the server keeps go back unchanged.

**Version 3.19.0 (17-10-2026: "windows and ios app banaw direct app ya windows war chaltil browser open krnechi garaj nahi updet pn
in app ch yeil"):** **the Windows app** – the same app on a computer (Windows 10 / 11, 64-bit), no browser: the same sign-in,
screens, server actions, checks and access.
* **Install:** the file **RCL-ERP-Setup-<version>-<build>.exe** of the newest GitHub Release (next to the APK) – installed for the
  person signed in to Windows (no administrator), RCL ERP in the Start menu and on the Desktop. The setup is not signed with a
  code-signing certificate (none bought): the first time Windows says "Windows protected your PC" → **More info → Run anyway**.
* **Update from inside the app** (Me → Check Update, or the green bar on Home): the setup of the newest release is downloaded, its
  fingerprint (SHA-256, "win" in the release's data line) checked, then run – it closes the app, puts the new version in its
  place and opens it again; the sign-in and settings stay.
* **What a computer does differently:** no QR scanner and no number plate photo (the phone's live camera and ML Kit); a photo
  (the 4 of a Diesel Issue, a bill copy) is **chosen from a file** – as the web does on a computer – and gets the same band (date,
  time, place: the computer's location must be on, as for the web); a made file (Excel, CSV) is **saved in Downloads** and opened
  (as the web's download, "name (2).xlsx" when one is there); printing is the page's own (the computer's printers or "Save as
  PDF"); a list is also dragged with the mouse (and pulled down to refresh). The window opens tall like the phone's screen, in the
  middle of the screen; it can be made bigger, never smaller than a small phone.
* Built by GitHub Actions on Windows (job **windows** of build.yml: `flutter build windows`, the Visual C++ files next to the app,
  Inno Setup – `windows/installer.iss`, `tool/windows_setup.ps1`); the release builds it with the Android app and publishes both
  in the same release (if only the Windows part fails, Android is still released). `windows/` was made by `flutter create` and
  `tool/patch_platforms.py --windows` (name rcl_erp.exe, company and product, the window); the icon is the app's.
* **iPhone:** built on every push without signing (job **ios** – the check that it builds). Apple lets an iPhone app be installed
  and updated only through TestFlight / the App Store: that needs the company's (or the owner's) **Apple Developer account**
  (99 USD a year); then the build signs it and sends it to TestFlight, and the update comes through TestFlight by itself.

**Version 3.18.2 (17-10-2026):** the **QR scanner** of a machinery label (Home → the scan button) is the app's own live scanner –
the camera's picture with a square; a QR code in it is read at once, nothing to press (before, the phone's camera opened to take a
photo); the torch for a dark place; Back closes it. The code is read on the phone (mobile_scanner, ML Kit) – nothing is sent.

**Version 3.18.1 (17-10-2026, with Mechanical update-121):** the water tanker Excel (Edit Log Book → a tanker → Export / Import
Excel) is of **every water tanker of every agency**, not of the one open: Export – the trips of all of them in the dates, 100 empty
lines whose VEHICLE NO is picked from the list of tankers (a new tanker set to Format I is in it) and whose agency comes by itself,
Shift on every line; Import – each line its own VEHICLE NO (a line without one: "Fix the file first", nothing imported).

**Version 3.18.0 (17-10-2026, the last part of the whole web in the app):** **no web page anywhere in the app** – every page of
the web is the app's own screen. Gone: Me → "Full web ERP", the web view that loaded in the background at the start, and the web
page a module or a report fell back to (every module and every report has its own screen now). The only web view left prints
what the app made (a report, a bill, a Log Book page → PDF).

**Version 3.17.0 (17-10-2026, part 16 of the whole web in the app):** the Portal's **Super Admin** console in the app's own
screens (Me → **Super Admin**, for the Super Admin only) – the same Portal actions (`/api/admin`), checks and words:
**Users & Access** (one site at a time: every user with No access / User / Admin for each module; a user added with a one-time
password, switched off, given a new one-time password; his **pages** in Mechanical – Edit / View / No access, kept in Mechanical –
and in the Store), **Sites** (name, company, Active / Closed; **Diesel places** with the tank size and the stock now; **New site** –
the checklist the system works through until Ready: the key in Vercel, Mechanical's SQL copied, the Supabase links; a Closed site
deleted with its code typed again – its data stays in its own database), **Companies** (one no site belongs to can be deleted),
**Modules** (Live / Off and the link; one that is Off deleted with its key typed again – never Mechanical), **Activity** (the last
200). A Portal sign-in that ended goes back to the sign-in. His own password: My settings → Change password (as the Portal's "My
account").

**Version 3.16.0 (17-10-2026, part 15 of the whole web in the app):** the web's **help** on every screen of the app, in its own
words (`assets/help/web_help.json`): every red message – a toast, a red box, a "Nothing saved / Fix the file first" message, a
question that says "anyway" – has **Help**: what is wrong and what to do (the web's first three rules that know the message, else
its general one), in English / मराठी / हिंदी, and **Ask the assistant about this** when the AI service is set up; every page has its
**?** (About this page – what it is for, what the app checks / how its figures come; on Entries and the Log Book: ⋮ → About this
page).

**Version 3.15.0 (17-10-2026, part 14 of the whole web in the app):** the web's **assistant ("Ask")** in the app's own screen
(Home → **Ask**, next to the site), its working the web's own: the **⚡ questions** the app answers itself (the daily summary, the Log Book
entries still pending, yesterday's / today's diesel and to whom, the stock, those over the standard); a **typed question** the app
understands by itself (diesel, pending, stock, average, work, the last reading – in English, मराठी, हिंदी, also Marathi in English
letters; the machinery and the dates found in the words); an **entry from words** ("8511 ला 60 लिटर diesel दे, km 148200",
"EX-200 आज idle") – shown with Save / Open in the form / Cancel, saved **only** by his Save or "हो", through the app's own save and
checks (his access; "check the reading – Save anyway"); half said → it asks, and the next words complete it; otherwise the **AI
service** (getAiReply) with the day's figures, its look-ups run with his own sign-in, "Looked up …" under the answer, the page
buttons of an answer opening the app's screens; when the service fails, the app's own best answer or the guide of the page that
fits; **the daily summary once a day** (a red dot on Ask; Settings → Daily summary); the Admin's **Test the AI service**; the
**voice** – 🔊 on an answer says it aloud, the microphone starts a talk (he speaks in मराठी / हिंदी / English, it answers aloud and
listens again; "थांब", Stop or three silences end it; Settings → Speak the answer aloud).
The web's **help** – what every page is for and the help for every error message, in three languages – is in the app as the
web's own words (`assets/help/web_help.json`, made by `tool/web_help.js` from the web page).

**Version 3.14.0 (16-10-2026, part 13 of the whole web in the app):** the web's remaining pieces of the diesel pages, Settings and
Administration: the **diesel history of a machinery** while a Diesel Issue is filled (its last fills, last reading – the hint of
the reading box –, this month; the last fill's driver in an empty Driver box; the "last fill" line of each row of "one date – many
machinery"); **the photos of a saved fill** (large, when, where – the map); a **transfer's stock** of From and To, after the
litres; **Settings**: Log Book list shows (2 / 7 / 30 days), the page to open after sign-in (it opens by itself), my last
sign-ins, back to the usual settings; **the notice of the site** on Home; **Administration**: the faults of the app (listed,
emptied – the app's own faults are reported there too) and the backup to Google Sheet; **a machinery label scanned in the app**
(Home → the QR button): Diesel Issue with the machinery in it, Log Book entry, its diesel ledger; **Search** (Home → 🔍, the web's
Ctrl + K): pages, quick actions, machinery, owners, the server's entries and the Store's items – the web's own matcher (a spelling
mistake allowed only when nothing is found, "Did you mean …"), each result opening the app's screen with the web's filter.

**Version 3.13.0 (16-10-2026, part 12 of the whole web in the app):** the other **Excel imports** and the **QR labels**, as the web
does them: **Asset Master → ⋮ Import from Excel** (for Edit: the tab "Master", the columns by their names, N/A and Lifetime papers,
the dates; checked by the server – the rows with a mistake listed – "Import this file?", then saved) and **QR labels** (all the
machinery on site today, or one; the web's QR code of the Mechanical link, 12 labels on an A4 page, printed); **Vehicle
Compliance → ⋮ Import Excel** (the paper dates checked, the changes asked, saved); a **water tanker's Edit Log Book → Export
Excel** (now the web's own file: its 100 empty lines and the Shift drop-down) and **Import Excel** (checkTankerImport,
importTankerTrips); the **Store's Item Master → Import from Excel** (the Store Admin: every row checked – new, already there, a
near name to confirm with "Different item – add it", a mistake – then imported) and **Import template**.

**Version 3.12.0 (16-10-2026, part 11 of the whole web in the app):** the rest of the **Log Book** (Log Book → ⋮) in the app's own
screens: **Log Book – all dates** (the web's list with its filters – dates, the "Last N days" button, machinery, shift, and the
rest under "More filters"; the period's totals; **Print** of the list), the two **Exports** (one date – many machinery, one
machinery – many dates: the web's files cell by cell, with the Total formulas and the drop-downs), **Import from Excel** (for
Edit: the file read as the web reads it, every row checked by the server – checkLogImport / checkTankerImport, the rows already in
the Log Book shown with "overwrite or keep" – then importLogBook / importTankerTrips) and the two **templates** (the web's
200-line files with the machinery of the site on a hidden tab).

**Version 3.11.0 (16-10-2026, part 10 of the whole web in the app):** the rest of the **diesel pages** (Entries → Diesel Issue /
Diesel Inward / Transfer → ⋮) in the app's own screens: **All dates & Export** (the web's list with its filters – dates, Today /
Yesterday / Last 7 days / This month, and the page's own filters under "More filters"; the server's totals; on Diesel Issue each
entry's % of the total and "% by machinery"; Export to Excel – the web's file), **Import from Excel** (an .xlsx or .csv from the
phone, read as the web's library reads it; every row checked ✓ / ✗ – "Fix the file first" or "Import N rows"; all rows saved or
none, by the server), **Download template** (the web's file) and **Multiple entries** (Transfer: rows → saveTransferBulk;
Diesel Issue: one date – many machinery → saveDieselBulk with its "Please check these rows" / Save all anyway, and one machinery –
many dates → importDiesel, with the running stock as on the web). An old .xls is not read: "save it as .xlsx".

**Version 3.10.0 (16-10-2026, part 9 of the whole web in the app):** **Store** (Home → Store) in the app's own screens – its own
sign-in through the Portal (a ticket for the Store, used once), by the pages the Portal gave: the **Dashboard** (items, active,
inactive, categories, added this month; recently added; items by category) and the **Item Master** of this site (search,
category, status; + Add item – the name checked while typing, a proper name suggested, the same name refused, a near name asked
"is it the same item?", a near category asked; Edit / Delete by the Store Admin; Export to Excel).

**Version 3.9.0 (16-10-2026, part 8 of the whole web in the app):** **Administration** (Home → Administration, Admin only) in
the app's own screens: **Users & Access** (every user and his access per page – Edit / View / No access; read only once the
Super Admin gives users and access, else add a user, change one, a one-time password, set a whole column; the Access report and
its full list as a file), **Company & site**, the **Rules of this site** (days back, the notice, the shift hours), **Screen share
– who may use it**, the **Activity Log** (dates, user, module, action, record / text; what changed, field by field), the
**Database check** and **Read Me** (drawn with the app's own widgets – headings, lists, tables, the SQL to copy, the first
Admin's SQL as it is typed); Approvals from here too. The same server actions as the web.

**Version 3.8.0 (16-10-2026, part 7 of the whole web in the app):** **Billing** (Home → Billing) in the app's own screens, each
by its access as the web's tabs: **Machinery Billing** – the period, the bill date, the name on the bill, the vendors and their
machinery (search, a vendor ticks all its machinery), one bill per vendor or per machinery; **Build bills** works every bill out
on the phone with the web's own rules (the Log Book, the diesel and the BOQ of each date – per day / KM / trip / night trip /
hour slabs / month / item-wise / no BOQ, diesel debited or above the standard, the last fill still in the tank, a final bill),
the warnings to check, Idle days Paid / Not paid, the diesel rate of a bill, the other deduction and its reason, debit notes and
corrections of earlier bills to tick, the RA bill number; **Papers** / **Preview** – the Abstract of Bill, Tax Invoice, GST
declaration and Debit Note to the character of the web, with the Log Book after them, each bill fitted to one A4 page; **Verify &
Submit** (the server's checks ✔ ⚠ ✖, already-submitted bills kept as a revision or a new number), then the bills as saved open to
print; Company details; the Admin's Month close. **RCL Drive** – the saved bills (View / Print with the Log Book, the Log Book,
Delete by Admin) and debit notes (View / Print, Cancel by Admin, the diesel note of each bill), **+ New Debit Note** from the
Log Book entries charged to a party. **Bill Summary** (Net Payable month-wise / Detail), **Machinery Payments** (payment or
opening balance, edit, delete, the vendor's balance), **Vendor Ledger** and **Vendor Outstanding** – Print and Excel on the phone.
The Log Book print is now fitted to one page as on the web too. The same server actions as the web.

**Version 3.7.0 (16-10-2026, part 6 of the whole web in the app):** **Breakdown** (Home → Maintenance) in the app's own screen:
the daily machinery status – every machinery on site on a date (Own / Rental / Hired / Other, search), Working or Breakdown with
its reason (a list to pick from) and a remark, since when and for how many days (the breakdowns carried from the last saved day);
Submit / Save changes, Delete this day, Print; the saved days (tap one to open it); the period report – breakdown days per
machinery, per owner or owner → machinery, with when and why, Print and Excel. The same server actions as the web.

**Version 3.6.0 (16-10-2026, part 5 of the whole web in the app):** **Edit Log Book** (Log Book → ⋮) in the app's own screen: a
machinery and dates (Yesterday / This month / Last month) – all its entries as cards, worked out live (total, opening / issued /
consumed / closing diesel); a changed Close moves the next Start; red cards say what is wrong ("Use it"); + Add row (the first free
date, or the Night / Day of the ticked dates), Add all missing dates, + work in this shift (Bucket, then Breaker), ½ day, the way,
the Item-wise BOQ box, the opening diesel of the 1st, dates of a submitted RA Bill shown and not changed, Delete; **Save changes**
sends the whole lot once (saveLogBulk). A **water tanker** opens as its trips, one card each (saveTankerRange), with Export Excel.
**Print Log Book** – the site's monthly Log Book + bill in each machinery's format (A–I), the same sheets as the web prints (the
diesel rate of the print can be typed; portrait / landscape) – from Edit Log Book and from the Log Book of a day; **View format** on
Log Book Format prints a format with SAMPLE lines. Still to come: Import Excel (trips, entries) – with the other imports.

**Version 3.5.0 (16-10-2026, part 4 of the whole web in the app):** the **Dashboard** (Reports → Dashboard) and **Tank Check**
(Log Book → ⋮) in the app's own screens. Dashboard – Diesel: the dates (Today … All dates, From – To), the **Daily report** (one day on
one page to print / PDF), opening / received / issued / closing / stock now, the tanks (live or the closing of the last date) and
**Tank size**, issued by ownership (tap: machine-wise with Print), Own vehicle compliance, the stock of each place and combined, in &
out by day, top machines, the day-wise stock (a place or all). Dashboard – Log Book: the four figures, machine-wise work (chips),
pending Log Book by machinery – a date opens its new entry. Tank Check: what the system says, measured or filled to full, the
difference, saved once; the checks, Delete. The same server actions as the web.

**Version 3.4.0 (16-10-2026, part 3 of the whole web in the app):** **Machinery** (Home) – the web's Master pages in the app's own
screens, by access: **Asset Master** (the list with its filters and "on site" dates, the vendor chips, papers; a machinery's details;
Add / Edit – the changes shown first, a new Number moves everything, "did it come back?", earlier periods, papers with Lifetime /
N/A –; Add multiple; several ticked: Assign vendor, Edit selected, Delete selected; Export to Excel, Print list, Asset list by date /
month / period), **Vendor Master** (the list, a vendor's form – the GST number's State and PAN, the IFSC's bank and branch –, a
rename, save all owners as vendors), **Vendor BOQ** (BOQs and amendments, the form with every rent type – hour slabs, Night trip,
Item-wise –, the vendor's machinery ticked, same terms for others, machinery without a BOQ, Rate check, Print), **Vehicle
Compliance** (the counts and chips, renew a paper, papers per type, Export Excel, the history) and **Log Book Format** (each
machinery's format, set several, a format's name). The same server actions and checks as the web. Still to come with later parts:
the Excel imports, QR labels, a Log Book format's sample print.

**Version 3.3.0 (16-10-2026, part 2 of the whole web in the app):** **Reports** in the app's own screens – Daily Inward & Issue,
Monthly Diesel Issue, Monthly Diesel & Average and the 12 diesel reports (Debit Recovery – its rates can be changed, Machinery Cost,
Diesel Cost, Purchase Register, Machinery Diesel Ledger, Diesel Watch, Owner / Vendor-wise, Type-wise, Stock Register, Month vs
Month, Tank Check, Actual vs Standard): the same filters and the same server report as the web, the figures as tiles, the
tables as the web draws them (sideways on the phone), **Excel** (every table a sheet, made on the phone) and **Print** (A4 as the
web, the company chosen on top, the signatures; a printer or "Save as PDF").

**Version 3.2.0 (16-10-2026, "purn web application completely app ui madhe … app madhe mala kuthunch web ui dista kama naye"):**
the first part of the whole web in the app's own screens – **Approvals**: the counts (waiting for you, sent back, waiting in all,
yours, the oldest), every request (when, who, which work, what it changes, its steps, waiting at whom / sent back / decided),
Approve / Send back / Reject one or several ticked at once, Answer and send again / Take back, Remind; the Super Admin's
**Verification rules** (works, levels of people, "only when", remind after). The same actions and checks as the web.

**Version 3.1.13 (16-10-2026, with Mechanical update-120 – "inward bill copy pn add krayche aahet … inward copy eka weli multiple
click krun save kru shakel user"):** New / Change Diesel Inward has **Bill copy**: "Take photo" (the camera, one after another) and
"Choose photos" (several at once from the gallery), up to 10; each made a JPG of at most 2000 px and sent at once (`inwardPhoto`),
✓ on its tile, ✕ takes it out, a tap shows it large. A change shows the copies the inward has (`getInwardPhotos`) and sends the
list only when it was changed. The details of an inward say how many copies it has. The web's words (Marathi / Hindi) copied again.

**Version 3.1.12 (16-10-2026, with Mechanical update-119 – a machinery on a site several times: "vehicle ali … inactive hote …
part ali … period wise active inactive haway"):** `Machine.onSite` counts its earlier periods on site too (Mechanical's `earlier`),
so a machinery that came back is offered again from the day it came back, and not on the days it was away.

**Version 3.1.11 (16-10-2026, with Mechanical update-118: "jewa t entry sent verification krel tyala pn samajayla haw konti entry
verification madhe aahe ani konte approval zale aahet … tyach reminder pn to pathau shakel"):**
* **My entries in verification** (`lib/screens/verify.dart`): on Home (all pages – waiting, sent back, approved today) and on the
  Diesel Issue / Inward / Transfer forms and the Log Book (that page's): Waiting / Sent back / Approved / Not saved; tap → each
  entry (at whom it waits, since when) with **Remind**, and **Remind all waiting**. The approver is told at once.
* The approver's phone: a notification for each reminder (`alertsFrom`: open app – the live tick; closed – Android every ~15 min).

**Version 3.1.10 (16-10-2026, with Mechanical update-117 – every site its own diesel places, set by the Super Admin in the
Portal: 18B's Camp Pump and the dispensers MH12ZE1739 / MH12WJ1381):** the app already takes the site's places from Mechanical
(every place list, the stock tiles on Home); now the Marathi word under each place on Home is its own (pump / dispenser / store –
`placeMr`, lib/core/kinds.dart) – before, every place other than the Dispenser said "store".

**Version 3.1.9 (16-10-2026: "vehicle select kel ki auto tyach km km+hrs trip je kay asel te auto select … perfect kam karyla haw"):**
the Log Book entry picks "Measured by" by itself, as the web does: the way of the machinery's last entry, else its Asset Master
unit, else its first way (`Machine.logWay`). It can still be changed (Idle, Holiday, Breakdown, a day on Time). Diesel Issue: by
itself since 3.1.8.

**Version 3.1.8 (15-10-2026: "number plate cha photo … auto number detect hoil manual pn krta yeil"; "km aahe hrs aahe ki km+hrs aahe he pn auto select asaw"; "eka khali ek ashi list … jyala jo access aahe tyala tech disel"; "jr revert zal tr mahesh la continue push notification jatil"):**
* Diesel Issue: **"Photo of the number plate"** – the phone reads it (Google ML Kit, on the phone: no internet, nothing paid) and
  picks the machinery of the Asset Master on site that day (`lib/core/plate.dart`: two lines, letters the camera mixes up, one
  letter wrong). Several alike → he picks among them; none → he is told and picks as before.
* Diesel Issue: KM / Hrs / KM + Hrs **by itself** from the Asset Master (`Machine.dieselWay`); only "Meter not working".
* The save button says **"Send to verification"** when the Super Admin's rule applies to him (Mechanical update-116, getInit
  "flow"); else "Save …".
* **Entries**: a list one under the other of the pages he may open – 1. Diesel Issue 2. Diesel Inward 3. Transfer 4. Log Book.
* **Reports**: every report of the web he may open (Dashboard, the diesel reports, Bill Summary, Vendor Ledger / Outstanding).
* **Notifications** on the phone (`lib/core/alerts.dart`): something new waits for him to approve (once); an entry of his sent
  back with a question (again every 30 minutes until he answers). Also with the app closed: Android asks about every 15 minutes
  (an Android alarm). The phone asks to allow notifications once.

**Version 3.1.7 (15-10-2026: verification of every work – Mechanical update-114; a machinery that left the site – update-115; "app madhe live sync haway … app refresh kraychi kahich garaj nahi"):**
* An entry of a work the Super Admin put under verification comes back "Sent for verification to … – VF-00001": shown in green,
  the form is emptied (an edit is closed) – nothing is saved until it is approved (`Api.isSent`, code `sent`, never sent again).
* **Approvals** in Me for everybody (the web's Approvals page in the app: approve one or several, the Super Admin's rules), with
  the number waiting for him – also on the Me tab.
* **Live**: while the app is on the screen it asks Mechanical every 15 s what changed (`Session.liveTick`, the web's "sync"):
  Home, Entries and the Log Book load again by themselves; a new machinery (Asset Master) or stock comes in; the Approvals count.
  Nothing is asked in the background.
* **No network**: a NEW diesel entry or Log Book entry that got no answer may be **kept on the phone**; it is sent by itself when
  the network is back – with the save number of the first try, so it is saved once. Me → **Waiting on this phone** shows them; one
  the server refuses stays there with its words until it is deleted. (`Session.keepEntry` / `sendKept`.)
* The machinery picker offers only the machinery **on the site on the entry's date** (from Active From until the day before
  Inactive From – as the server); the Home count too.

**Version 3.1.6 (15-10-2026: "app madhe mala language change ha option hawa aahe all site user sathi hindi marathi english … purn app tyach language madhe asel error suggestions pn tyach language madhe"):** Me → My settings → **App language**: मराठी / हिंदी / English. The whole app is shown in it – titles, buttons, hints, messages, the servers' errors – and the web pages inside the app too. It is kept with his account: the same on the web and at all his sites (Mechanical update-112), and on the phone for the next start (the sign-in screen too). Not chosen yet: the app as before (English with the Marathi line). The code stays English: `lib/core/lang.dart` turns what is shown from `assets/i18n/web_<lang>.json` (the web's words, the server's messages) and `assets/i18n/app_<lang>.json` (the app's own); `lib/ui/t.dart` is the app's `Text` (every screen imports material without its Text), `MrLine` the Marathi second line; strings given to Flutter's own widgets (hints, labels, tooltips, the bottom menu) go through `tr()`, two-language messages through `bi()`. Photos' printed stamps stay English.

**Version 3.1.5 (15-10-2026: "super admin new user banwel test password dila … user la first time swatacha pn banwaycha asel tr to app madhun pn banau shakel"):** the first sign-in with the password the Super Admin gave (a new user, or a one-time password) no longer sends the person to the web: the same screen asks for the given password and his new password twice (English + Marathi), the Portal checks it and its rules, and the app opens. Opened again before it is set: the same screen; "Back to sign in" signs out.

**Version 3.1.4 (14-10-2026: "user la pn disayla haw tyan approval sathi kay pathwale ahe … pending … milale"):** Me → **Approvals** opens the web's Approvals page in the app: a user sees the changes he sent (waiting / approved – saved / rejected with the reason); the Super Admin approves or rejects there. Shown to the Super Admin and to a user who may change Log Book or diesel. The notifications themselves are the web's (browser / installed web app); this app has no push service of its own yet. **Day / Night by the time** (asked the same day): a new diesel issue, transfer, Log Book entry or water-tanker trip starts with Day (8 AM – 8 PM) or Night, by the site's hours (web → Settings → Rules of the site); "My usual shift" still wins (its empty choice is now "Automatic"); the shift can be changed by hand.

**Version 3.1.3 (14-10-2026: "bill entry change fkt super admin change kru shakel … user pn change kru shakel but approval tewach hoil jewa super admin approval deil"):** an entry of a submitted bill. The Super Admin (his Portal ticket says so) changes it on the phone too – Mechanical saves it, and the next bill of the vendor takes the difference. Anybody else: the save is refused as before, and the phone now asks "send it to the Super Admin?" with a reason (`Api.askApproval` → `sendChangeRequest`, the same as the web page); it is saved only when he approves it (Mechanical → Approvals). A Log Book entry or diesel issue of a bill can be opened again on the phone (the note under it says so). Tests: `session_test.dart` (sent with a reason / not sent / the Super Admin is not asked).

**Version 3.1.2 (14-10-2026: "super admin la pages … disle pahijet"):** the Super Admin signs in on the phone too and opens every
site's modules as Admin (the Portal lists them all for him); before, the app sent him to the Portal.

**Version 3.1.1 (14-10-2026: "ekach date madhe multiple entry … pratek entry seprate asawi … edit delete pn asaw"):**
* A water tanker's Log Book entry is a **card per trip** (Trip 1, Trip 2 …: challan, dispatch – unload, chainage, use for), each
  with **Change** / **Delete** (`tripsOfRow`, `deleteTrip`); an entry made before trip by trip is read as its trips (as the web).
* The tanker screen: a saved trip can be **changed** (its shift too) – `updateTankerTrip` (web update-105).
* The web's page is switched without eval (`window.rclGo`, web update-104) – the Admin's faults list no longer gets
  "Security policy … eval" from the app.

**Version 3.1 (14-10-2026: "log book war loading, errors, web UI nko … dashboard photo reading auto … user settings"):**
* **Log Book on the phone** (`lib/screens/logbook.dart`): the day's entries, the machinery still without one, a new entry
  in every way (Start from the last entry, Time with split timings and break, Trip, Day, Idle / Holiday / Breakdown, No
  reading with the estimate, a new meter, ½ day, the format's challan / particular / chainage, Item-wise BOQ pick or split,
  Debit to, opening diesel of a first entry), change and delete, and a water tanker trip by trip – the web's own actions.
* **Diesel Issue**: the dashboard photo fills the reading and the dispenser photo the litres (the AI, `getMeterReading`, as
  the web); an entry can be changed or deleted from its details.
* **My settings** (`lib/screens/settings.dart`): default site (the Portal's start), usual shift, usual diesel place, Log Book
  usual way, size of the text, mobile number, photo, password – the same settings as the web.
* **No web page in the app** (3.18.0, asked 16-10-2026: "app madhe mala kuthunch web ui dista kama naye"): every page of the
  web is the app's own screen, with the same server actions, checks and access. The only web view left prints a page the app
  made itself (`lib/web/print_view.dart` – a report, a bill, a Log Book page to PDF).
* 3D pictures: Microsoft Fluent Emoji (MIT, `assets/icons3d/LICENSE-fluentui-emoji.txt`). The Rachana logo is the picture the
  web ERP shows (fetched once by the build, `assets/brand/`).
* **Update from inside the app** (asked 14-10-2026: "git release madhe apk theun de"): the newest **GitHub Release** of this
  repository.
  * The release carries the APK, and its notes carry the build number and the SHA-256.
  * The app downloads the APK and checks the fingerprint. Android then installs it only if it carries the same signature.
  * (3.19.1) A phone takes its own processor's APK (`.arm64-v8a.apk` / `.armeabi-v7a.apk`, fingerprint in "apk") – about
    half the size; a release without them: the APK for every phone.
  * Windows (3.19.0): the release's setup (.exe) and its own fingerprint ("win"); the setup closes the app and opens the new one.
  * iPhone: the App Store / TestFlight (27-11-2026, `appstore.yml` – see "App Store – iPhone"); the app itself downloads nothing on an iPhone.

## Build
GitHub Actions (`.github/workflows/build.yml`) runs on every push:
* `flutter analyze` and the tests;
* pictures of the screens (saved in the branch `screens/<branch>`);
* an Android file for checking (artifact **android-apk**, debug-signed);
* (3.19.0) the Windows app and its setup (job **windows**, artifact **windows-setup**) and the iPhone app without signing (job
  **ios**).

The first run makes the `android/` and `ios/` folders and saves them in the branch.

## Code
| Part | File |
|---|---|
| The Portal and Mechanical (sign-in, ticket, actions) | `lib/core/api.dart` |
| Person, sites, access, the site's lists | `lib/core/session.dart` |
| The 4 photos (camera, location, the printed band) | `lib/core/photo.dart` |
| Screens | `lib/screens/` (login, site_pick, shell, home, entries, forms, reports, me), `lib/main.dart` (opening) |
| Printing and the files the app makes (no web page) | `lib/web/print_view.dart`, `lib/web/files.dart` |
| Design | `lib/ui/theme.dart`, `lib/ui/brand.dart` (backgrounds, Rachana mark and logo), `lib/ui/widgets.dart` |
| Tests | `test/`, with pretend servers in `test/fake_server.dart` |

Fonts: Rubik and Noto Sans Devanagari (SIL Open Font License, `assets/fonts/OFL-*.txt`).

## Beta versions and "Give to everybody" (02-11-2026)
* **`beta.yml`** (branch `beta`; started by the Portal → Versions → **New beta version**, or Actions → beta → Run workflow): a GitHub
  **pre-release** – the exact commit of each web module's branch `beta` (in its hidden line, `web`), the signed app when this branch
  changed since the newest version with an app (the same steps and key as `release.yml`; it never makes a key), what is new
  (`WHATS_NEW.txt`, English / मराठी / हिंदी), the testers' phones told (`rcl-app-update-beta`). The app unchanged: a version of the
  web only (no app – no phone updates).
* **Give to everybody** (the Portal): each web module's `main` moved forward to the tested commit (Vercel puts it live), this
  repository's `main` too, the release made the stable one ("latest" when it has an app), then **`tell.yml`** tells every phone.
* **`tell.yml`**: `version`, `build`, `topic` (`rcl-app-update` or `rcl-app-update-beta`) → `tool/fcm_topic.sh`.
* Both workflows must be on `main` once (GitHub starts a workflow by hand only when it is on the default branch).

## Updates without the store – Shorebird (25-11-2026)
His decision: the app's updates without a new store file. The app is Flutter (its own screens – never a web page inside), so the
web-bundle way (Capacitor) does not apply; **Shorebird** ("code push" for Flutter) is used: a fix of the app's **Dart code** reaches
the phones as a small **patch**, downloaded in the background at an opening and in force at the next opening.
* **Account:** Shorebird organization **Sketchline** (Hobby), owner lion@sketchline.si. The app **Sketchline Lion** –
  `shorebird.yaml` (`app_id`, not a secret). GitHub secret **`SHOREBIRD_TOKEN`** = an API key of the service account
  `lion-github-build` (role Developer – App manager only to make an app). Never in a file, never in chat.
* **Releases:** `release.yml` and `beta.yml` build the app WITH Shorebird (`shorebird release android --artifact apk`): the release
  `<version>+<build>` is kept in Shorebird. A patch reaches only an app released this way – the first such release has to reach
  everybody once (the APK update; the Play Store and the App Store with their next file).
* **One file per processor** (3.19.1) is made from Shorebird's file (`tool/abi_apks.sh`: the other processor's folder taken out,
  signed again, every other entry checked byte for byte) – Shorebird makes one build per version and refuses `--split-per-abi`.
* **Patch signing:** a key pair made once (`tool/shorebird_keys.sh`), kept only in the private bucket `app-keys`
  (`shorebird-patch-private.pem` / `shorebird-patch-public.pem`). Every release carries the public key; a phone takes only a patch
  signed with the private one. Never replaced (an app of before takes only patches signed with its own key).
* **Release not published** (the box unticked): `--dry-run` – built and checked, nothing sent to Shorebird.
* **What still needs a new app file (store / APK):** native code (Kotlin, Swift), a new plugin with native parts, a new permission,
  `AndroidManifest.xml` / `Info.plist`, pictures and other assets, a new Flutter version.
* **A patch (`patch.yml`, Actions → patch → Run workflow):** on `main` it patches the newest stable release (on `beta` the newest
  beta), or the release typed as `<version>+<build>` (e.g. `3.171.0+251`). It builds the app from the branch with the release's own
  settings (build name / number, Google Maps, FALCON, split debug info), runs the tests, and Shorebird compares it with the release:
  only Dart code may differ – a native / plugin / permission / manifest / asset change is refused (it needs `release.yml`). Signed
  with the private patch key (read only in that run, removed after it). Box "Send the patch" unticked: `--dry-run`. A phone downloads
  the patch in the background at an opening and uses it from the next opening. **Beta first:** patch the beta release (run on
  `beta`), check it on a tester's phone, then the stable one (run on `main`).
* **A patch that went wrong:** Shorebird console → Sketchline Lion → the release → the patch → **Roll back** – the phones go back to
  the release by themselves. A phone without internet keeps the version it has; Shorebird being down never stops the app.
* **The Play Store's app (27-11-2026, his words: "aaj lagech prt ekda play store war new updet aab file deu jene krun apk and play store
  same astil nantr apan apk band kru"):** `play.yml` makes the bundle WITH Shorebird (`shorebird release android --artifact aab`,
  `RCL_STORE=play`, `PLAY=true`, the same patch-signing key): the release `<version>+<100000 + run>`. `patch.yml` → **"Which app"**:
  **both** (default – the file's app and the Play Store's app, two patches of the same code side by side), **file** or **play**; the
  Play Store's release is the newest bundle of `play.yml` unless typed in `play_release`; only from `main`. The bundles of before
  27-11-2026 (3.165 / 3.166) were made without Shorebird – a phone gets patches after it took the Play Store's update to a bundle
  made this way. A native change still needs a new bundle in the Play Console.
* **The App Store's app (27-11-2026):** `appstore.yml` makes the iPhone app WITH Shorebird (`shorebird release ios`, the same
  patch-signing key): the release `<version>+<100000 + run>`. `patch.yml` does not know the iPhone yet – an iPhone patch is the next
  piece of work, after the first app is on TestFlight.

## App Store – iPhone (27-11-2026)
Asked: "iOS app App Store war update karayche aahe ani install karun ghyayche aahe … GitHub warun tumhi sarv kahi ghyave." No Mac of
ours: `.github/workflows/appstore.yml` (Actions → **appstore** → Run workflow, on `main` or `beta`) builds, signs and sends the iPhone
app from GitHub's macOS runner; `ios/fastlane/Fastfile` does the Apple part (lanes `sign` and `upload`).
* **How Apple is spoken to:** an App Store Connect API **Team key** (role Admin) – GitHub secrets **`ASC_KEY_ID`**, **`ASC_ISSUER_ID`**,
  **`ASC_KEY_P8`** (the whole text of the `.p8` file, downloadable only once). No Apple ID, password or 2-factor code in a build.
* **Signing:** the first run makes the **Apple Distribution certificate** with that key and keeps it ONLY in the private bucket
  **app-keys** (`ios-dist.p12`, beside the Android key – keep a copy offline); every later run takes it from there. The provisioning
  profile "Sketchline Lion App Store" is renewed every run; `Runner.xcodeproj` is switched to manual signing on the runner only
  (never committed – the branch keeps automatic signing for a Mac). The team id is read out of the profile – no secret for it.
* **The app:** `shorebird release ios` with `ExportOptions.plist` (method app-store-connect, `manageAppVersionAndBuildNumber` off – Xcode
  must not touch the build number, a patch finds its release by it), the Google Maps key in `Info.plist`, the FALCON defines, build
  number **100000 + run number** (always higher, as Apple asks for one version). Bundle id **`si.sketchline.lion`** (the same as the Play
  Store's package), name on the phone "Sketchline" (`CFBundleDisplayName`). The tests run first; a failed test = no app.
  `Info.plist` says `ITSAppUsesNonExemptEncryption = false` (only the system's HTTPS) – else every TestFlight build waits for a click.
* **Where it goes:** box **"Send to TestFlight"** ticked (default) → App Store Connect → TestFlight; Apple processes it (10–60 min),
  then it is in the **TestFlight** app (App Store) of every internal tester – the owner adds himself under App Store Connect →
  Users and Access, and TestFlight on the iPhone installs and updates the app. Unticked → built and checked only (Artifacts →
  **ios-ipa**, 14 days; `--dry-run` for Shorebird). Nothing here sends the app to the **App Store review** – that is done from App
  Store Connect (web) when he says so: screenshots, description, the privacy link (sketchline.si), the Demo Reviewer sign-in.
* **Once, by hand (Apple's side; the key cannot do these):** (1) the Apple Developer Program for Sketchline (developer.apple.com, 99 USD
  a year, with lion@sketchline.si – an Organization needs a D-U-N-S number, 1–2 weeks; an Individual is a day); (2) the API key (above);
  (3) run the workflow once – it makes the **App ID** and stops with the words for step 4; (4) App Store Connect → Apps → + → New App:
  iOS, "Sketchline Lion", bundle ID si.sketchline.lion, SKU lion → run again.
* **Secrets:** the same as `play.yml` (`PORTAL_SUPABASE_URL`, `PORTAL_SUPABASE_KEY`, `MAPS_API_KEY`, `FALCON_*`, `SHOREBIRD_TOKEN`) plus
  the three `ASC_*`. Never in a file, never in chat.
* **Not verified yet:** this file was written without an Apple account – the first run on the real account is its test; what it says
  on failure is written to be acted on (the step, the words of Apple). Push notifications on the iPhone (APNs key), Universal Links
  and App Attest still wait for the Apple team (the notes above).

## Release (signed, a GitHub Release)
`.github/workflows/release.yml` is run by hand on `main` (Actions → release → Run workflow), after the owner says yes.
* **First time:** it makes the private bucket **app-keys** in the Portal's Supabase and the signing key, kept only there. A
  copy of that key should be kept offline: Android installs an update only when it carries the same key.
* **Every time:**
  1. the tests;
  2. the signed APK for every Android phone (ARM 32 + 64 bit), with the next build number (`tool/next_build.sh`: one more than
     every release – the beta versions too – never below 100 + run number);
  3. a check that the debug key was not used;
  4. a GitHub Release `v<version>-<build>` with the APK, its SHA-256 and the data line for the app.

  People install the first time from the release page; later updates come inside the app.
* **Needs two GitHub secrets:** `PORTAL_SUPABASE_URL` and `PORTAL_SUPABASE_KEY` (for the signing key only). They are never
  in a file and never in chat.
* **Google Maps (20-11-2026):** Live Tracking shows a Google map when the GitHub secret `MAPS_API_KEY` is set (the same key as the
  web's `GOOGLE_MAPS_KEY`); the build puts it in the Android manifest and the iPhone's `Info.plist`, and adds
  `--dart-define=GMAPS=true`. Without the secret the map stays OpenStreetMap (flutter_map, no key) – nothing changes. The key is
  never in a file and never in chat; the map SDKs are free on Android and iPhone.
