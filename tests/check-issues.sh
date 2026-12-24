#!/usr/bin/env bash
set -euo pipefail
export GITHUB_RUN_ID=123 GITHUB_REPOSITORY=example/repo GITHUB_SERVER_URL=https://github.com
export PACKAGES='["broken","still-broken","fixed","ok"]'
gh() {
  case "$*" in
    *'/jobs?'*) echo '{"jobs":[{"name":"build (broken)","conclusion":"failure"},{"name":"build (still-broken)","conclusion":"failure"},{"name":"build (fixed)","conclusion":"success"},{"name":"build (ok)","conclusion":"success"}]}' ;;
    *'/issues?'*) echo '[{"number":1,"user":{"login":"github-actions[bot]"},"body":"<!-- scheduled-check:fixed -->"},{"number":2,"user":{"login":"github-actions[bot]"},"body":"<!-- scheduled-check:still-broken -->"},{"number":3,"user":{"login":"somebody"},"body":"<!-- scheduled-check:broken -->"}]' ;;
    *) echo "$*" ;;
  esac
}
export -f gh
out=$(scripts/check-issues)
[[ $(grep -Ec '^(issue|api) ' <<<"$out") == 3 ]]
[[ $out == *"issue create --title Scheduled Check failed for broken "* ]]
[[ $out == *"PATCH repos/{owner}/{repo}/issues/2 "* ]]
[[ $out == *"issue close 1 "* ]]
