#!/usr/bin/env bash
# Fails if anything in this repository holds a name that must not be public, or a secret.
# Run before every push; CI runs it on every change.
#
# The list of names is private (publishing it would publish the names). It is a single extended
# regular expression, read from $FORBIDDEN_WORDS (a repository secret in CI) or from the file
# $FORBIDDEN_WORDS_FILE (default: ../../public-forbidden-words.txt, outside the repository).
# Only file names are printed on a hit: the lines themselves must not reach a public log.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
words="${FORBIDDEN_WORDS:-}"
list="${FORBIDDEN_WORDS_FILE:-../../public-forbidden-words.txt}"
if [ -z "$words" ] && [ -f "$list" ]; then words="$(tr -d '\r\n' <"$list")"; fi
if [ -z "$words" ]; then
  if [ "${FORK_PULL_REQUEST:-}" = true ]; then
    echo "Name check skipped: a fork's pull request cannot read the private list."
  else
    echo "No private list of names: set FORBIDDEN_WORDS or FORBIDDEN_WORDS_FILE."
    exit 1
  fi
fi
files=$(git ls-files --cached --others --exclude-standard || true)
if [ -n "$words" ]; then
  if [ -n "$files" ] && hits=$(printf '%s\n' $files | xargs grep -liE -e "$words" -- 2>/dev/null); then
    echo "Forbidden names in files:"; echo "$hits"; fail=1
  fi
  if git rev-parse --verify -q HEAD >/dev/null &&
    git log --format='%an %ae %cn %ce %s %b' | grep -qiE -e "$words"; then
    echo "Forbidden names in commit history"; fail=1
  fi
fi
if git rev-parse --verify -q HEAD >/dev/null &&
  # The committer may also be GitHub itself, for an edit made on github.com by that author.
  { git log --format='%ae'; git log --format='%ce' | grep -vx 'noreply@github.com'; } |
  grep -vx 'hello@creekx.io' | grep -q .; then
  echo "Commits must be authored as hello@creekx.io"; fail=1
fi
secrets='-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{30,}|npm_[A-Za-z0-9]{30,}|xox[abp]-|sk-[A-Za-z0-9]{20,}'
if [ -n "$files" ] && hits=$(printf '%s\n' $files | grep -v '^scripts/check-public\.sh$' | xargs grep -lE -e "$secrets" -- 2>/dev/null); then
  echo "Possible secrets in files:"; echo "$hits"; fail=1
fi
[ "$fail" = 0 ] && echo "Public check passed."
exit "$fail"
