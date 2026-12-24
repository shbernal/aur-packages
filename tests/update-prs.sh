#!/usr/bin/env bash
set -euo pipefail
script=$(realpath scripts/open-update-prs)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q -b main
git config user.name test
git config user.email test@example.org
git init -q --bare origin.git
git remote add origin "$tmp/origin.git"
for pkg in a a-bin b c; do
  mkdir -p "packages/$pkg"
  echo "github = \"owner/${pkg%-bin}\"" > "packages/$pkg/.nvchecker.toml"
  echo pkgver=1 > "packages/$pkg/PKGBUILD"
done
git add packages
git commit -qm base
sed -i s/pkgver=1/pkgver=2/ packages/*/PKGBUILD

export PATH="$tmp:$PATH"
cat > gh <<'SH'
#!/usr/bin/env bash
set -eu
case "$*" in
  'pr list --state all --head update/c-2 '*) echo CLOSED ;;
  'pr list --state all --head update/b-2 '*) if [[ -f created ]]; then echo OPEN; fi ;;
  'pr list '*) ;;
  'pr create --head update/a-2 '*) [[ -f created ]] || exit 1; echo "$*" >> calls ;;
  'pr create --head update/b-2 '*) echo "$*" >> calls ;;
  *) exit 2 ;;
esac
SH
chmod +x gh
# A failed PR creation leaves a branch, while unrelated Upstreams proceed.
if "$script" >log 2>&1; then exit 1; fi
grep -q 'Failed to open Update PR for owner/a 2' log
grep -q 'create --head update/b-2' calls
[[ $(git diff --name-only HEAD origin/update/a-2) == $'packages/a-bin/PKGBUILD\npackages/a/PKGBUILD' ]]
[[ $(git diff --name-only HEAD origin/update/b-2) == packages/b/PKGBUILD ]]
[[ -z $(git ls-remote origin refs/heads/update/c-2) ]]
git diff --cached --exit-code

touch created
# A different Bump on the same branch is unsafe to recover.
echo unexpected >> packages/a/PKGBUILD
if "$script" >log 2>&1; then exit 1; fi
grep -q 'differs from expected Bump' log
sed -i '/unexpected/d' packages/a/PKGBUILD
"$script"
grep -q 'create --head update/a-2' calls
[[ $(grep -c "^pr create " calls) == 2 ]]
