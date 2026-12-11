#!/usr/bin/env bash
# Spec 0007, R6: a pull request that changes the app's or a package's code
# adds its bullet to both changelogs, unless it has the "no changelog"
# label. Changing only one of the two files always fails.
#
# Usage: tool/check_changelog.sh <base sha> <head sha> [skip]
#   skip: "true" when the pull request has the "no changelog" label.
# Run by .github/workflows/changelog.yml.
set -euo pipefail

base=$1
head=$2
skip=${3:-false}

changed=$(git diff --name-only "$base...$head")

has() { grep -qxF "$1" <<< "$changed"; }

en=false fr=false
has CHANGELOG.md && en=true
has CHANGELOG.fr.md && fr=true

if [[ $en != "$fr" ]]; then
  if [[ $en == true ]]; then
    missing=CHANGELOG.fr.md
  else
    missing=CHANGELOG.md
  fi
  echo "::error title=Changelog::Only one changelog changed: add the same bullet to $missing (CONTRIBUTING.md, \"Changelog\")."
  exit 1
fi

code=$(grep -E '^(app/lib/|packages/[^/]+/lib/)' <<< "$changed" || true)
if [[ -z $code || $en == true ]]; then
  echo "Changelog: OK."
  exit 0
fi

if [[ $skip == true ]]; then
  echo "Changelog: code changed, skipped by the \"no changelog\" label."
  exit 0
fi

echo "Code changed without a changelog entry:"
sed 's/^/  /' <<< "$code"
echo "::error title=Changelog::Add one bullet for the people who use Envelo under \"Unreleased\" in CHANGELOG.md and under \"Pas encore publié\" in CHANGELOG.fr.md. If nothing changes for them (a refactor, an internal change), add the \"no changelog\" label instead. See CONTRIBUTING.md, \"Changelog\"."
exit 1
