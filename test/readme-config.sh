#!/usr/bin/env bash
# Run from the package root after the host contract has installed the service.
set -euo pipefail
cli=${1:?expected an absolute path to the Lekalo CLI}
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
unset LEKALO_SERVICES LEKALO_PROJECT LEKALO_RUNTIME_LOCK
export LEKALO_PACKAGE_HOME="$scratch/cache"

# Replace only the repository coordinate so discovery exercises this checkout.
package=$(pwd -P)
mkdir -p "$scratch/project/nested"
awk -v local_package="path:$package" '
  /^```yaml$/ { inside = 1; next }
  /^```$/ { inside = 0 }
  inside && $2 == "gh/ichinya/lekalo-ruby" { sub(/gh\/ichinya\/lekalo-ruby/, local_package); count++ }
  inside { print }
  END { if (count != 1) exit 1 }
' README.md > "$scratch/project/lekalo.yaml"
cd "$scratch/project"
touch Gemfile
"$cli" --json runtime lock
cd nested
"$cli" --json init --adopt --dry-run | jq -e '
  .detection | .basis == "manifest" and .candidates == [".."] and
  any(.manifests[]; .path == "Gemfile" and .detail == "ruby")
'
