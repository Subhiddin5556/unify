# App Review Information — what to send Apple

Apple's reply asked six things. Five are answered below from what the app
actually does; the sixth, the screen recording, only you can make.

Every claim here was checked against the code, not remembered. Where a line
says **YOU**, it is something no one but you can supply — do not guess at it,
and do not send the form with a placeholder still in it.

---

## 1. Screen recording

**YOU.** Record it on your own iPhone, in one take, in this order — it is the
order Apple's reviewer will try things in:

1. Launch from the home screen (shows the icon and the splash).
2. The sign-in screen. Type the demo student code and password.
3. **Today** — the day's classes.
4. **Week** — swipe across a couple of days.
5. **Grades** — the course list, then tap one course and show the component
   breakdown (Midterm 1, Midterm 2, Exam, with weights).
6. Back out, tap the **Semester 1** chip to show a different semester.
7. **Updates** — one announcement, opened.
8. **Profile** — the photo, the student rows, attendance, GPA.
9. Scroll to the bottom of Profile and **sign out**, then land back on sign-in.

Keep it under about three minutes. Say nothing — no voice-over is needed.
Upload it to Google Drive or iCloud with **link sharing on for anyone with the
link**, and paste that link. A link that asks the reviewer to log in is the
most common reason this step gets rejected twice.

Then write the device and OS yourself, from Settings → General → About:

> Recorded on iPhone **YOU — model**, iOS **YOU — version**: **YOU — link**

---

## 2. Purpose and audience

> Unify is a mobile client for the student portal of Dushanbe International
> Institute (DII) in Dushanbe, Tajikistan. It is for students enrolled at DII.
>
> It shows a signed-in student their own university data, read-only: their
> class timetable for today and for the week, announcements from the
> university, their attendance record, their marks for the current semester
> with the full breakdown behind each course (each midterm and exam, its
> weight, and what it contributed), and their GPA.
>
> It exists because the university portal is a desktop web application that is
> difficult to use on a phone, and a student checks their timetable on a phone
> several times a day. The app replaces opening portal.dii.tj in a mobile
> browser.

Two corrections to the draft you had: the app does **not** show the curriculum
or study plan — that screen was removed — and the marks are not inside
Profile, they are their own tab. Both would have been contradicted by the
recording.

---

## 3. How to access

> Log in on the first screen with the demo student account given in the
> Sign-In Information section of App Store Connect:
>
> Username: **YOU — demo student code**
> Password: **YOU — demo password**
>
> After signing in, the five tabs along the bottom are Today, Week, Grades,
> Updates and Profile. Marks are under Grades; tapping a course opens its
> component breakdown. Attendance and GPA are on Profile.
>
> Accounts are issued by the university registry to enrolled students. There is
> no sign-up inside the app and no way to create an account, so guideline
> 5.1.1(v) account deletion does not apply; a student can sign out from the
> bottom of the Profile tab, which erases the stored session and password from
> the device.

**Decide this before you send it.** The account you have been testing with is
a real student's: the reviewer would see that student's real name, photograph,
marks and attendance. If that is your own account, it is your call. If it is
not, ask DII IT to issue a throwaway demo account with invented data, because
handing a real student's record to a stranger is a worse problem than a
rejection.

---

## 4. External services

> The app talks to exactly one server: the DII student portal API at
> portal.dii.tj, which the university operates. Everything the app shows —
> authentication, timetable, announcements, attendance, marks and GPA — comes
> from it over HTTPS.
>
> There are no other network services of any kind. No Firebase, no push
> notification service, no analytics, no crash reporting, no advertising SDK
> and no third-party login. Notifications are scheduled locally on the device
> by the app itself; nothing is sent to the app from outside.
>
> There are no payments, no in-app purchases, no AI or machine-learning
> services, no advertising and no user-generated content.

Do not repeat the draft's line about Firebase Cloud Messaging. There is no
Firebase in this project and no push server; saying otherwise would commit you
to a data-collection disclosure that is not true.

---

## 5. Regional differences

> The app behaves identically everywhere. It has no region-specific content,
> pricing or features. What a student sees depends only on their own
> university record.

---

## 6. Authorization

> Unify is built in cooperation with Dushanbe International Institute and uses
> the university's official mobile API, which DII's IT department provides for
> this purpose.

Attach a letter. Apple accepts a short one on university letterhead; it does
not have to be notarised. Ask DII IT for something along these lines, in
English, signed and dated:

> Dushanbe International Institute confirms that [developer name] is
> authorised to publish the mobile application "Unify" for the use of DII
> students, and to access the Institute's student portal API at portal.dii.tj
> for that purpose.
>
> [Name], [position], Dushanbe International Institute. [Date.]

Ask for it as a PDF and attach it in App Store Connect under App Review
Information → Attachment.

---

## Before you reply

- The recording link opens for someone who is not signed in. Test it in a
  private window.
- The demo account in Sign-In Information still works, and the password has
  not been changed since you typed it in.
- The letter is attached, not merely promised.
- Nothing above still says **YOU**.
