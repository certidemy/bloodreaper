# Releasing BloodReaper

The in-browser auto-updater (`newer.blood`) will **only** install a release that is
**signed with BloodReaper's release key**. Skip the signature and nobody auto-updates.

## What a release must contain

Attach these assets to the GitHub release (tag `vX.Y.Z`):

- `bloodreaper-windows-x86_64.zip` — contains `hemo.exe`, `remove.ps1`, `app.ico`.
- `SHA256SUMS` — **first line** `# version X.Y.Z`, then `<sha256>  <filename>` lines.
- `SHA256SUMS.sig` — raw 64-byte ed25519 signature of the `SHA256SUMS` bytes.

`install.ps1` (fresh installs) only checks `SHA256SUMS`; it tolerates the `# version`
line. The updater checks both the version line and `SHA256SUMS.sig`.

## Keys

Public halves are baked into `newer.blood` `RELEASE_KEYS` (primary, reserve).
Private halves live **outside git** at `~/.cr/.bloodreaper-signing/release-primary.key`
and `release-reserve.key` (PKCS#8 PEM, ed25519). Never commit them.

Changing `RELEASE_KEYS` means older installs (which carry the old keys) can no longer
auto-update — users must reinstall once to cross onto the new key line.

## Steps

1. Bump `VERSION` in `browser.blood` and `version` in `package.blood`.
2. Build: guarded no-LTO build of `hemo.main` → `hemo.exe`.
3. Stage `hemo.exe`, `packaging/remove.ps1`, `brand/app.ico` (as `app.ico`) and zip them:
   `tar -a -cf bloodreaper-windows-x86_64.zip -C stage hemo.exe remove.ps1 app.ico`
4. Sign:
   `node packaging/sign-release.mjs X.Y.Z ~/.cr/.bloodreaper-signing/release-primary.key ./out bloodreaper-windows-x86_64.zip`
   (writes `out/SHA256SUMS` + `out/SHA256SUMS.sig`).
5. `gh release create vX.Y.Z -R certidemy/bloodreaper --target main <zip> out/SHA256SUMS out/SHA256SUMS.sig --title ... --notes-file ...`
6. Push `main` so `install.ps1` at the raw URL is current.
