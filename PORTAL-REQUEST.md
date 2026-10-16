# Three things the Unify app needs from the portal

For whoever maintains `portal.dii.tj` — Rustam at DII IT. Written by the app
side on 17 October 2026.

The mobile app already works against three calls you have: `POST
/api/mobile/login/`, `GET /api/mobile/schedule/` and `GET /api/mobile/photo/`.
Thank you — the schedule call in particular gives us everything in one request.

Three screens are finished but empty, waiting on data only you can expose. They
are listed in the order they'd help students most. **None of them requires a
change to anything you already have**, and the app behaves correctly today
without them — each screen says "Not available yet" rather than showing
anything invented.

Conventions throughout, as your existing calls already do them: trailing
slashes, `X-API-Key` on every request, `Authorization: Bearer <token>` on
everything after sign-in, JSON.

---

## 1. Announcements — `GET /api/mobile/updates/`

**What it is for.** The app has an Updates tab where students read posts from
the university: timetable changes, exam notices, deadlines. There is nowhere for
those to come from today, so the tab says "Not available yet".

**What the app sends**

```bash
curl https://portal.dii.tj/api/mobile/updates/ \
  -H "X-API-Key: <the mobile API key>" \
  -H "Authorization: Bearer <token>"
```

**What the app expects back** — a list, newest first or in any order (the app
sorts):

```json
[
  {
    "id": 12,
    "title": "Midterm timetable published",
    "body": "The midterm timetable is at https://portal.dii.tj/exams/ from Monday. Bring your student card.",
    "published_at": "2026-10-14T09:30:00Z",
    "author": "Dean's office"
  },
  {
    "id": 11,
    "title": "Campus closed 20 October",
    "body": "No classes on Monday.",
    "published_at": "2026-10-10T14:00:00Z",
    "author": "Administration"
  }
]
```

`{"results": [...]}` works too, if DRF pagination is easier.

**Field by field**

| Field | Required | Notes |
|---|---|---|
| `body` | one of `body`/`title` | plain text. Any `http(s)://` URL in it becomes a tappable link in the app and opens in the phone's browser. No HTML or markdown is parsed — please don't send any |
| `title` | one of `body`/`title` | shown bold above the body |
| `id` | no | number or string. Without one the app derives a stable key from the content |
| `published_at` | no | any ISO 8601 date. Without one the post sorts to the bottom and shows no date |
| `author` | no | "Dean's office", "Administration" — shown small above the title |

**Example implementation**, if the portal is Django + DRF — adapt freely, the
shape above is the only thing that matters:

```python
# models.py
class Announcement(models.Model):
    title = models.CharField(max_length=200)
    body = models.TextField()
    author = models.CharField(max_length=120, blank=True)
    published_at = models.DateTimeField(default=timezone.now)
    is_published = models.BooleanField(default=True)

    class Meta:
        ordering = ["-published_at"]

    def __str__(self):
        return self.title


# admin.py — so staff can post without a developer
@admin.register(Announcement)
class AnnouncementAdmin(admin.ModelAdmin):
    list_display = ("title", "author", "published_at", "is_published")
    list_filter = ("is_published", "author")
    search_fields = ("title", "body")


# serializers.py
class AnnouncementSerializer(serializers.ModelSerializer):
    class Meta:
        model = Announcement
        fields = ["id", "title", "body", "author", "published_at"]


# views.py — same authentication and permissions as the schedule view
class AnnouncementList(generics.ListAPIView):
    serializer_class = AnnouncementSerializer

    def get_queryset(self):
        return Announcement.objects.filter(is_published=True)


# urls.py
path("api/mobile/updates/", AnnouncementList.as_view()),
```

That is the whole feature: staff write a post in the Django admin, tick
"published", and it is on every student's phone at the next sync.

**If a post should only go to some students** — one faculty, one year — tell us
and we will add the filtering on our side; the simplest version that serves
everyone is fine to start with.

---

## 2. A major and a year on the student — two fields

**What it is for.** The Profile tab shows the student's photo, name, major and
year. The first two work. The other two lines are simply absent, because
nothing in any reply contains them.

**Where to put them.** Either on the login reply, beside whatever it already
returns, or on a new `GET /api/mobile/profile/` — the app does not mind which,
and reads both.

```json
{
  "token": "...",
  "full_name": "Shahzod Karimov",
  "group": "CS-2A",
  "major": "Computer Science",
  "year": 2
}
```

The app accepts the major under any of `major`, `programme`, `program`,
`speciality`, `specialty`, `faculty`, `department`, `direction` — whichever
name your schema already uses — and the year under `year`, `study_year`,
`course`, `course_number` or `grade`, as a number or a string. It renders as
"Year 2".

```python
# wherever the login response is built
return Response({
    "token": token.key,
    "full_name": student.full_name,
    "group": student.group.name,
    "major": student.speciality.name,   # ← add
    "year": student.year,               # ← add
})
```

---

## 3. Marks — `GET /api/mobile/grades/`

**What it is for.** Profile has a Marks section that currently says "Not
available yet". The app deliberately has no parser for this, because guessing
the shape and showing students numbers that might be wrong is worse than
showing nothing.

**So this one is a question first:** what does the portal already have? If
marks exist in a table somewhere, send us a sample reply in any shape and we
will read it.

If it is easier for you to be given a shape, this is one that fits the screen:

```json
[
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
```

A flat list also works — one row per mark, each naming its course — if that is
closer to how the data is stored. What the screen needs per subject: each
mark's name, its score, what it was out of, what it is worth, and the subject's
total.

---

## Two smaller questions

**Does the bearer token expire, and is there a refresh call?** The app
deliberately does not store the student's password, so when a token stops
working the student signs in again. That is correct behaviour, but if tokens
last an hour rather than a term we would like to know, because it changes how
often that happens.

**Is `late` counted as attended?** `attendance_summary[]` gives us `present`,
`absent`, `late`, `excused` and `not_marked`. The app currently computes
attendance as `present ÷ (present + absent + late)` — so a late arrival counts
against the student — and warns them below 75%. If the registry treats late as
attended, tell us and we will match it: a warning that disagrees with the
official number is worse than no warning.

---

## One request in return

Please don't change `GET /api/mobile/schedule/` without a heads-up. The app
reads it tolerantly — a missing field loses one field, a bad row loses one row,
never the semester — but `attendance.status`, `date`, `start_time`, `course`
and the `attendance_summary` counts are what every screen is built from.

Everything the app knows about your API, including the exact fields it reads
and the conventions it follows, is documented on our side. Happy to send that
over or walk through any of it.
