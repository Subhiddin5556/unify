#!/usr/bin/env python3
"""Generate PRIVACY.md from lib/l10n/app_en.arb.

Why this exists: Google Play requires a privacy policy at a **public URL**, in
App content. An in-app screen does not satisfy it, however complete the screen
is — and Unify's policy lived only in `PrivacyScreen`, which is why there was
nothing to put in that field.

The hosted copy is generated rather than written, for the same reason
`test/domain/privacy_claims_test.dart` exists: two copies of one promise drift,
and this one drifts silently. Change a sentence in `app_en.arb`, run this, and
the page Play reads says exactly what the app says.

    python3 tool/make_privacy.py

It writes PRIVACY.md beside pubspec.yaml. Host that file anywhere public — a
GitHub Pages site or a public gist is enough — and paste the URL into Play
Console. Hosting the *document* is not the app connecting to a second host:
nothing in `lib/` fetches it, and `privacy_claims_test.dart` still passes.
"""

import io
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The screen's own order: lead, then the three sections, then the footer.
SECTIONS = [
    ("privacyKeepsTitle", "privacyKeepsBody"),
    ("privacySendsTitle", "privacySendsBody"),
    ("privacyDeleteTitle", "privacyDeleteBody"),
]


def developer_email():
    """The address already shipped in the app, so the two cannot disagree."""
    source = io.open(
        os.path.join(ROOT, "lib/features/profile/contact_developer.dart"),
        encoding="utf-8",
    ).read()
    found = re.search(r"kDeveloperEmail\s*=\s*'([^']+)'", source)
    if not found:
        sys.exit("could not find kDeveloperEmail in contact_developer.dart")
    return found.group(1)


def app_version():
    source = io.open(os.path.join(ROOT, "pubspec.yaml"), encoding="utf-8").read()
    found = re.search(r"^version:\s*(\S+)", source, re.M)
    return found.group(1).split("+")[0] if found else "unknown"


def last_changed():
    """The date the policy text last moved, from git rather than from today."""
    try:
        out = subprocess.run(
            ["git", "log", "-1", "--format=%cs", "--", "lib/l10n/app_en.arb"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            timeout=20,
        )
        return out.stdout.strip() or "unreleased"
    except Exception:
        return "unreleased"


def main():
    arb = json.loads(
        io.open(os.path.join(ROOT, "lib/l10n/app_en.arb"), encoding="utf-8").read()
    )
    missing = [
        key
        for key in ["privacyLead", "privacyContact"] + [k for pair in SECTIONS for k in pair]
        if key not in arb
    ]
    if missing:
        sys.exit("app_en.arb is missing: %s" % ", ".join(missing))

    lines = [
        "# Unify — Privacy Policy",
        "",
        "**Unify** is a timetable app for students at the Danghara Institute of",
        "Innovation (DII). It is published by the developer named at the foot of",
        "this page and is not operated by the university.",
        "",
        "_Last updated: %s · applies to Unify %s and later._" % (last_changed(), app_version()),
        "",
        "> This page is the same text the app shows under **Profile → Privacy**.",
        "> It is generated from the app's own strings, so the two cannot disagree.",
        "",
        arb["privacyLead"],
        "",
    ]

    for title_key, body_key in SECTIONS:
        lines += ["## %s" % arb[title_key], "", arb[body_key], ""]

    lines += [
        "## Children",
        "",
        "Unify is for enrolled university students. It is not directed at",
        "children, has no age-gated content, and collects nothing beyond what is",
        "listed above.",
        "",
        "## Changes to this policy",
        "",
        "If what the app keeps or sends ever changes, this page and the screen",
        "inside the app change with it, in the same release.",
        "",
        "## Contact",
        "",
        arb["privacyContact"],
        "",
        "For anything about the app itself, or about this policy, write to",
        "**%s**." % developer_email(),
        "",
    ]

    out = os.path.join(ROOT, "PRIVACY.md")
    io.open(out, "w", encoding="utf-8").write("\n".join(lines))
    print("wrote %s (%d lines)" % (out, len(lines)))


if __name__ == "__main__":
    main()
