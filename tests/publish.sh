#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/repo/scripts"
cp scripts/{changed-packages,publish-targets,publish-package,publish-batch} "$tmp/repo/scripts/"
cd "$tmp/repo"
export GIT_ALLOW_PROTOCOL=file GIT_CONFIG_GLOBAL="$tmp/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name Maintainer
git config --global user.email maintainer@example.org
git init -qb main
mkdir -p packages/{alpha,beta,cat-nightly-bin}
touch packages/{alpha,beta,cat-nightly-bin}/PKGBUILD packages/alpha/.nvchecker.toml
git add .
git commit -qm initial
unset PACKAGE BEFORE

if BEFORE=bad-ref scripts/publish-targets 2>/dev/null; then exit 1; fi
if PACKAGE='alpha cat-nightly-bin' scripts/publish-targets 2>/dev/null; then exit 1; fi
if PACKAGE='../alpha' scripts/publish-targets 2>/dev/null; then exit 1; fi
[[ $(BEFORE=HEAD scripts/publish-targets) == '[]' ]]
[[ $(PACKAGE=beta scripts/publish-targets) == '[{"environment":"aur","packages":"beta"}]' ]]
echo bump >> packages/cat-nightly-bin/PKGBUILD
git commit -qam nightly
[[ $(BEFORE=HEAD^ scripts/publish-targets) == '[{"environment":"aur-nightly","packages":"cat-nightly-bin"}]' ]]
echo bump >> packages/alpha/PKGBUILD
git commit -qam reviewed
[[ $(BEFORE=HEAD^ scripts/publish-targets) == '[{"environment":"aur","packages":"alpha beta"}]' ]]

# Redirect both transport protocols to temporary local AUR repos.
git config --global "url.file://$tmp/aur/.insteadOf" ssh://aur@aur.archlinux.org/
git config --global --add "url.file://$tmp/aur/.insteadOf" https://aur.archlinux.org/
git remote add origin "$tmp/repo"
git init -qb master --bare "$tmp/aur/beta.git"
printf '#!/bin/sh\necho "pkgver = 1"\n' >scripts/srcinfo
chmod +x scripts/srcinfo
export GITHUB_STEP_SUMMARY="$tmp/summary"
if scripts/publish-batch alpha beta >"$tmp/log" 2>"$tmp/errors"; then exit 1; fi
grep -q 'alpha.git' "$tmp/errors"
grep -qx 'Failed to publish: alpha' "$tmp/summary"
[[ $(git -C "$tmp/aur/beta.git" ls-tree --name-only HEAD) == $'.SRCINFO\nPKGBUILD' ]]
[[ $(scripts/publish-package beta) == 'beta: AUR already in sync' ]]
