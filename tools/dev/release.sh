#!/bin/bash
# Publishes a release: runs .github/workflows/release.yml on the current
# branch (it builds the Windows and Linux zips and makes the GitHub release),
# then waits until both downloads are live and prints the links.
#   bash tools/dev/release.sh v0.25.0
# Needs: a clean tree, the branch pushed (the workflow builds what is on
# GitHub), and the gh CLI signed in. The release check suite first:
#   python3 tools/dev/check.py release
set -euo pipefail
TAG="${1:?usage: release.sh <tag, e.g. v0.25.0>}"
REPO="${WLA_REPO:-georrrgess-jpg/What-Lies-Ahead}"
cd "$(dirname "$0")/../.."
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "release: tag must look like v1.2.3"; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "release: commit your changes first"; exit 1; }
git fetch -q origin "$BRANCH"
[ "$(git rev-parse HEAD)" = "$(git rev-parse "origin/$BRANCH")" ] || { echo "release: push $BRANCH first"; exit 1; }
if gh api "repos/$REPO/releases/tags/$TAG" >/dev/null 2>&1; then echo "release: $TAG already exists"; exit 1; fi

gh api -X POST "repos/$REPO/actions/workflows/release.yml/dispatches" \
  -f ref="$BRANCH" -f "inputs[tag]=$TAG" -F "inputs[prerelease]=false" >/dev/null
echo "release: started the release workflow for $TAG on $BRANCH"

base="https://github.com/$REPO/releases/download/$TAG"
for i in $(seq 1 60); do
  w=$(curl -s -o /dev/null -w '%{http_code}' -I "$base/WhatLiesAhead-windows-x86_64.zip" || echo 0)
  l=$(curl -s -o /dev/null -w '%{http_code}' -I "$base/WhatLiesAhead-linux-x86_64.zip" || echo 0)
  if [ "$w" = 302 ] && [ "$l" = 302 ]; then
    echo "release: $TAG is live"
    echo "  Windows: https://github.com/$REPO/releases/latest/download/WhatLiesAhead-windows-x86_64.zip"
    echo "  Linux:   https://github.com/$REPO/releases/latest/download/WhatLiesAhead-linux-x86_64.zip"
    exit 0
  fi
  sleep 45
done
echo "release: the downloads were not live after 45 minutes; check the workflow run:"
echo "  gh api repos/$REPO/actions/runs --jq '.workflow_runs[0] | {status, conclusion, html_url}'"
exit 1
