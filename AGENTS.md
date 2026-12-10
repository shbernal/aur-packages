# AI project guidelines

`aur-packages`: the PKGBUILDs of shbernal's AUR packages, one directory per package under `packages/`. This repo is the source of truth; the AUR repos are deploy targets written only by `publish.yml`.

- Key commands
  - `docker run --rm -v "$PWD:/repo:ro" -w /repo archlinux:base-devel scripts/check-package <pkg>`: what CI runs per package. Don't run it locally: push and let CI build.
  - `scripts/publish-package --dry-run <pkg>`: diff between this repo and the AUR
  - `docker run --rm -e HOST_UID="$(id -u)" -e GITHUB_TOKEN -v "$PWD:/repo" -w /repo archlinux:base-devel scripts/bump-packages`: bump everything to upstream

- Conventions
  - Use the terms in `GLOSSARY.md` and avoid the words under `_Avoid_`.
  - `.SRCINFO` is never committed; `publish-package` generates it.
  - Every versioned package has an `.nvchecker.toml` (`-git` packages don't). It is not published to the AUR.
  - `pkgctl` refuses nvchecker's `cmd` source. A package that has no other source is listed in `.github/nvchecker-cmd`.
  - namcap errors fail CI. An error expected for one package goes in `.github/namcap-exclude`, not a blanket skip.
  - Adding a package: create the dir with a PKGBUILD (and `.nvchecker.toml`), the AUR repo is created on first publish. Removing a dir doesn't touch the AUR; deletion is a manual AUR request.
  - We work in PRs. CI green on the first run: merge. A red run counts even if a re-run goes green; re-run only to tell a flake from a break.


- Secrets
  - `aur` environment (main only, required reviewer): `AUR_SSH_PRIVATE_KEY` (dedicated CI key, not the personal one), `AUR_KNOWN_HOSTS`.
  - `aur-nightly` environment (main only, no reviewer): the same two secrets, used only for `-nightly-bin` packages.
  - `UPDATES_TOKEN`: fine-grained PAT for this repo (contents, pull requests: write), so update PRs trigger CI.

- Iron Laws
  - State of the art AI models/harnesses need minimal guidance. Don't repeat yourself, don't babysit, don't be over-specific.
  - Only document items here when model diverges repeatedly from expected behavior. Don't document behaviors implemented without errors.
  - No journaling: code comments / documentation describe current state, they don't carry a log of their own edit history.
