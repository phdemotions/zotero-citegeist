#!/usr/bin/env bash
# OKF upstream drift check.
# Compares the last reviewed OKF SPEC commit (docs/STANDARDS.md) to the current
# upstream HEAD of SPEC.md in open-knowledge-format/open-knowledge-format.
# The pin is a SHA in GoogleCloudPlatform/knowledge-catalog, frozen since 2026-08-21, so it never
# matches a SHA in the live repo. The check compares the last reviewed commit instead.
# Exit: 0 = in sync · 3 = DRIFT · 2 = error. Never re-pins automatically.
set -uo pipefail
cd "$(dirname "$0")/.."

PINNED=$(grep -i 'Pinned commit' docs/STANDARDS.md | grep -oE '[a-f0-9]{40}' | head -1)
if [ -z "${PINNED:-}" ]; then
  echo "ERROR: no pinned commit found in docs/STANDARDS.md"; exit 2
fi

REVIEWED=$(grep -i 'Last reviewed commit' docs/STANDARDS.md | grep -oE '[a-f0-9]{40}' | head -1)
if [ -z "${REVIEWED:-}" ]; then
  echo "ERROR: no last reviewed commit found in docs/STANDARDS.md"; exit 2
fi

HEAD=$(gh api 'repos/open-knowledge-format/open-knowledge-format/commits?path=SPEC.md&per_page=1' \
  --jq '.[0].sha' 2>/dev/null)
# gh prints an error's JSON body on stdout, so only a SHA counts as an answer.
if [[ ! "$HEAD" =~ ^[a-f0-9]{40}$ ]]; then
  echo "ERROR: could not fetch upstream HEAD (gh auth, network, or the repo moved?)"; exit 2
fi

if [ "$REVIEWED" = "$HEAD" ]; then
  echo "OKF: nothing new — last reviewed ${REVIEWED:0:12} == upstream HEAD (pinned ${PINNED:0:12})"
  exit 0
fi

echo "OKF DRIFT DETECTED"
echo "  pinned:   $PINNED (GoogleCloudPlatform/knowledge-catalog)"
echo "  reviewed: $REVIEWED"
echo "  upstream: $HEAD"
echo "  diff:     https://github.com/open-knowledge-format/open-knowledge-format/compare/${REVIEWED}...${HEAD}"
echo "  action:   review the SPEC.md diff, then set the last reviewed commit in"
echo "            ~/developer/docs/standards/okf-adoption.md (canonical) + docs/STANDARDS.md."
echo "            Re-pin only to adopt a new version."
exit 3
