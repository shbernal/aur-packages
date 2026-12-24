#!/usr/bin/env bash
set -euo pipefail
script=$(realpath scripts/merge-update-prs)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q -b main
git config user.name test
git config user.email test@example.org
mkdir -p packages/a .github
echo a > .github/auto-merge
pkg=packages/a/PKGBUILD
printf "pkgver=1.0\npkgrel=2\nsha256sums=('%064d')\n" 1 > "$pkg"
git add .
git commit -qm base

export GITHUB_REPOSITORY=owner/repo ACTIONS_READ_TOKEN=read GH_TOKEN=write PATH="$tmp:$PATH"
cat > gh <<'SH'
#!/usr/bin/env bash
set -eu
case "$*" in
  'run list '*)
    [[ $GH_TOKEN == read ]]
    echo "[{\"attempt\":$attempt,\"status\":\"completed\",\"conclusion\":\"$result\"}]"
    ;;
  'api graphql '*)
    cat <<JSON
{"data":{"repository":{"pullRequest":{"state":"OPEN","isDraft":false,"headRefOid":"$sha",
"baseRefName":"main","mergeStateStatus":"CLEAN","reviewDecision":null,
"reviewRequests":{"totalCount":0},"latestReviews":{"pageInfo":{"hasNextPage":false},"nodes":[]},
"reviewThreads":{"pageInfo":{"hasNextPage":false},"nodes":[{"isResolved":$resolved}]}}}}}
JSON
    ;;
  'pr merge '*)
    [[ $GH_TOKEN == write ]]
    [[ $* == "pr merge https://github.com/owner/repo/pull/1 --squash --match-head-commit $sha" ]]
    touch merged
    ;;
  *) exit 2 ;;
esac
SH
chmod +x gh
candidate() {
  git add "$pkg"
  sha=$(git commit-tree "$(git write-tree)" -p HEAD -m Bump)
  export sha
  echo "https://github.com/owner/repo/pull/1 $sha" > "prs"
}
printf "pkgver=1.1\npkgrel=1\nsha256sums=('%064d')\n" 2 > "$pkg"
candidate
export attempt=1 result=success resolved=true
attempt=2 "$script" prs
result=failure "$script" prs
resolved=false "$script" prs
echo b > .github/auto-merge
"$script" prs
echo a > .github/auto-merge
[[ ! -e merged ]]
"$script" prs
[[ -e merged ]]
rm merged
echo 'depends=(foo)' >> "$pkg"
candidate
"$script" prs
[[ ! -e merged ]]
