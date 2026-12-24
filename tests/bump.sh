#!/usr/bin/env bash
# A failed Upstream must leave no partial Bumps, including its sibling Packages.
set -euo pipefail
script=$(realpath scripts/bump-packages)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir .github bin
echo custom >.github/nvchecker-cmd
for pkg in a a-bin b custom; do
  mkdir -p "packages/$pkg"
  echo "github = \"${pkg%-bin}\"" > "packages/$pkg/.nvchecker.toml"
  echo pkgver=1 > "packages/$pkg/PKGBUILD"
done
unset GITHUB_TOKEN
export PATH="$tmp/bin:$PATH"
for name in pacman id chown; do ln -s /usr/bin/true "bin/$name"; done
cat > bin/sudo <<'SH'
#!/usr/bin/env bash
shift 2
case "$1" in
  nvchecker) echo '{"name":"custom","event":"updated","version":"2"}' ;;
  env)
    [[ ${4:-} != updpkgsums ]] || exit 1
    shift 8
    for pkg in "$@"; do echo pkgver=2 > "$pkg/PKGBUILD"; done
    [[ $1 == b ]]
    ;;
  *) exit 2 ;;
esac
SH
echo -e '#!/usr/bin/env bash\necho 1' > bin/vercmp
chmod +x bin/{sudo,vercmp}
if "$script" >log 2>&1; then exit 1; fi
grep -q "Failed to bump custom" log
grep -q "Failed to bump a" log
for pkg in a a-bin custom; do grep -qx pkgver=1 "packages/$pkg/PKGBUILD"; done
grep -qx pkgver=2 packages/b/PKGBUILD
