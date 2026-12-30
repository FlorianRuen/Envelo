#!/usr/bin/env bash
# Updates pubspec.lock after a pubspec.yaml changed, with the lowest version
# each changed constraint allows. `flutter pub get` alone takes the newest
# one, which may be younger than the age Renovate waits for
# (minimumReleaseAge in renovate.json): for ^3.9.4 it takes 3.9.5.
# Packages the workspace does not name itself keep pub's choice.
#
# Usage, at the root of the repository: tool/update_lock.sh
# Run by .github/workflows/renovate-lock.yml.
set -euo pipefail

versions() {
  awk '/^  [a-z0-9_]+:$/ { sub(":", "", $1); name = $1 }
       /^    version:/ { print name, $2 }' pubspec.lock | LC_ALL=C sort
}

before=$(mktemp)
trap 'rm -f "$before" "$before.versions"' EXIT
cp pubspec.lock "$before"
versions > "$before.versions"

flutter pub get

direct=()
while read -r name _; do
  if git ls-files -z -- '*pubspec.yaml' | xargs -0 grep -qE "^  $name:"; then
    direct+=("$name")
  fi
done < <(versions | LC_ALL=C comm -13 "$before.versions" -)

if [[ ${#direct[@]} -gt 0 ]]; then
  echo "Lowest allowed version of: ${direct[*]}"
  cp "$before" pubspec.lock
  flutter pub downgrade "${direct[@]}"
fi
