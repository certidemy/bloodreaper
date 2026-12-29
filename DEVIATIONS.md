# BloodReaper deviations from Hemoglobin

Forked from Hemoglobin v0.6.4. Every change we make is listed here, with the reason.

## Brand and name (commits "Brand:" and "Rebrand to BloodReaper")
- New-tab logo and app icon are our reaper; wordmark B and R in red.
- Name "Hemoglobin" -> "BloodReaper" throughout the UI and text.
- User agent product token Hemoglobin/$VERSION -> BloodReaper/$VERSION (with the matching markers in net/request.blood and the interface regex, kept in step).
- Accent --badge -> #d11a2a (our red); faint blood at the window edges (#veins).
- Still pointing upstream, to change when we have our own channel: update-check and issue links (G-man3207/Hemoglobin), website link (hemoglobin.io).
- `--version` still prints the short command name "hemo" (to revisit).

## Toolchain: 128-bit division builtin (commit "Add __udivti3…")
- `builtins128.c` provides __udivti3/__umodti3/__divti3/__modti3, declared in package.blood's Windows Link c_sources.
- Why: this local LLVM toolchain ships without compiler-rt's builtins library, so the engine crypto's 128-bit division (prime math) had no __udivti3 to link against.
- Safety: plain shift-subtract long division, verified against JS BigInt over 64,090 cases (all edges + random) with zero mismatches. Confirmed live: HTTPS loads and bad certificates are refused.

## Security posture (verified 28 Dec 2026, same as upstream)
- Sandbox 15/15 held; file access 6/6 blocked; TLS bad certs (expired, self-signed, wrong-host) refused; page processes locked in a Windows AppContainer.
- Shared gaps to address (present in upstream too): revoked and sha256-only certs still open; a runaway regex can hang its own tab ~12-25s then recover.

## Release signing keys (v0.1.2)

The two public keys in `newer.blood` `RELEASE_KEYS` were replaced with **our own**
ed25519 release keys; upstream's are not ours to sign with, so with them in place no
BloodReaper release could ever auto-update. Private halves are kept outside the repo
(`~/.cr/.bloodreaper-signing/`). Releases are now signed per `RELEASING.md`. Because
0.1.0/0.1.1 shipped with the old keys, those installs need one manual reinstall to
cross onto our signed line; 0.1.2 onward auto-update.

## App icon and registration

Blood has no icon field and the local LLVM toolchain has no resource compiler, so the
reaper icon is shipped as `app.ico` in the release zip and `install.ps1` points the
Start-menu shortcut, Default-Apps icon and the "Installed apps" entry at it.

## Updates stay human-gated; visible update button (v0.1.4)

Decision: updates are detected automatically but **applied only on a human click**. We
considered exposing an agent-triggerable update (so a user's agent could apply a release
for them) and rejected it on a security review.

Why rejected: the ed25519 signature + strictly-newer check means the *contents* of an
update are safe whoever triggers it. But the human click is a defense-in-depth layer
behind the signature. Removing it for the automation/driver channel would:
  1. turn a key compromise (our private key lives on the maintainer's disk) or any flaw
     in verify/parse from "needs someone to click" into a silent, unattended compromise;
  2. let the parser-heavy apply path (gzip/tar/zip extract, tar reader `file_in`, the PE
     byte-flip in `put_beside`, write-then-exec) run unattended on attacker-influenced
     timing;
  3. widen a code-exec+persistence trigger onto the driver channel, which has not had a
     security review (and the engine still has known TLS gaps).
Mainstream browsers auto-update unattended, but via their own scheduler, not an exposed
automation channel. So the upstream `is_driven` guard in `look_for_newer` is correct and
is kept.

Instead we made the human gate *discoverable*: `#to-update`, a red blood-drop button with
a white up-arrow, sits just right of the address bar, hidden until an update is found,
then shown and gently pulsing. It is driven by the existing `hemo.on('newer', ...)` state
(wired in `ui/interface.blood`), clicking it runs the same `ui.update` the new-tab prompt
and menu entry do. No new command, no new trigger surface — only better visibility of the
one the user already controls.

## Look and controls (v0.1.5)

- `#to-update` now shows `brand/update.png` (a blood drop inside a ring of arrows, made by
  the maintainer with an image generator; the white background was removed) and sits where
  the + was: right of the address bar, in front of the settings button. With the tabs at the
  side it is beside the reload button. Still hidden until an update is found, still a human click.
- The + for a new tab is in the tab strip, behind the last tab, and stays in sight when the
  strip scrolls. `place_new()` keeps it there; the strip's own code only counts real tabs
  (`rows_of_strip()`), so the + is never closed, dragged or removed as if it were one.
- The large reaper behind the new-tab page is centred and large again. A rule for the logo
  (`#start svg`) had been stronger and shrank it.
- Hemoglobin's four-drop mark is gone from the last places that had it: the picture of our own
  tabs, the window/taskbar icon, `brand/icon.png`, and error pages. They use the reaper
  (`brand/small.png` and the logo's image). `MARK` in `browser.blood` became `REAPER`.

Tests: `ui/ui_tests.blood` compares these pictures with the files in `brand/` and checks the
window icon in each size. The strip was looked at with 1, 2, 16 and 40 tabs, in light and dark,
and with the tabs at the side.

The tab that shows has rounder corners and a curve at each side of its base, so that it runs
into the bar below and stands out among many. Only with tabs on top, and not in contrast themes.

Windows (taskbar, its previews, Alt+Tab): the program has no icon inside, so `icon()` in
`user32/run.blood` loads `app.ico` from the program's own folder, where `install.ps1` puts it.
That folder is as trusted as the program itself. Without the file Windows shows its usual icon.

`ui/ui_tests.blood` was changed where our layout differs: the first tab starts 12 pixels in, and
the keyboard passes one button more (settings, v0.1.3). New there: the + opens a tab, up to the
edge of a maximized window, and closes nothing.
