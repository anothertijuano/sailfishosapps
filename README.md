# sailfishosapps

A self-hosted Sailfish OS RPM repository (**aarch64**), served from GitHub
Pages. Two channels: **stable** (full releases) and **dev** (pre-releases).

Packages and repository metadata are GPG-signed, so PackageKit (`pkcon`) can
validate them after you import the public key.

## For users

```sh
# 1. Import the repository signing key (once)
devel-su rpm --import https://anothertijuano.github.io/sailfishosapps/signing-key.gpg

# 2. Add the channels you want
devel-su ssu ar sailfishosapps-stable https://anothertijuano.github.io/sailfishosapps/stable/aarch64/
devel-su ssu ar sailfishosapps-dev    https://anothertijuano.github.io/sailfishosapps/dev/aarch64/

# 3. Refresh and install
devel-su pkcon refresh
devel-su pkcon install <package>
```

Storeman picks the packages up too, since this is a standard RPM repository.

## Repository layout

```
stable/aarch64/   # stable RPMs + repodata/ (signed)
dev/aarch64/      # dev RPMs + repodata/ (signed)
signing-key.gpg   # public signing key (armored)
apps.txt          # allow-list of app repos that may publish here
```

## How it works

1. Each app lives in its own repository. Its workflow (`templates/release.yml`)
   builds the RPM in the Sailfish OS Platform SDK (`5.2.0.15`, `aarch64`),
   attaches it to the GitHub Release, and fires a `repository_dispatch` here.
   A pre-release targets `dev`, a full release targets `stable`.
2. `.github/workflows/ingest.yml` receives the dispatch, validates the repo
   against `apps.txt`, downloads the RPMs, GPG-signs them, reindexes with
   `createrepo_c`, signs `repomd.xml`, and pushes the result to GitHub Pages.

## For app maintainers

1. Copy `templates/release.yml` into your app repo as
   `.github/workflows/release.yml`.
2. Add a secret `REPO_DISPATCH_TOKEN` — a **fine-grained PAT** with only
   **Contents: write** on `anothertijuano/sailfishosapps`.
3. Add your app (`owner/name`) to `apps.txt` via a PR.
4. Publish a GitHub Release. Pre-release → `dev`, full release → `stable`.

Your app repo needs a standard `mb2` project layout (an `rpm/<name>.spec` file
at the top level), since the build uses the Sailfish SDK's `mb2`.

## Signing key

| Field       | Value                                                      |
|-------------|------------------------------------------------------------|
| Key ID      | `8B8F963D244D2C87`                                         |
| Fingerprint | `85AA 4F87 A2A2 6CFD 55C4 8B23 8B8F 963D 244D 2C87`        |
| User ID     | `Andrade <andrade@tijuano.dev>`                            |

The **private** key is stored as the `GPG_SIGNING_KEY` Actions secret in this
repository and never leaves its workflow. The public key is committed as
`signing-key.gpg` and is also copied into each channel's `repodata/` as
`repomd.xml.key`.

## GitHub Pages

Set **Settings → Pages → Source → Deploy from a branch → `main` → `/ (root)`**.

## Local development

```sh
# Rebuild metadata for a channel
createrepo_c --update <channel>/aarch64

# Regenerate the web index for a directory
bash scripts/gen-index.sh <channel>/aarch64 "sailfishosapps / <channel> / aarch64"
```

## Secrets (this repository)

| Secret            | Purpose                                      |
|-------------------|----------------------------------------------|
| `GPG_SIGNING_KEY` | Armored private signing key (ASCII)          |

## Secrets (each app repository)

| Secret                | Purpose                                                       |
|-----------------------|---------------------------------------------------------------|
| `REPO_DISPATCH_TOKEN` | Fine-grained PAT, Contents: write on `sailfishosapps` only    |
