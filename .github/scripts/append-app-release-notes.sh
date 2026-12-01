#!/usr/bin/env bash
# Appends the Kellnr release notes to a chart release whose appVersion changed.
# Usage: append-app-release-notes.sh <chart dir>   (DRY_RUN=1 prints instead of editing)
set -euo pipefail

chart_dir="${1:?chart dir required}"
app_repo="kellnr/kellnr"
marker="<!-- kellnr-app-release-notes -->"

name="$(yq -r '.name' "$chart_dir/Chart.yaml")"
version="$(yq -r '.version' "$chart_dir/Chart.yaml")"
app_version="$(yq -r '.appVersion' "$chart_dir/Chart.yaml")"
tag="$name-$version"

if ! body="$(gh release view "$tag" --json body --jq .body 2>/dev/null)"; then
  echo "No release $tag, nothing to do."
  exit 0
fi
if grep -qF "$marker" <<<"$body"; then
  echo "Release $tag already has the Kellnr release notes."
  exit 0
fi

prev_tag="$({ git tag -l "$name-*"; echo "$tag"; } | sort -uV | grep -x -B1 -F "$tag" | head -n1)"
if [[ "$prev_tag" == "$tag" ]]; then
  echo "No chart release before $tag."
  exit 0
fi
prev_app_version="$(git show "$prev_tag:$chart_dir/Chart.yaml" | yq -r '.appVersion')"
if [[ "$prev_app_version" == "$app_version" ]]; then
  echo "appVersion unchanged since $prev_tag ($app_version)."
  exit 0
fi

# All app releases after the previous appVersion up to the new one, newest first.
app_versions="$(
  gh release list -R "$app_repo" --limit 100 --exclude-drafts --exclude-pre-releases \
    --json tagName --jq '.[].tagName | ltrimstr("v")' |
    { cat; echo "$prev_app_version"; echo "$app_version"; } | sort -uV |
    sed -n "/^${prev_app_version//./\\.}\$/,/^${app_version//./\\.}\$/p" | sed 1d | sort -rV
)"

notes="$(mktemp)"
{
  printf '%s\n\n%s\n## Kellnr %s → %s\n' "$body" "$marker" "$prev_app_version" "$app_version"
  for v in $app_versions; do
    printf '\n'
    gh release view "v$v" -R "$app_repo" --json body --jq .body
  done
} >"$notes"

if [[ -n "${DRY_RUN:-}" ]]; then
  cat "$notes"
else
  gh release edit "$tag" --notes-file "$notes"
  echo "Added Kellnr $prev_app_version → $app_version release notes to $tag."
fi
