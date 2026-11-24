# Play Console: what to declare, and why

An inventory of every piece of data Unify touches, read out of the code rather
than remembered, so the **Data safety** form and the **App content** answers can
be filled from facts. Regenerate the hosted policy with
`python3 tool/make_privacy.py` whenever `lib/l10n/app_en.arb` changes.

> The recommended answers below are a starting point, not gospel. Play rewords
> this form regularly. Check each one against the wording on screen — a wrong
> answer here is what a "privacy policy" rejection usually is.

## 1. Privacy policy URL — App content → Privacy policy

**Required, and it must be a public URL.** The screen inside the app does not
satisfy it; Play needs a page it can open without installing anything.

`PRIVACY.md` is generated for exactly this. Host it anywhere public — GitHub
Pages, or a public gist — and paste the URL in. Hosting the document is not the
app gaining a second host: nothing in `lib/` fetches it, and
`test/domain/privacy_claims_test.dart` still passes.

## 2. What leaves the phone

Everything, exhaustively, from `lib/data/portal/portal_client.dart`:

| Sent | To | When | Why |
|---|---|---|---|
| Student ID | `portal.dii.tj` | Sign-in, and each token renewal | To authenticate |
| Password | `portal.dii.tj` | Sign-in, and each token renewal | To authenticate |
| Bearer token | `portal.dii.tj` | Every request after sign-in | To authenticate |
| `User-Agent: Unify/<version> (Android\|iOS)` | `portal.dii.tj` | Every request | So the portal team can identify the app's traffic |

Nothing else, to nowhere else. There is no analytics, advertising, crash
reporting or attribution SDK in the app, and `privacy_claims_test.dart` fails
the build if one is added or if a second host appears in `lib/`.

## 3. What is kept on the phone

Received from the portal and cached so the app works offline: name, student ID,
group, programme, speciality, year, the timetable, the attendance register,
absence figures and the student's photo. The token and — only while **Stay
signed in** is on — the password live in the platform keystore
(`flutter_secure_storage`). Reminder preferences and the app-version notice are
in shared preferences and are not about the student.

Signing out deletes the token, the password, the cached semester and the photo
(`PortalRepository.signOut`). `android:allowBackup="false"` and
`@xml/data_extraction_rules` keep all of it out of cloud backup and
phone-to-phone transfer.

## 4. Data safety — recommended answers

- **Does your app collect or share any of the required user data types?**
  **Yes.** Credentials and a student identifier are transmitted off the device.
  Answering "no" because the destination is the university's own server, and
  not a server of ours, is the mismatch most likely to be read as an inaccurate
  declaration.
- **Personal info → Name**: collected. Not shared. Required. Purpose: app
  functionality. *(The portal returns it; it is displayed and cached.)*
- **Personal info → User IDs**: collected. Not shared. Required. Purpose: app
  functionality and account management.
- **Photos**: collected. Not shared. Optional — an account with no photo works.
  Purpose: app functionality.
- **App activity / Other**: the timetable and attendance register. Collected,
  not shared, purpose: app functionality.
- **Is all data encrypted in transit?** **Yes** — HTTPS only, and
  `usesCleartextTraffic` is absent, which `privacy_claims_test.dart` enforces.
- **Do you provide a way to delete data?** **Yes, in app** — Sign out, which
  erases everything at once. There is no Unify account to delete, because the
  app has no server; say so in the free-text box rather than leaving it empty.
- **Data types processed ephemerally**: the password is not retained unless the
  student leaves **Stay signed in** on — worth stating, since it is the one
  field a reviewer will ask about.

## 5. Permissions a reviewer may ask about

| Permission | Why it is there |
|---|---|
| `INTERNET` | Reaching `portal.dii.tj`, and the stories server in a build that was given one |
| `POST_NOTIFICATIONS` | Before-class reminders and the evening summary, both opt-in, both asked for at the end of signing in |
| `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM` | A reminder for "10 minutes before Physics" has to land on that minute. **Play restricts `USE_EXACT_ALARM` to alarm-clock and calendar apps** — if the rejection names it, the options are a declaration in Console arguing the calendar case, or dropping it and relying on `SCHEDULE_EXACT_ALARM` plus the inexact fallback the code already has |
| `RECEIVE_BOOT_COMPLETED` | Android drops scheduled alarms on reboot; reminders are re-planned |

Nothing Play restricts beyond `USE_EXACT_ALARM` is declared, and
`privacy_claims_test.dart` holds a list of the ones that must never appear.


## Stories

Only in a build passed `--dart-define=STORIES_BASE_URL=…`. The default build
has no stories server, sends nothing to one, and nothing below applies to it.

| What leaves the phone | To | When | Why |
|---|---|---|---|
| Student ID | the stories server | First story fetch of a session | To be told whether this account may post |
| Bearer token | the stories server | First story fetch of a session | So the server can ask `portal.dii.tj` whose it is |
| Photo and text | the stories server | Only when a **staff** account publishes | That is the story |

Nothing about reading is sent: no open, no dwell, no read receipt. There is no
identifier for the phone, no advertising ID and no analytics.

For the form, this changes nothing a student does: reading stories collects
nothing new, and **Photos** is already declared as collected and not shared.
A staff account publishing a photo is that same category, by the same account,
to a server the university runs. Declare it as collected, not shared, optional.
