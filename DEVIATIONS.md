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
