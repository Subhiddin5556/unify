# The portal API

*Everything Unify sends to portal.dii.tj, what comes back, and what is still missing.*

[← back to the README](../README.md)

---

Everything Unify talks to. **Four constants in
`lib/data/portal/portal_api.dart` are all the app knows about the portal's
URLs** — if a call moves, that is the only file that changes.

### What a live reply actually contains

Measured against the portal on **28 October 2026**, with a real student's
login. Everything below is what came back, not what anybody expected:

| | |
|---|---|
| `GET profile/` | `student_id`, `student_code`, `full_name`, `gender`, `birth_date`, `speciality`, `course_year`, `group`, `status`, `photo_url` — and nothing else |
| `GET schedule/` | `date_range`, `active_semester_id`, `no_data`, 480 `entries`, 8 `attendance_summary` rows |
| A lesson | **50 minutes, every one of the 480.** One academic hour |
| A summary row's `total` | **exactly the number of entries for that subject** — 1.00, for all eight. The summary counts *lessons*, not hours, not anything else |
| An absence limit | **nowhere.** The words `limit`, `norm`, `max`, `allow`, `barred` and `hour` do not appear in any reply |
| Any other endpoint | **none.** Re-probed 31 October 2026: `attendance/`, `absences/`, `limits/`, `settings/`, `config/`, `norms/`, `rules/`, `semester/` all answer 404. `profile/` and `schedule/` answer 401 without a token, which is how an endpoint that exists is told from one that does not |

Two things follow, and both matter.

**`total` is lessons, and a lesson is an academic hour**, so a count of
absences in lessons is already a count in hours — the two units the app and
the dean's office were feared to disagree about are the same unit.

