#!/usr/bin/env bash
#
# Unify — generate a strong admin code, and print the one line that sets it.
#
#   ./tool/new_admin_code.sh        a 16-character code
#   ./tool/new_admin_code.sh 20     longer, if you prefer
#
# The code is generated here, on this machine, by the operating system's
# cryptographic random source, and printed once to this terminal. It is never
# written to a file, never committed, and never sent anywhere — which is the
# whole point of doing it locally rather than having it typed out in a chat.
#
# Readme §10: the admin code never appears in the app or the repository.

set -euo pipefail

readonly PROJECT_REF='kcsixsoctfktfarcxupd'
readonly LENGTH="${1:-16}"

if ! [[ "$LENGTH" =~ ^[0-9]+$ ]] || (( LENGTH < 12 )); then
  echo "Length must be a number, and at least 12 — redeem_code only compares" >&2
  echo "a typed code against the admin hash once it is 12 characters or more." >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "This needs python3.  On Arch:  sudo pacman -S python" >&2
  exit 1
fi

# `secrets` draws from the OS entropy pool, not the seeded PRNG `random` uses.
#
# The alphabet is the same one join codes use: no 0/O and no 1/I/L, so the code
# can be read off a screen and typed on a phone keyboard without ambiguity.
# 31 symbols over 16 places is about 10^23 combinations.
CODE=$(python3 -c '
import secrets, sys
alphabet = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
print("".join(secrets.choice(alphabet) for _ in range(int(sys.argv[1]))))
' "$LENGTH")

bold=$'\033[1m'; dim=$'\033[2m'; amber=$'\033[33m'; reset=$'\033[0m'

cat <<EOF

  ${bold}Your admin code${reset}

      ${amber}${bold}${CODE}${reset}

  ${dim}Write it down now. It is bcrypt-hashed in the database, so nobody —
  including you — can read it back. Lose it and you just run this again.${reset}

  ${bold}1.${reset}  Paste this into the SQL editor and press Run:

      ${bold}select public.set_admin_code('${CODE}');${reset}

      ${dim}https://supabase.com/dashboard/project/${PROJECT_REF}/sql/new${reset}

  ${bold}2.${reset}  Type the code into the course-code box on the welcome screen.
      The six boxes merge into one field once you pass six characters.

  ${dim}Running this again replaces the code and signs out every admin device.
  Never use the demo codes on a real project: they are written down in this
  repository, so they are public.${reset}

EOF
