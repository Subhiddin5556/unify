# Contributing

Thanks for looking. This is a small app with a few firm opinions, and knowing
them up front saves a round of review.

## Getting set up

```bash
git clone https://github.com/obarotov/unify.git
cd unify
./build.sh run      # on a connected Android phone or emulator
```

`./build.sh doctor` checks the toolchain and stops if something is missing.
Full setup notes are in [docs/development.md](docs/development.md).

You will need `env/portal.json` — it is in the repository, because this one is
private and nobody can build anything useful without it. A build without it
answers 403 to every request, and the sign-in screen says so.

The portal only accepts connections from inside Tajikistan. Outside it, the app
builds and runs and the sign-in screen is as far as you get.

## Before you open a pull request

```bash
./build.sh test
```

That runs the analyser and the whole suite — 334 tests, about twenty seconds.
CI runs the same thing, plus `dart format` and a check that the generated
translations are current, so:

```bash
dart format lib test tool
flutter gen-l10n
```

## The house rules

These are not style preferences; each one is load-bearing, and the reasoning is
in [docs/architecture.md](docs/architecture.md).

**The app is always dark.** There is no light theme and no toggle. Please do not
add one.

**Nothing is invented.** If the portal does not send it, the screen says so.
This matters most on attendance: a figure that disagrees with the registry is
worse than no figure, because a student cannot tell which number to believe.
The attendance card shows the portal's own counts and no threshold of ours.

**Every user-facing string** goes through `lib/l10n/app_en.arb`. No hardcoded
text in a widget, ever — the day this app is translated into Russian and Tajik
is the day that rule pays for itself.

**`lib/domain/` never imports Flutter.** It is plain Dart, so it can be tested
without a widget tree, and the resolver it holds is the one place a day is
computed. Screens, the home screen widget and the reminder planner all call it,
so they cannot disagree about what is on a Tuesday.

**Keep an eye on what you ask the portal for.** Every request is budgeted in
`lib/data/sync_policy.dart`, and `test/domain/request_budget_test.dart` counts
what goes out. One phone is not the problem; an intake of them is. If you add a
call, add it to that test.

**Files stay under about 400 lines**, and there are no leftover TODOs.

## Commits

Write what changed and *why*, in the imperative, as the existing history does:

```
Fix a time that wrapped, drop policy nothing enforces, format the project
```

A body is welcome and usually necessary — the reason a change exists outlives
the change.

## Reporting something

Open an issue with what you expected, what happened, the phone and Android
version, and whether the app was built with `./build.sh`. Screenshots of a
wrong number are especially useful: the attendance figures come from the portal
and a mismatch is a real bug, not a rounding opinion.

Please do not put a student's portal password in an issue, including in a
screenshot of the sign-in screen.
