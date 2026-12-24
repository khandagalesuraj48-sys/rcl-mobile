# The App Store – what goes into App Store Connect (24-12-2026)

The iPhone app: bundle id `si.sketchline.lion`, name **Sketchline Lion**, iPhone only (an iPad runs it too, in the iPhone's size). Built and sent
to TestFlight by GitHub (`.github/workflows/appstore.yml`); the review is sent from App Store Connect on the owner's word.
**A change of what the app collects, asks or sells is changed here, in `ios/Runner/PrivacyInfo.xcprivacy`, in `Info.plist` and in the website's
Privacy Policy in the same piece of work.** No password or phone number of the review sign-in in this file (the repository is public).

## 1. Texts
* **Subtitle** (30): `ERP for construction companies`
* **Promotional text:** `Attendance, fuel, machinery, stores and approvals of your construction sites – in one app.`
* **Keywords** (100): `construction,ERP,attendance,fleet,machinery,diesel,log book,store,approval,site,HR,leave,payroll`
* **Description:**

  Sketchline Lion is the phone app of LION, the ERP for construction and infrastructure companies.

  FOR EMPLOYEES
  • Mark attendance IN and OUT at your work place
  • Ask for leave, set a day right, see where your request stands
  • Your papers, salary slips and company policies

  FOR SITE TEAMS
  • Fuel issue and transfer with photos of the pump and the meter
  • Log book of machinery and vehicles, breakdowns and maintenance
  • Store: requirements, goods received, issue and return

  FOR MANAGERS
  • Approvals in one place
  • Live dashboards and reports of every site

  An account given by your company is needed. New companies: sketchline.si/contact.

* **Support URL:** https://sketchline.si/contact · **Marketing URL:** https://sketchline.si · **Privacy Policy URL:** https://sketchline.si/privacy-policy
* **Category:** Business (second: Productivity) · **Price:** Free · **Copyright:** 2026 and the legal name on the developer account
* **Age rating:** every question "None / No" (no user-made content open to the public, no unrestricted web, no gambling, no medical) → the lowest rating.
* **Export compliance:** only the system's HTTPS (said in Info.plist – not asked again).

## 2. App Privacy (the same as PrivacyInfo.xcprivacy)
Tracking: **No**. Every kind below: collected, **linked to the person**, purpose **App Functionality** only.
Name · Email · Phone number · Physical address · Other contact info (emergency contact) · Other financial info (his bank account for salary) ·
Precise location · Photos or videos · Audio data · Customer support · Other user content (entries, requests, papers) · User ID · Device ID ·
Crash data · Other diagnostic data · Other data types (identity papers, face registration for attendance).

## 3. Notes for the reviewer (App Review Information → Notes; the sign-in in its own boxes)
> Sketchline Lion is the phone app of LION, an ERP that Sketchline Industries sells directly to companies. Any construction company can become a
> customer (sketchline.si/contact). Accounts are made by the company; there is no sign-up and nothing is sold in the app.
>
> SIGN IN: press "Use email and password" and enter the demo account below. It is an employee of a made-up site ("DEMO") with made-up data. No code is needed.
>
> ATTENDANCE: Home → the round button → a selfie → IN. The same button marks OUT.
>
> LOCATION IN THE BACKGROUND: only between IN and OUT (at most to the end of the shift) and only for the employer's attendance record, the app
> sends the location every few minutes; iOS shows its location indicator all that time. After OUT it stops. For drivers the same is used for the
> vehicle's log book while a vehicle is with them. This is explained before use (the first screen, "Before you start") and in the Privacy Policy.
>
> CAMERA / FACE: a photo with each IN / OUT; where a company uses it the face is compared on our own server with the employee's own registration
> (asked for his consent first). Face data goes to nobody else; attendance photos are removed after 90 days.
>
> LION (AI helper): before anything is sent, the app names the providers (Anthropic, Google) and asks. Without it the rest of the app works.
>
> ACCOUNT DELETION: Menu (☰) → Privacy → "Delete my account…".
>
> PUSH: approvals and reminders of the employee's own work. No marketing.

A short **screen recording on a real iPhone** (sign in → IN → the location indicator with the app in the background → OUT → it is gone) goes with the
notes: Apple asks for one when the background location is not clear.

## 4. Screenshots
iPhone 6.9" (1320 × 2868 or 1290 × 2796), 3 to 10: Home with attendance · Leave · Approvals · Fuel issue · Log book · Dashboard. Made-up names only,
no Android phone in the picture, no price.

## 5. Before "Submit for review"
- [ ] The build came through TestFlight and was used on a real iPhone: sign in, IN / OUT, background location, camera "no" and then "yes", a paper, a push, dark mode, sign out.
- [ ] The demo account: signs in with its password, has made-up entries, marks IN from anywhere (HR → Attendance from anywhere) – a reviewer is not in India.
- [ ] The Portal's and the website's changes of the same day are live (`deleteAsk`, Apple's part of the notifications, the policies).
- [ ] The support page is reachable and the mailbox on it is read.
- [ ] Public or **Unlisted** (link only): unlisted is asked from Apple after the app is approved for it – the owner's choice.

## 6. The two keys (each a different .p8 – never in chat, never in a file here)
1. **APNs key** (notifications): developer.apple.com → Account → Certificates, Identifiers & Profiles → Keys → + → "Apple Push Notifications service (APNs)" → Configure: Sandbox &
   Production, Team Scoped → Download (once). Goes to **Firebase** → Project settings → Cloud Messaging → the iPhone app `si.sketchline.lion` → APNs authentication key → Upload, with the Key ID and the Team ID.
   Before it: Firebase → Add app → Apple, bundle id `si.sketchline.lion` → `GoogleService-Info.plist` → its whole text into the GitHub secret `GOOGLE_SERVICE_INFO_PLIST`.
2. **App Store Connect API key** (the build): App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys → + → access Admin → Download (once) →
   GitHub secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (environment `release`).