**The portal publishes no allowance at all.** Not on `profile/`, not on
`schedule/`. So the one number a student is actually judged on — how many they
are permitted before being barred — exists only on paper and in the web
profile's own rendering. See
[what the portal still needs to add](#what-the-portal-still-needs-to-add).

The app therefore counts against **48**, the university's own stated allowance,
held in `TimetableData.statedAbsenceLimit`. That is a figure from the
university rather than one the app derived, which is the distinction that
matters: a denominator computed from the lessons in a reply would read exactly
like an allowance while being nothing of the kind, and a count with no
denominator at all leaves "30" meaning nothing to the person it is about.

It is a `--dart-define` rather than a literal, because it is the university's
number and not the app's: when the university changes it, the fix is the line
in `env/portal.json` and a rebuild, not a patch to `lib/domain/`.

```json
{ "UNIFY_ABSENCE_LIMIT": "48" }
```

**The card says which of the two it is showing** — one quiet line under the
bar, either "The portal publishes this limit for you" or "The portal publishes
no limit, so this is the university's stated allowance". The question "48 of
what, decided by whom" is the one the figure raises, and the two answers are
not worth the same.

The portal's own value still wins. The app reads a limit under seventeen
spellings, **on either endpoint and through the same code** —
`PortalDetailsParse.absenceFigures`, which `PortalParse.schedule` now calls as
well — plus a nested `{"attendance": {"limit": 36}}`. That mattered: `profile/`
knew seventeen names and the schedule parser knew three, so the portal could
have answered the request below in the documented way and the app would still
have shown the stated figure. A bare `limit` or `norm` is read **only** inside
a container that already says it is about absences, because on its own it could
be a page size or a credit cap. Both paths are tested (`a limit from the portal
brings the zones back`, and `the schedule reply reads absences the same way
profile/ does`).

Once a limit has arrived it is kept across syncs and only ever replaced by
another portal limit — signing out is what forgets it. A card that reads
"30 / 36" on one launch and "30 / 48" on the next is telling a student two
different things about whether they can sit their exams.

### Conventions

| | |
|---|---|
| Base URL | `https://portal.dii.tj/api/mobile/` |
| Every request | `X-API-Key: <the key from env/portal.json>` |
| After sign-in | `Authorization: Bearer <token>` |
| Trailing slash | **required** — `schedule/`, not `schedule` |
| Reachable from | inside Tajikistan only; elsewhere the host refuses the connection |

The app sends `Accept: application/json` (or `image/jpeg` for the photo) and
`User-Agent: Unify/1.2.0 (Android)` — or `(iOS)`, from an iPhone — so portal-side
logs can tell its traffic apart from the website's, and one build's apart from
the other's. It said `(Android)` on every request including an iPhone's until
1.2.0, which is worth knowing before reading any log older than that.

**Signing in waits 30 seconds; everything else waits 15.** Not because the
portal is slow — it answers in ~300ms — but because sign-in is the process's
first connection and pays for a cold DNS lookup and a cold TLS handshake
before the request goes out. Measured here: 6.5s DNS + 1.5s TCP + 13.8s TLS on
a first attempt, and 0.76s total for the identical request a moment later. Every
other call has a cached semester behind it and "Offline" to say so, which is
what makes a short budget right for them and wrong for this one.

**One request per tap.** A reply of any status is final: the app never re-sends a
call because of what came back. Only a connection that never answered — a
timeout, a refused socket — is retried, once, after 400ms. If a portal log ever
shows a burst of identical requests, it is a bug on this side, and the three
places that could cause it are `_maxAttempts` in `portal_client.dart`, the
`retry` hook in `main.dart`, and the gates in `sync_policy.dart` — see
[the request budget](architecture.md#what-the-app-is-allowed-to-ask-the-portal-for) for the whole request
budget.

### What a failure means

| Status | What the app does |
|---|---|
| 401 `Invalid API key` | the **API key** was refused, not the student. Must never read as a wrong password |
| 401 anything else | wrong details on sign-in; anywhere else the token is dead — sign in again with the kept password and retry the call once, and clear the session only if *that* is refused too |
| 404 | on `photo/` and on a call the portal does not have: "nothing there", not an error. **On `login/` it is a rejection** — see below |
| 400 | the app asked wrongly — a developer error. Shown as the generic "can't reach the portal", with the portal's own words in the debug trace |
| 403 | never observed from this portal. Kept mapped to "the key was refused" in case something in front of it ever sends one |
| 429, 5xx | ask again later; the cached semester stays on screen behind "Offline · updated 2 h ago" |
| not JSON | usually an HTML error page from in front of the portal. Treated as unreachable |

A complaint in the body is read from `detail`, `error`, `message` or
`non_field_errors`. It goes to the log, never to the screen.

**A 401 is two different things, and only the body tells them apart.** Measured
on 29 October 2026: `POST login/` with a key the portal does not accept answers
`401 {"error": "Invalid API key"}`, and a refused student is a 401 as well. The
app reads `api key` in the complaint and treats that one as its own fault
(`PortalClient._refused`). It matters more than it looks: told apart wrongly, a
build with the wrong key tells **every** student that their own password was
refused, and sends them off to change a password that was fine.

This portal does not use 403 at all, which is why that reading went unnoticed —
`PortalKeyRejected` was unreachable while only a 403 could produce it.

### `POST login/`

Verified against the live portal. Returns the bearer token every other call
needs.

```bash
curl -X POST https://portal.dii.tj/api/mobile/login/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"student_code": "<student code>", "password": "<password>"}'
```

→ `{"token": "..."}`

**An unknown student code is a 404, not a 401.** Measured against the live
portal: `404 {"error": "Student not found"}`. That is the portal rejecting the
sign-in — the one 404 anywhere in the API that does not mean "no such call".

**So the portal does say which half was wrong, and the app now says it too.**
A username nobody has is a 404 and a password that does not match is a 401, so
the sign-in screen puts "No account found with this username" under the
username field and "Incorrect password" under the password field. No extra
call, no list of users on the phone: the two answers were already different
and the app was flattening them into one.

`PortalApi.signIn` turns the 404 into a `PortalNoSuchStudent`, **but only when
the body names a student and says it is missing** — both halves, in either
alphabet. `login/` moving or being withdrawn answers Django's own
`{"detail": "Not found."}`, which names nobody, and reading that as "your
username does not exist" would tell a whole university their accounts were
gone while every other call was 404ing too. Anything unrecognised keeps the
older, vaguer reading of wrong details.

`PortalNoSuchStudent` extends `PortalUnauthorized` rather than sitting beside
it, because signing in is not the only call that can meet it: a token renewal
sends the kept password to `login/`, and an account removed since then answers
with this 404. Every `on PortalUnauthorized` in the repository has to keep
catching it, or that student is never asked to sign in again and sits looking
at a cached semester that will never refresh.

It cost a release to find, because the reading it had before was the one every
other call wants: "the portal has no such endpoint", which nothing above
`signIn` handled. The exception came out of the repository unhandled, the sign-in
screen's last-resort catch turned it into **"Unify can't reach the portal right
now"**, and every student who mistyped their ID went to check their wi-fi.
Covered by `test/domain/sign_in_resilience_test.dart`.

**The field is `student_code`.** Not `student_id`, which the portal refuses with
a 400 and `student_code (real) or student_code_proto (prototype) is required`.
`student_code_proto` is the prototype portal; real logins use `student_code`.
That error cost a day, which is why it is written down. A 400 like it is treated
as a bad *reply*, not a bad password — a student must never be sent to reset a
password because the app filled the form in wrong.

The token field is read tolerantly, at the top level or nested one deep under
`data`, `result` or `auth`: `token · access · access_token · auth_token · key ·
jwt`.

Anything the reply says about the student is read at the same time, because this
is the only call that mentions them. All of it optional:

| The app looks for | Shown as |
|---|---|
| `full_name`, `name`, `student_name`, `fio`, `display_name` | the name on Profile |
| `group`, `group_name`, `student_group`, `class` | the line under it |
| `programme`, `program`, `speciality`, `specialty`, `faculty`, `department`, `direction` | the line under it, if there is no group |
| `student_id`, `student_number`, `record_book`, `id` | a row in Profile |
| `username`, `login`, `student_code` | falls back to what they typed |

With none of them, Profile shows the student ID they signed in with. Nothing is
invented.

**The token expires and there is no refresh call.** How long it lasts is still
unknown, but short enough that students were being sent back to the sign-in
screen every few days. See [signing in](architecture.md#signing-in-and-staying-signed-in) for
what the app does about it.

### `GET schedule/`

The whole semester in one call: every lesson on its own date, the register entry
for each, and a per-subject summary.

```bash
curl https://portal.dii.tj/api/mobile/schedule/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Authorization: Bearer $TOKEN"
```

```json
{
  "date_range": { "first": "2026-09-01", "last": "2026-12-25" },
  "active_semester_id": 17,
  "entries": [
    {
      "date": "2026-09-01",
      "day_of_week": 2,
      "start_time": "08:30",
      "end_time": "09:20",
      "course": "SS 201 — Culturology",
      "lesson_type": "Th",
      "lesson_type_code": "theory",
      "teacher": "Safarbekov Osim",
      "room": "404 CS 2",
      "is_locked": true,
      "attendance": { "status": "present", "label": "Present", "note": "" }
    }
  ],
  "attendance_summary": [
    {
      "course_name": "BIO 108 — Fundamentals of Biotechnology",
      "present": 17, "absent": 0, "late": 0, "excused": 0,
      "not_marked": 79, "total": 96,
      "present_pct": 18, "absent_pct": 0, "late_pct": 0,
      "excused_pct": 0, "not_marked_pct": 82
    }
  ],
  "no_data": false
}
```

| Field | What the app makes of it |
|---|---|
| `date_range.first` / `.last` | the semester. Week 1 is the Mon–Sun week containing `first`, which is where every "Week 7" counts from |
| `active_semester_id` | carried into the cache; nothing is shown from it |
| `entries[].date` | the lesson's day. Authoritative |
| `entries[].day_of_week` | ISO, Monday 1 … Sunday 7. Redundant with `date`, so **ignored** |
| `entries[].start_time` / `end_time` | `HH:MM`, local wall clock. A missing `end_time` is treated as 50 minutes |
| `entries[].course` | `CODE — Name`, em dash. Split into a code and a name; a string with no code-shaped prefix is kept whole as the name |
| `entries[].lesson_type` | short label — `Th`, `Lab`, `Pr`. Shown only when the app cannot classify the code |
| `entries[].lesson_type_code` | `theory`, `laboratory`, `practice` seen so far; see below |
| `entries[].teacher`, `.room` | shown as sent |
| `entries[].is_locked` | a stream lesson (поток). **Not surfaced** |
| `entries[].attendance.status` | `present` · `absent` · `late` · `excused` · `null` |
| `entries[].attendance.label` | the portal's own wording. **Not used** — every string a student reads comes from the app's ARB files |
| `entries[].attendance.note` | the teacher's note, shown as written on the lesson sheet |
| `no_data` | the portal has no semester for this student. Not an error |

**`null` attendance is "not marked", never "absent".** Most of a semester is null
at any moment, because the lesson has not happened or the teacher has not filled
the register in. Treating the two as the same is how a student who has missed
nothing gets told they are failing.

**`lesson_type_code` is not documented**, so the app classifies loosely and in
both alphabets — exam/midterm/final and `экзамен`/`зачёт`, lab and `лаб`, seminar
and `семин`, practice and `практ`, theory/lecture and `лекц` — and falls back to
showing `lesson_type` verbatim for anything it has never seen. Exams matter: the
app reads the exam weeks out of them, since the portal publishes no year table.

**A recitation is read out of the same two fields, and separately from the
kind.** `recit` or `консульт` in either of them sets `DatedLesson.isRecitation`, which
is what puts the "Optional" chip on the lesson row, the explanation on the
lesson sheet, and "attendance is not required" in the before-class reminder. It
cannot be derived from `LessonType` instead: `recit` classifies as `practice`,
and a practical is normally compulsory, so the two have to be separate flags.

Only `theory`, `laboratory` and `practice` have been seen in a reply to this
account, so those two needles are the words the portal's website uses rather
than ones measured off `GET schedule/`. If DII spells it some third way, what
goes quiet is the chip and that one sentence — no lesson is lost and no count
changes — and the fix is one more needle in `PortalParse`. **Whether a
recitation counts against the absence limit is not known**, so nothing assumes
it does not: the skip calculator still prices one at a full lesson, which is
the safe direction to be wrong in.

#### The percentages are not used

`attendance_summary[]` gives per-subject counts of **lessons**, and `_pct` values
that are percentages. **The percentages divide by `total`, which counts every
lesson of the semester including the ones that have not happened.** In the
recorded reply, BIO 108 is 17 present, 0 absent, 79 not marked out of 96 — and
`present_pct: 18`, for a student who has attended every lesson anyone took a
decision about.

So the app computes its own rate over the lessons someone actually decided about,
and shows the portal's counts beside it so the website's number reconciles:

```
BIO 108 · Fundamentals of Biotechnology
  100%                                        ← attended, of the 17 marked
  17 present · 0 absent · 0 late · 0 excused  ← the portal's counts, as sent
  79 of 96 not marked yet                     ← so the website's 18% reconciles
```

Late counts as attended — they were there. An excused absence is waived: neither
attended nor missed, so it leaves the rate alone. A subject with nothing marked
has no rate at all rather than 0%. A subject in `entries` but not in
`attendance_summary` is counted from its own lessons, so it still reaches the
screen. See `CourseAttendance`.

### `GET photo/`

The student's photo as raw JPEG bytes (`image/jpeg`), not JSON or base64.

```bash
curl https://portal.dii.tj/api/mobile/photo/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Authorization: Bearer $TOKEN" -o photo.jpg
```

It cannot be changed from the app, so it is cached hard: written to the cache
directory on first fetch, read from memory afterwards, refreshed only on a new
sign-in, deleted on sign-out. **A 404 means the account has no photo** — an
ordinary state, not an error; the avatar draws the student's initials.

### `GET profile/`

Who the student is, in the portal's own words. **This one exists** — it answers
401 without a token, where `me/` and `student/` answer 404 — and it is where a
real name and surname come from instead of the code someone signed in with.

```bash
curl https://portal.dii.tj/api/mobile/profile/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Authorization: Bearer $TOKEN"
```

Nothing in it is insisted on, because the exact shape has not been seen yet:
`lib/data/portal/portal_details_parse.dart` looks for every field under every
name it might plausibly arrive under, at the top level or one container deep,
and a field nobody sends costs a line on a screen and nothing else.

| The app looks for | Shown as |
|---|---|
| `full_name`, `fullname`, `student_name`, `fio`, `display_name` | the name on Profile |
| `last_name`/`surname` + `first_name`/`name` + `patronymic` | assembled surname-first — `Safarbekov Osim`, which is how the portal writes a name everywhere else |
| `major`, `speciality`, `programme`, `faculty`, … | the speciality line |
| `year`, `study_year`, `course` | `Course: 2` |
| `is_active` | **nothing — not read any more.** It drove an "Active" badge under the student's name, which told them something they could already tell from being signed in. The field and everything that carried it are gone (`StudentProfile`) |
| `absence_hours`, `missed_hours`, `propuski`, … | **the absence figure on Profile** |
| `absence_limit`, `max_absence_hours`, `absence_norm`, … | what it is counted against |
| `{"attendance": {"hours": 30, "limit": 36}}` | the same two, named by what contains them |

A debug build prints what the reply actually said — field names and values, never
the token — for both this call and the login reply (`PortalApi._traceStudent`).
One sign-in on a phone inside Tajikistan is enough to shorten those lists to the
truth.

The merge is additive: what this call says wins over the login reply field by
field, and a field it leaves out keeps the value the login reply gave it
(`StudentProfile.mergedWith`). The username is never taken from here — the cache
and the photo file are keyed on it.

### Calls that do not exist yet

`GET updates/` and `GET grades/` are asked for and answer 404 today, which the
app reads as "the portal does not publish this" and says plainly — once a day
rather than once a launch, see
[the request budget](architecture.md#what-the-app-is-allowed-to-ask-the-portal-for).
**There is no grades call — do not invent one.** The shapes being asked for are
in [what the portal still needs to add](#what-the-portal-still-needs-to-add), and
`test/domain/portal_updates_parse_test.dart` and
`portal_grades_parse_test.dart` are the executable version of the request: when
the endpoints land, the work is confirming those files rather than writing a
parser.

`GET me/` and `GET student/` do not exist either; `profile/` is the one that
does.

**Courses are not needed.** The subject list is the unique courses in
`attendance_summary`, with the teacher read off `entries` — whoever takes most of
a subject's lessons.

### Where this lives

| | |
|---|---|
| The URLs and field names | `lib/data/portal/portal_api.dart` |
| HTTP, headers, failures | `lib/data/portal/portal_client.dart` |
| How often any of it may be called | `lib/data/sync_policy.dart` |
| JSON → the app's own shapes | `lib/data/portal/portal_parse.dart` (the schedule) and `portal_details_parse.dart` (the student) |
| A recorded reply, as a test | `test/support/portal_reply.dart` |
| The key | `env/portal.json` (committed), and the default in `lib/app/config.dart` that makes a build outside `build.sh` work |


---

# What the portal still needs to add

*This section can be sent to whoever maintains `portal.dii.tj` as it stands.*

The app already works against `POST login/`, `GET schedule/` and `GET photo/` —
the schedule call in particular gives everything in one request. Three screens
are finished but empty, waiting on data only the portal can expose. **None of
them requires a change to anything that already exists**, and the app behaves
correctly today without them: each screen says "Not available yet" rather than
showing anything invented.

Conventions throughout, as the existing calls already do them: trailing slashes,
`X-API-Key` on every request, `Authorization: Bearer <token>` on everything after
sign-in, JSON.

### 7.1 Announcements — `GET /api/mobile/updates/`

The app has an Updates tab where students read posts from the university:
timetable changes, exam notices, deadlines. There is nowhere for those to come
from today.

A list, in any order — the app sorts. `{"results": [...]}` works too if DRF
pagination is easier.

```json
[
  {
    "id": 12,
    "title": "Midterm timetable published",
    "body": "The midterm timetable is at https://portal.dii.tj/exams/ from Monday. Bring your student card.",
    "published_at": "2026-10-14T09:30:00Z",
    "author": "Dean's office"
  }
]
```

| Field | Required | Notes |
|---|---|---|
| `body` | one of `body`/`title` | plain text. Any `http(s)://` URL in it becomes a tappable link and opens in the phone's browser. No HTML or markdown is parsed — please don't send any |
| `title` | one of `body`/`title` | shown bold above the body |
| `id` | no | number or string. Without one the app derives a stable key from the content |
| `published_at` | no | any ISO 8601 date. Without one the post sorts to the bottom and shows no date |
| `author` | no | "Dean's office", "Administration" — shown small above the title |

If the portal is Django + DRF, this is the whole feature — a model, a
`ModelSerializer`, a `ListAPIView` filtered to `is_published=True`, and a
`ModelAdmin` so staff can post without a developer. Then someone writes a post in
the admin, ticks "published", and it is on every student's phone at the next
sync.

If a post should only go to some students — one faculty, one year — say so and
the filtering can be done on the app side instead.

### 7.2 The student's own details — five fields

*Partly answered: `GET /api/mobile/profile/` exists, and the app now reads it —
see [`GET profile/`](#get-profile). What is below is the shape being hoped for inside it.
If the reply already carries these under other names, nothing needs to change on
the portal's side: send a sample and the app's list of spellings gets shortened
to it.*

Profile is built to match the portal's own web profile page. The photo, the name
and the code work; the rest is absent because nothing in any reply contains it.

Either on the login reply, beside whatever it already returns, or on
`GET /api/mobile/profile/`. The app does not mind which and reads both the same
way.

```json
{
  "token": "...",
  "full_name": "Sharipov Abubakr",
  "group": "CS-2A",
  "speciality_code": "310304-BENF",
  "major": "Computer science",
  "year": 2
}
```

| Field | Shows as | Also accepted under |
|---|---|---|
| `major` | `Speciality: 310304-BENF Computer science` | `programme`, `program`, `speciality`, `specialty`, `faculty`, `department`, `direction` |
| `speciality_code` | the code, in tabular figures beside the name | `specialty_code`, `programme_code`, `major_code`, `code` |
| `year` | `Course: 2` | `study_year`, `course`, `course_number`, `grade` — number or string |

`is_active` was on this list and is not any more: the badge it fed is gone, so
please do not add the field for Unify's sake.

Every one is optional, and the line simply does not appear without it.

### 7.3 Absence hours and the limit — two numbers

**This is the one that matters most.** The portal's web profile shows "Absence
hours this semester: 30 / 48" with a bar and a warning as it fills. The app
shows the same thing: `absent` from `attendance_summary`, which is already a
count of academic hours, against the university's stated 48.

The 48 is in one place, `TimetableData.statedAbsenceLimit`, and it is the only
number on that card the portal did not send — which the card now says out loud
in a footnote. It is there because the alternatives are worse: a count with no
denominator means nothing to the student it is about, and a denominator derived
from the lessons in a reply ("11 of 234") is honest arithmetic that reads
exactly like an allowance.

Send `absence_limit` and it stops being needed: the app prefers the portal's
value wherever it appears, so a per-student or per-faculty allowance replaces
the constant with nothing on this side to change.

**Only the limit is missing.** Measured on 28 October 2026, a summary row's
`total` is exactly the number of `entries` for that subject, and every lesson
is 50 minutes — one academic hour. So `absent` is already a count of hours,
and the app's figure and the registry's are in the same unit. What no reply
contains, anywhere, is the number a student is allowed.

Either on `GET profile/`, where the web profile gets it from, under
`absence_limit` — the app reads it there first — or at the top level of the
existing schedule reply, beside `date_range`:

```json
{
  "date_range": {"first": "2026-09-01", "last": "2026-12-25"},
  "absence_hours": 30,
  "absence_limit": 36,
  "entries": [],
  "attendance_summary": []
}
```

Also accepted: `absences_hours`, `missed_hours`, `absent_hours`,
`skipped_hours`, `propuski`, and `absence_hours_limit`, `absence_limit_hours`,
`max_absence_hours`, `max_absences`, `max_absent_hours`,
`allowed_absence_hours`, `allowed_absences`, `absence_norm`,
`absence_norm_hours`, `absence_max`, `absence_allowed`, `hours_limit`,
`limit_hours`, `propusk_limit`, `propuski_limit` — plus the two of them nested
together under `absence`, `absences`, `attendance` or `propusk`, where they may
simply be called `limit`, `max`, `norm` or `allowed`. All read as whole
numbers, and zero is an answer. Either endpoint is read by the same code, so it
does not matter which one carries it. With them the card switches to the
portal's own framing automatically — "30 / 36", a bar, a warning as it fills,
and a footnote saying the figure is the portal's own. If the limit varies by
student or speciality, send that student's own limit: that is the case this
whole section exists for.

### 7.4 Marks and GPA — `GET /api/mobile/grades/`

Profile has a Marks section and a GPA card that both say "Not available yet". The
app deliberately has no parser for data it has not seen, because showing students
numbers that might be wrong is worse than showing nothing.

**It is a question first:** what does the portal already have? If marks exist in
a table somewhere, send a sample reply in any shape and the app will be made to
read it rather than asking anyone to reshape it.

If a shape is easier to be given, this one fits the screen:

```json
{
  "gpa": {"current": 3.72, "cumulative": 3.65, "scale": 4.0},
  "courses": [
    {
      "course": "SS 201 — Culturology",
      "total": 78,
      "max": 100,
      "letter": "B+",
      "grades": [
        {"title": "Midterm", "score": 36, "max": 40, "weight": 40},
        {"title": "Final",   "score": 42, "max": 60, "weight": 60}
      ]
    }
  ]
}
```

A flat list — one row per mark, each naming its course — also works if that is
closer to how the data is stored. What the screen needs per subject: each mark's
name, its score, what it was out of, what it is worth, and the subject's total.
Both GPA figures are optional; the card shows whichever arrives.

### 7.5 Two smaller questions

**How long does the bearer token last, and could there be a refresh call?** The
app now keeps the student's password (in the Android keystore, only when they
leave "Stay signed in" on) and signs in again by itself when a token stops
working, because being asked to retype a password every few days was the single
biggest complaint. Knowing the lifetime would let it renew *before* a call fails
rather than after. A refresh endpoint would let it stop keeping a password at
all, which would be better still.

**Is `late` counted as attended?** `attendance_summary[]` gives `present`,
`absent`, `late`, `excused` and `not_marked`, and the app now treats a late
arrival as attendance that costs nothing — which is what the reply itself
implies by keeping the two in separate columns. **Settled by measurement**: a
student held the app next to the portal's own web profile and the app said two
absences more than the registry did, and had exactly two late marks. If the
registry does charge for one, `kLateWeight` in
`lib/domain/models/attendance.dart` is the one constant to change.

### 7.6 One request in return

Please don't change `GET /api/mobile/schedule/` without a heads-up. The app reads
it tolerantly — a missing field loses one field, a bad row loses one row, never
the semester — but `attendance.status`, `date`, `start_time`, `course` and the
`attendance_summary` counts are what every screen is built from.
