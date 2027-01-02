# BloodReaper deviations from Hemoglobin

Forked from Hemoglobin v0.6.4. Every change we make is listed here, with the reason.

## Brand and name (commits "Brand:" and "Rebrand to BloodReaper")
- New-tab logo and app icon are our reaper; wordmark B and R in red.
- Name "Hemoglobin" -> "BloodReaper" throughout the UI and text.
- User agent product token Hemoglobin/$VERSION -> BloodReaper/$VERSION (with the matching markers in net/request.blood and the interface regex, kept in step).
- Accent --badge -> #d11a2a (our red); faint blood at the window edges (#veins).
- Still pointing upstream, to change when we have our own channel: update-check and issue links (G-man3207/Hemoglobin), website link (hemoglobin.io).
- `--version` still prints the short command name "hemo" (to revisit).

## What the user can't get back waits for the disk

Bookmarks, passwords, passkeys, spaces, history, cookies, open tabs, site data and the settings beside them are flushed to the disk before the new file takes the place of the old one (`Fs.write_durable`). Before, a power cut on Windows at that moment could leave the new name with nothing in it, and the old file was gone. Caches and icons still don't wait, as they come again from the net. Hemoglobin told of the same bug in its notes for 0.8.1; this is our own change.

Test: "what the user can't get back is there once it is written, and replaces what was there before" in `browser/chores_tests.blood`. It proves that the files are written and replaced on Windows as before. No test here cuts the power.

## Toolchain: 128-bit division (own C file until v0.1.12, none since v0.1.14)
- Until Blood 0.0.25 nothing on this computer had __udivti3 and its kin, which the cryptography needs, so `builtins128.c` did. Blood 0.0.26 brings them in its own runtime, and the file is gone: less C of ours.
- Test: "numbers of 128 bits are divided right" in `net/net_tests.blood` multiplies back what comes out, over 20,000 random pairs and those at the edges.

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

## Updates, tabs and private windows (v0.1.6)

Built on Hemoglobin 0.6.6.

**The question before a restart.** `#renewal` in `ui/interface.blood` hangs below the update button. A click on
that fetches the update and shows how much has come, as a blood bag that fills. Then it asks "Restart now to finish the
update?", and only *Yes* there starts the browser again: the button in the menu, on the new tab and in the
settings all lead to this question now. It comes only in the window where somebody wanted the update, never takes the
keyboard by itself, and a click in its first half second does not count (`is_early`). The size a server names is only used for
the bag. What came is still checked against the signed sums, as before.

**What comes back after it.** `start_again` calls `part_with_last` (`past.blood`): tabs of the session *before* stay among
the closed ones but no longer open by themselves. Before, a restart from an empty tab opened the last session, in as many windows.

**Pictures of tabs.** With the mouse on a tab that doesn't show, `ui.peek` gives the interface a small JPEG of what the window
still has of its page (`Browser.peek` in `packed.blood`). The page doesn't hear of it and loads nothing, nothing is written to
the disk, only tabs of the same window are answered for, and the picture is dropped with the card. The strip has no
`title` on such tabs any more. New for our threat model: the interface sees small pictures of pages. It has no network and is
the one part that already draws over all of them.

**A held tab** follows the mouse (`glide`) and lets see what is below it. Outside the window its picture is half
transparent. `user32/give.blood` now gives Windows the colours without their alpha, which made it dark.

**Private windows come to the front on Windows.** Each is a program of its own, and Windows keeps such a one behind. The
browser starts it with `HEMO_COMES=1`, only when the user asked for one, which lets its first window come forward the way one
does after an update (`bring` in `user32/pane.blood`). It says nothing else, and isn't passed on to the next window that the browser starts.

"Report a Problem" and "Website" lead to our own repository.

Tests: `newer_tests.blood` (how much has come, what comes back), `tabs_tests.blood` (pictures, also of a packed page),
`ui/ui_tests.blood` (no restart without a yes, no yes right after the question, a held tab). The private window, the pictures
and the held tab were also tried in a real window. The picture that Windows shows of a tab outside of it was not.

## Windows through the graphics card (v0.1.7)

**What was wrong.** Hemoglobin copies a window's picture to the screen with GDI, row by row. The compositor of Windows sometimes
took it halfway, so a line went through pictures while they scrolled. It waits for a better moment (`is_read` in `user32/run.blood`),
which was not enough in high windows.

**What is different.** `Pane.by_card` in `user32/film.blood`: on a computer with a graphics card every window goes the way that only
windows with a film went before, through Direct3D 11 and DirectComposition, and each picture comes to the screen at once. The first
picture of a window is still copied by GDI, because a card can take a moment to begin. The compiler for shaders is only loaded for films.

**For safety.** The card gets finished pixels of the window, never anything a page wrote for it: no shader, no command and no size of
a page's choosing. Pages stay in their sealed processes and still reach no driver. After two failures of the card, GDI draws that
window for good, as before.

**Test.** 480 pictures of the screen, recorded while a page with numbered rows scrolls in a window 980 pixels high, at 60 Hz: 0.1.6 had 77 torn
ones, this version 0 in two runs. The page moved in 231 of them before, and in 391 and 397 now. It costs about 50 MB more for the window.

## Freezes, Reload and lists (v0.1.8)

**Numbers in front of long texts.** `parseInt` and `parseFloat` answered `NaN` for a text with more than 1000 characters behind the number when
something else than ASCII came later, because the start they cut off was only a part of the other text, which they didn't look into. Google sends
the panel of a picture in pieces with their length in front, and its script went on forever. Now `Vm.ascii_start` in `engine/js/number.blood`
only takes what can belong to a number, and copies that. The same fault is in Hemoglobin.

**Reload in "This page doesn't answer".** The message stayed until the next page had come. `Browser.reload` takes it back at once.

**What can be clicked shows it.** Rows of all lists have a shade under the mouse, and rows, tabs and buttons the hand. The buttons of the window
itself keep the arrow.

**For safety.** Nothing changes: no new right, and nothing more that a page can reach.

**Test.** `engine/js/number_tests.blood`, `tabs_tests.blood`. By hand: five pictures in Google one after the other, and in a real window a page
that hangs, its Reload, and the mouse over a row.

## 3D with the graphics card (v0.1.9)

**Why.** Until now the processor drew all of WebGL. That is safe and slow: scenes with many objects or large windows stutter.

**How it goes.** The engine still does all that WebGL says, and checks it. When a page has shown three pictures of a scene (`ENOUGH`), the browser
starts a process that draws for this page, the Bloodpainter (`painter.blood`, `hemo --paint`). The engine then sends it orders
(`engine/gl/deal.blood`) instead of drawing itself, and Direct3D 11 does them (`user32/card.blood`). Shaders are turned into Direct3D's own
form by our own code (`engine/gl/card.blood`). No shader compiler of Microsoft's or anybody else's is loaded for pages.

**What is different for safety.**
- The page's process gets nothing new. It still can't reach a driver, a window or the graphics half of the kernel. It only has two pipes to its Bloodpainter.
- Each page process has a Bloodpainter of its own, with nothing of other pages in it, and gets one in its life. If that ends, for whatever reason, the
  page loses its picture as WebGL foresees, and the processor draws from then on.
- A shader goes there as the page wrote it, and the Bloodpainter reads and translates it again by itself. So a page that somebody took over can't
  hand the card code of its own.
- Everything else that comes in is checked there again: numbers, sizes, levels, layers, and that a colour is a colour and a depth a depth.
- A page may have 3 GB on the card. Who wants more gets no card.

**What a Bloodpainter may that a page may not.** It is locked in as a page is: a container without rights, a job with one process that ends with the browser, no new
code, no file, no network, no other process. Four things had to be loosened, each because no driver works without it:
1. libraries that aren't Microsoft's, since drivers are of others (bit 44 of `POLICIES`),
2. the graphics half of the kernel (bit 28),
3. reading the registry, where Windows says which library the driver is,
4. its token is still the user's, or Windows gives it no card. What keeps it from their files is the container.

So the driver is what an attacker can reach that they couldn't before. That is the price of fast 3D in every browser. A mistake in a driver is a mistake in
the kernel, and nothing here protects from that.

**What a page can find out.** Cards round in ways of their own, by which websites tell computers apart. The first pictures are drawn by
the processor, which rounds the same everywhere, and the name of the card isn't told. A page that shows more than three pictures and reads them can still see how the card
rounds.

**What stays on the card (Dec 29).** Copies between images are done there, also of a depth beside a stencil and of images with many samples. Before, each one came back to
the processor, and Godot waited for that in every frame: 6.6 pictures a second became about 42. Two small shaders that copy a depth are stored as finished Direct3D code in
`user32/card.blood`. They are the only ones that didn't come out of our translator, and no page can change them.

**Not done.** One draw may have 134 million corners, and more than that costs the page the card. But a page can still ask for much in each pixel, and keep the
card busy until Windows resets it after two seconds. Then the whole screen flickers.
Lines, mipmaps, a few formats and some blits still go by way of the processor.

**Test.**
- "scenes by chance look the same …": 12 made-up scenes, drawn by the processor, by Windows in place of a card and by a card.
- "whatever a page that was taken over says to its painter …": made-up hostile orders. 150 seeds with 720 orders each were run. The first runs found two holes, both
  closed: a depth taken for a colour, which made Direct3D use an object as one of another kind, and states that were given back in the middle of a draw that
  still used them (found by reading, not by the test).
- "on Windows a painter reaches nothing but the card and its page": what a Bloodpainter that was taken over tries, and must not get.

## Large pictures that turn, and small things in the window (v0.1.9)

**Turned pictures** (`Canvas.draw_bitmap`). A large picture that shows small and turned is shrunk first. That was done anew for each piece and each frame, so a ring of 48 panes had
2.8 pictures a second. Now it is shrunk to one of eight sizes per doubling, and kept: 22.8. It can be up to a twelfth larger than what is needed, which nobody sees.
Kept pictures may take twice as much room as before (`MOST_SHRUNK`). Tests: two in `engine/paint/canvas_tests.blood`.

**Pointers.** Windows has no pointer for `zoom-in` and `zoom-out`, and showed a cross. `user32/pointers.blood` draws a magnifying glass. A page names a pointer and never sends one.

**The address menu.** The mark in the address stays visible while its menu is open, and the list of suggestions no longer stays over a page after *Back* or *Close*.

**The drop for updates** is 16 pixels high.

## Hemoglobin 0.6.8 (taken over in v0.1.9)

All of it is in, but for these, where our way stays:
- Updates are signed and start only when a person says so.
- WebGL goes to the card through our Bloodpainter. Their way to let other programs run beside WebGL counts for pages that the processor draws.
- Page processes may not make code. Only on ARM, where Windows translates the program, that lock can't be used, as in theirs.
- WebAssembly has numbers of globals in a row of their own, for the machine code.

Their interpreter does several WebAssembly instructions in one go. `alone` in `engine/wasm/machine.blood` has to know the first of each, or machine code would miss a jump among them. The merge alone
would have been wrong there. Tests: "machine code knows the first of all that are done in one go", and the made-up programs in `forge`, which now write such instructions, too.

One of theirs replaces a whole function: the product of two numbers of 128 bits (`WideMul`). The Bloodsmith makes machine code for it, too (`wide_product`). Before that it was left to the interpreter,
whose single step didn't know it and did nothing, so programs went on with wrong numbers. Such a step now stops the program. Test: "the product of two numbers of 128 bits is the same by machine code".

## Apps of the BloodBank (v0.1.9, a first version without a shop)

**What it is.** An app is one file, a vial (`bank/vial.blood`): a label, the files, and two signatures. Its maker signs it, and the BloodBank does once
somebody looked at it. The user picks the file in the settings, sees who made it, whether the BloodBank checked it, what it wants and which servers
it talks to, and says yes or not (`apps.blood`). There is no shop on the internet yet, and nothing comes in or changes by itself.
`hemo vial FOLDER KEY FILE` makes one (`make_app.blood`).

**Where it runs.** The app `snake` is the website `https://snake.invalid/`. No server can have such a name, so its storage, its process and what it was
allowed are apart from all websites and other apps, by the same rules that keep websites apart. No new kind of page, and no new right.

**What holds it to its label** (`net/vials.blood`, in the browser's process, so a page that broke out of its own checks still has to pass it):

- It reaches its own files and the servers in its label, over https at the usual port. Everything else is turned down before a name is looked up.
- Scripts only come out of its own file, never from a server, not even one it named. So what the BloodBank looked at is what runs.
- It leads nowhere: no other page, no window of one, because an address can carry away what an app knows. For now links to websites don't work either.
- What it makes itself, such as an empty window, a text in a frame, a frame in a sandbox or a Worker, counts as the app (`Document.app`).
- No website can open it, frame it or ask for its files. An address with words of somebody else in it would be the first thing it reads.
- No service worker, which would go on after an update or after the app is switched off. No calls to other browsers (WebRTC), which go to anybody.
- It can ask for the camera, the microphone, the place, notifications and the clipboard only if its label says so, and then the user is still asked.
- The network at home and this computer stay out of reach, also when the name of a server it named leads there.

**Updates.** Only the same key, only a higher version, and not from checked to unchecked. If the new one wants more, the old answers are forgotten.

**Switching off.** The BloodBank signs a list with a number that only goes up. What is in it doesn't open any more, and closes if it is open.
Nobody fetches this list yet: `Browser.switch_off` takes it, and a shop will have to bring it.

**What is not there yet.** Nobody asks for the list by itself. A maker who loses their key can't make updates. The secret key of the BloodBank is a file
on one computer and needs a better place before anybody else uses this.

**Test.** `bank/vial_tests.blood` (each byte of an app changed once, each length cut), `net/vials_tests.blood`, `apps_tests.blood`.

## WebAssembly as machine code (v0.1.9)

**Why.** `engine/wasm` interprets, which is 10 to 40 times slower than machine code in our benchmarks. Games made with Unity or Godot need more.

**What is different.** `engine/wasm/machine.blood`, `machine_steps.blood` and `x64.blood` turn the words that the interpreter has prepared from a
checked module into code for x86-64. It keeps its state in the same places as the interpreter, so either can go on where the other stopped.
What has no code (garbage collected objects, exceptions, atomics, bulk memory, growing a memory, calls to the page, any memory but the first, tables
after the fourth, and a few vector instructions) is done by the interpreter, one
instruction at a time. The interpreter stays for everything else: other systems than Windows, other processors, short calls, calls inside of a builtin, and whenever anything below is
missing or refused. `Options.forges` in `browser.blood` switches the code off for pages, in one line. Globals now lie in one list, `Store.values`, two numbers each.

**Who may do what.** The engine has no rights, so it can't run code: it only answers bytes, and a table that whoever has the rights fills in. A page
process may not make code either (bit 36 of `POLICIES`, "Arbitrary Code Guard"), and that stays so. So there are three (`smith.blood`):
- The page asks for a Bloodsmith when one of its calls takes long (`Out.WantsSmith`), and says it the bytes of the module, in a pipe that only these two have.
- The Bloodsmith is a process of its own, `hemo --forge`, locked in like a page: AppContainer, restricted token, all of `POLICIES`, a job. It checks and compiles the bytes by
  itself, and never runs what it makes. It may take 4 GB and 2 minutes of the processor, and a module may have 128 MB. It ends when the page has no more
  for it, with the page, or at these limits. A page process gets 200 of them at the most.
- The browser copies the code from the Bloodsmith into a section, closes its own view and shows it to the page, to read and run only. It looks at nothing but how long the
  code is. A page process may have 1 GB of code, which the browser counts in that process and not from what anybody says.
What the page has to know besides (where functions begin) comes from the Bloodsmith directly, and the page checks that every place is inside the code. No process ever has
memory that it can write and run. When no module has some code any more, the page takes its view of it away.

**What that costs in safety.** A page that is taken over can choose where in the code it goes, but not what the code is, beyond what a module can ask for. Whoever takes over the
smith as well, with a module that our compiler gets wrong, can have any code run in that page. That page is locked in as before, and the Bloodsmith can do no more than it.
The browser holds a handle to the page that may map memory there, as long as the Bloodsmith is at work.

**How a page runs it.** The script stands still, as it does at the end of its turn, and the loop around the page (`anvil.run` in `child.blood`) runs the code. So the engine needs
no rights, but each call from the module to the page goes through that loop. To have less of that, the first 40 jumps of a call are interpreted, unless the last call was
a long one. In a page with 3000 calls
to a function of the page, and 1000 rounds of a small loop before each, this takes 13 to 18 ms instead of 61, and 1000 calls with 100 rounds take 5 ms either way. Handing the engine
a function that runs the code would be quicker, but `blood` refuses that, rightly: it would have the rights then. The package `anvil` has the few lines that call an address. Until code is there, and for good if there is none, the module is interpreted, so nothing waits for a Bloodsmith.

**In the code.**
- Every address is compared with the size of the memory right before it is used, as 64 bits. No memory is reserved around it, so nothing depends on that.
- Indirect calls look at the size of the table, the signature, and whose function it is. Return addresses lie on the stack of the thread, where no
  instruction of a module can write.
- Too many calls are a trap: at most 50,000, which take 400 KB of that stack.
- Each jump back and each call takes fuel, as in the interpreter, so a page can always be stopped.
- A number of more than 16 bits that the module chose isn't in the code, but is loaded from the prepared words. So nobody can put instructions of their own
  into numbers, 16 bits at a time aside. This is instead of blinding constants.
- The code has no addresses in it, and the system chooses where it lies.
- Not done: masks against guesses of the processor (Spectre), because the memories of a page's own process are all that it could read; and entries for
  Control Flow Guard and shadow stacks, which this program isn't built with. If it ever is, the way out of deep calls, which sets the stack back,
  has to change.

**Known limits.** Only Windows on x86-64. The check of a module in the page itself stands still for that long, as before (about 0.6 s for 20 MB). A Bloodsmith
took 1.7 s for these, while the page went on. The clock of a page stands still during one long step of ours, so it can't measure such pauses. Each time a page
has a new module after its Bloodsmith has ended another one starts, about 30 ms of the processor.

**One difference is allowed.** Of two NaNs that meet in a relaxed `madd` or `nmadd`, the interpreter keeps whichever its own compiler put first,
which changes with its optimization: in an optimized `forge` those four instructions differ, in the tests they do not. The standard allows both.

**Test.** `blood test forge`: every number, float and vector instruction with special and random values, made-up programs (also `forge random FROM TO`) with
loops, tables, memory, exceptions, two modules, and calls that pause, and the modules of `wasm_tests.blood`, always by both machines, with the same results, traps, memory and
globals. Packed code that doesn't fit its module is refused. `on Windows a smith makes code that a page can run and nobody can write` has two
locked processes and a browser do all of the above, and tries to change the code. The messages are in `whatever a page sends, the browser stays`.

## Security fixes of Hemoglobin 0.7.0 and 0.7.1 (taken over in v0.1.11)

BloodReaper is built on Hemoglobin 0.6.8, and had these holes up to 0.1.10. No case is known where anybody used them.

- **A website could get to a local file after one click** (GHSA-2pm8-9pfv-hrmc, found by @leriel). What a website names goes by the rules for websites now,
  also where a service worker or the menu of a link opens it, and a refused address gets no place in the tab, from where a reload would count as typed.
- **A website could read some of what another one had in a tab** (GHSA-x4f6-6r7f-4cgr): its `history.state`, or a document that a script had made for it.
  A frame that is loaded again before its document came keeps only its own, and only a page of the same origin may have another one loaded again with
  what it had.
- An address with a blank or a line break before it is checked for misleading letters like every other.
- A BigInt of more than 2^29 bits gets a RangeError and no longer ends the page.
- A server that asks for a name and a password again and again is answered twice. **Ours is different here:** each time the user types one it counts anew, so
  somebody who mistypes a password can go on.

Not taken over: the stricter rules for memory of the helpers (87421104f), which are for Linux only.

**Test.** `whatever a website does with its frames and tabs, nothing of another one gets to it`, `a website leads to no file, …`, `notifications of a service
worker outlast its pages, …` all fail with the code of 0.1.10 and pass now. Also `a server that keeps asking with Digest is answered a few times, not for ever`.

## Calls that stay in machine code

Bloodscript could only copy a function into its caller. Any other call ended the machine code. Now it calls functions by itself: those that call themselves or each other, up to three at one
place, `f.call(x)`, and those that are too long to copy. A function without a loop can start in machine code, too, if it calls others.

**Why.** Pages made with React or Vue are many small functions that call each other. Each time the code ends and starts again costs 100 to 200 ns, more than such a function takes.

**How.** All functions that belong together are in one piece of code. The calls use the list of frames that WebAssembly calls already had. `docs/BLOODSCRIPT.md` has the details.

**What keeps it safe.**
- The code only jumps to functions inside of itself. No address comes from the page, and the smith still learns none.
- Before each call it asks: the same function object, room on the stack, room for one more call. Nothing of the caller changes before that.
- Each call uses fuel. So no script holds the browser up, and the collector gets its turn. Nothing is made or collected while machine code runs, as before.
- If the code ends inside of calls, the interpreter gets all of them as if it had made them. Errors show the same call stack.
- What the smith sends back is checked as before (`script_pack.blood`), and so are the calls that it is asked for: `Script.read`.

**Also new.** `a === b` with objects, `null`, true and false. The loops of React compare those all the time.

**A mistake of ours, there since 0.1.12.** In a function that was copied into its caller, `x == null` asked the wrong register, one of the caller's. So a page could take the wrong branch. It could not get at anything
that isn't its own: both are registers of the same script. `Word.further` in `engine/js/hot.blood` didn't know the two instructions `JumpEqNull` and `JumpNotEqNull`. The made-up programs with calls found it.

**What we measured** with `forge` (milliseconds, the interpreter against machine code, once it is made):

| | Interpreter | Machine code |
| --- | --- | --- |
| `fib(27)` | 22 | 4 |
| Counting the nodes of a tree, 150,000 calls | 17 | 5 |
| A walk like React's, one of three functions by its tag | 20 | 4.5 |
| `f.call(o, k)`, 100,000 times | 8.5 | 1.7 |

These are small programs made for this. Real pages gain less.

**What is left out.** Functions made anew each time (another object with the same code), functions that catch errors, `async`, generators, classes, `apply`, and builtins that call back such as `map`.

Tests: `forge/call_tests.blood`, `forge/random_calls.blood`, `engine/wasm/script_tests.blood`, `engine/js/hot_tests.blood`.

## JavaScript as machine code: Bloodscript (v0.1.12)

Loops and functions of a page that run often become machine code. How it works and what keeps it safe is in `docs/BLOODSCRIPT.md`. What is different from Hemoglobin:

- The page sends instructions of its scripts and the types it saw to the Bloodsmith, which made machine code from WebAssembly only. The locks of both processes, and the way that code takes into the page, are the same as before.
- New risk: a mistake in these questions about types could let a page read or write where it shouldn't, inside its own locked process. Against it: bounds are always asked for, no number that a page chose is put into the code beyond 16 bits,
  nothing is made or collected while the code runs, and code is closed before anything runs if a shape it asks for is gone. Tests: `forge/script_tests.blood`, and `forge scripts FROM TO` for made-up programs, a third of them with the collector at work all the time.
- Everything that a call gives is kept until the call is made, also what the function that was copied in there has no use for. In 0.1.12 a function that took its place later could get
  what was left in a register instead of its argument. Test: `forge/script_tests.blood`, "a function that machine code took in is a call like any other when something goes wrong".
- Methods of classes, and all else that is found in a prototype, are read and called in machine code as well. In 0.1.12 the first one in a loop ended the code. New risk: the wrong method, if what is known
  of a prototype were out of date. So it is looked up at each start of the code, and only what the interpreter would use itself counts. Tests: `forge/script_tests.blood`, "a method of a class is the one that
  the interpreter would call", `forge/attack_tests.blood`, and `forge scripts`, whose programs have classes now that change while they run.
- Conditions can ask about any value in machine code: `if (x)` with an object, a text or nothing in `x`, and `x == null`. In 0.1.12 that ended the code unless `x` was a number, `true` or `false`, so loops
  such as `while (node)` got nothing from it. New risk: `document.all` is an object and counts as false. So the code knows which object that is (`Hot.hidden`) and compares with it, since many
  pages have one: core-js asks for it when it starts. Tests: `forge/script_tests.blood`, `forge/attack_tests.blood`,
  "whatever a condition asks about counts as true or not, as for the interpreter", and `forge scripts`, whose conditions ask about texts, objects and lists now.
- `x[name]` with a text is looked up in machine code, if the object has a property of its own by that name. In 0.1.12 that ended the code, so loops over dictionaries got nothing from it. New risk: the cell
  of a getter, or a property that an object answers for in another way, would get to a script. So the code leaves getters and all such objects to the interpreter. Tests: `forge/script_tests.blood`,
  "x[y] with a name is what the interpreter finds, whoever has it", which fails without either question, and `forge scripts`, which look up names now.
- Machine code goes on when it meets another list than the one it started with, as in `rows[i][k]`: it asks whether that is an ordinary array and lends it to itself. In 0.1.12 that ended the code, so loops
  over lists of lists got next to nothing from it. New risk: something that is no ordinary array gets read or written like one. So the code asks the same as `js.Vm.list_room`, and `anvil` measures where a
  cell has the answers. Tests: `forge/script_tests.blood`, "any list may come in the place of the one before, but nothing that only looks like one", and `forge scripts`, which have lists of lists now. `forge` also has the
  collector say now when machine code changed an object without a word (`Kept.is_doubted`).
- A start of machine code only looks at the codes of the function at work, finds what they want once, and asks for the shapes again only if the collector went through them. In 0.1.12 it went through all codes of the
  page twice, so a short loop got slower the more code a page had: 5 rounds took 715 ns with 159 codes, and take 235 now. New risk: a code that is over still runs. So `Exec.sweeps` changes whenever shapes went, and each
  code is still asked for by its own use. Tests: `forge/script_tests.blood`, "machine code outlives the collector", and `forge scripts`.
- Short texts have a number for their name in their cell (`StrCell.hash`), and the interpreter notes the types it sees while a function is watched.
- Only on Windows with x86-64. Settings has a switch that turns it off, under "Speed" (file `scripts` of the profile). A page process is told when it begins, so open pages change once they load again.
- Only functions with a loop are watched, since a loop is the only way into machine code. In 0.1.12 the others were watched and sent to the Bloodsmith up to six times each, for nothing. That made the first
  runs of large libraries slower than without machine code. Test: `engine/js/hot_tests.blood`, "a function without a loop is never watched".

### Fixed in v0.1.13: scripts that run in a frame

Version 0.1.12 had four mistakes with pages that have frames, all of them ours and none of Hemoglobin's. Whoever takes Bloodscript over needs these fixes, too.

- **A page hung.** A script that one page begins can go on in the page of a frame. When it stood still there for its machine code, nobody saw that it was this script, so it neither got the code nor went on without: for ever. Google's page for choosing an account did that.
  Now that case is known, and whoever is refused goes on with the interpreter, whatever the reason.
- **A page crashed** (0xc0000005). Each page of a process had its own list of the machine code that is there. When one of them let go of what it didn't know, it let go of the code of the others as well, and they still went into it. This is also a matter of security, since it runs
  memory that was given back, inside the locked process of the page. Now there is one list for all pages of a process (`page.turn_to`).
- **The same script twice.** If two pages of a process load the same script, the second one gets a copy of its instructions. Where the first one had a way into machine code already, the copy had the sign for that and not the instruction, and
  took its second word for one more. So it did anything at all: hung, or gave wrong results. Two frames with the same address were enough. Now the copy has the instructions as they were (`Vm.copy_script`).
- **Global variables of the wrong page.** Found while reading, not seen anywhere: right after such a script stops, the page that began it is at work again for a moment. Machine code doesn't start then any more.

Tests: `forge/frame_tests.blood`. In the real browser: three frames that make new functions all the time.

## Painting and the mouse (v0.1.12)

- Something blurred is painted in the pieces that change, not all of it at once, also with a wide blur. Its larger pixels start on a grid that stays where it is, so a piece looks as it does in the whole. Test: `engine/paint/canvas_tests.blood`.
- What moves near something blurred no longer has all of the blur painted again. That happens only for changes inside it. Test: `engine/page/lab_tests.blood`, "what moves at the edge of a large glow".
- Noise that a page lays over everything (`feTurbulence`) is made once and kept, also when it comes in tiles or the canvas gets another size. Tests: `engine/paint/effects_tests.blood`, `engine/page/lab_tests.blood`.
- The mouse finds boxes that are clipped with corners larger than themselves, such as the volume of videos on X. Test: `engine/web/svg_tests.blood`.
- A light that follows the mouse has been painted only where it was and where it is since 27 December. A box with such a light that an animation moves was taken for one, too, as its style keeps its number: then only its old place was painted, and the new one not before the next picture. It also had no plate, as the page didn't hear which box that was. It counts as a box that moves now (v0.1.14). Tests: "a light that an animation moves is a box that only moves, and not one whose light is elsewhere" in `engine/layout/keep_tests.blood`, and "a light that an animation moves shows where it is now, and nothing of it stays where it was" in `engine/page/stills_tests.blood`.

## Mute and Settings (v0.1.12)

- A tab that is muted goes on playing without a sound. Before, its sounds were dropped, so after unmuting it took a second or two until one heard it and the sign came back. Test: `sound/speaker_tests.blood`.
- The Settings button closes the tab with the settings if that is the one that shows. They are saved with each change, so nothing is lost.

## Hemoglobin 0.7.3 (taken over in v0.1.14)

All of 0.6.9 to 0.7.3 is in, with its files in their new folders, and it is built with Blood 0.0.26. Where both had changed the same thing:

- **Workers that share memory are threads of the page process now, and machine code runs in the first thread only.** Hemoglobin has no machine code, so nothing there says who may run some. Here it is a right of its own, the service `Machinery`:
  the first thread gets `Machinery.Forged`, all others `Machinery.Without`, which does nothing.
- **Memory that several threads have is never touched by machine code.** Its bytes lie in `js.Commons` and aren't in one row, and another thread may change them at any time. A module that shares its memory isn't sent to the Bloodsmith
  (`Store.may_forge`), and one that has gone to other threads goes on without its machine code (`Store.runs_natively`). In scripts the buffer of such a memory has no bytes of its own, so each check of a bound leads back to the interpreter.
  Programs with threads are therefore spread over the cores, but each of them runs in the interpreter.
- 3D: passes wait in a line for the processor, as there. Once the graphics card draws, none waits: all that came before is painted first.
- Pictures are kept up to date as there (`Tree.parts_seen`, and a belt for what scrolls in a box), together with our pieces of blurs and the noise that is kept.
- The program for Windows on ARM isn't offered, as our releases have none.
- Larger pixels of wide blurs begin on a grid that belongs to the page, whatever part of it is painted. Hemoglobin and we had both built that, theirs in `Canvas.open_layer` and rounded down, ours in `set_aside` and rounded to the nearest
  pixel. After the merge both ran, and pieces were a step of colour away from the whole. Only ours is left, since it gives the very same pixels, while their test lets two steps pass. Tests: "a piece of something blurred looks as it does in
  the whole, wherever it is cut", and theirs, "the shadow of a letter lies where the letter is, however wide it is and whatever part of the page is painted".
- **The Bloodsmith gave wrong numbers after the merge, until its own `Select` was changed, too.** This never was in a release.
  What broke: 0.7.3 changed how the instruction `Select` lies in memory. Before, it was one word, and the first value already lay where the result goes. Now it has a second word, which names the place of the other value.
  Hemoglobin's interpreter knows that. Our machine code is made from the same words, still read them the old way, and took what happened to lie in the place of the result: 9 where -1 was right.
  How it was fixed: `length` counts two words, `look` says that all three places are read and the result only written, `fourth` finds the place in the second word, and the step itself takes its values from there
  (`engine/wasm/machine.blood`, `engine/wasm/machine_steps.blood`).
  Tests that found it, all in `forge/forge_tests.blood`: "made-up programs do the same as machine code", "the first made-up programs" and "the modules of the other tests do the same as machine code".
  **Rule for whoever takes over a later Hemoglobin:** the words of an instruction are read in two places, by their interpreter (`engine/wasm/run.blood`) and by our machine code. Git shows no conflict if only the first one changes.
  So compare `engine/wasm/build.blood`, `ops.blood` and `run.blood` with the version before, adapt `alone`, `length`, `look` and the step in `machine.blood` and `machine_steps.blood`, and run the tests of `forge` before anything else.
- **What was around something in a scrolling box went on showing.** 0.7.3 lets boxes scroll by themselves (`engine/page/belt.blood`), and paints anew where something was before, from the
  list `Parts.areas`. Since v0.1.12 we keep the places of boxes in a list of their own, `Parts.past`, so that a small thing near a blur doesn't have all of the blur painted again. The new code
  didn't know that list, so a shadow that a script took away stayed. Now it reads both. Test: "what goes from around something in a box goes from the rows that are painted ahead, too", which is
  Hemoglobin's own. For the next one who takes over changes: whoever reads `parts.areas` has to read `parts.past`, too.
- **`Select` in WebAssembly is Hemoglobin's now, as it measured better.** Three runs of each, a program with 3,000,000 choices, interpreter: 763 ms with ours and 651 with theirs, 129 and 111, 61
  and 56. As machine code both take the same.

- **Little functions in their callers, and machine code all the same.** 0.7.3 puts the steps of little functions where they are called and notes each place as a `Handler`, for traces. Our machine code turned down every function with a handler, as it can't catch exceptions, so just the functions full of such calls stayed with the interpreter, and so did all that call them: the glass page (see "Cards with pictures") fell from 18 pictures a second to 8. No test saw it, since all results were right. Now only a handler that catches counts (`Exec.catches`), and a test wants machine code of such a function to have run.
- **All lines between the threads of a page are one thing (`Lines` in `processes/child.blood`).** The compiler (0.0.26) refuses a `fork` with "reading from an uninitialized or already-moved slot" once one function has handed about 63 things to threads, where each thread counts, too. Together with the threads that 0.7.3 added, `live` was at 70, so the merged browser did not build, though all tests of its parts passed. A struct counts as one however many lines it holds, even where a thread gets only some of them by name. Found with small programs of 2 to 40 threads.

## Pages in layers (v0.1.14)

While the same few things on a page move, everything else is painted once and kept: on sheets as large as the view, some below what moves and some above it. After that a picture only paints what moves, between those sheets.
Hemoglobin paints everything again that lies in the part of the view where something moved. Files: `engine/paint/sheet.blood` (the sheets), `engine/layout/layered.blood` (what belongs on which), `engine/page/stills.blood` (when).

- The rule for correctness: a page in layers looks as it does without them. Whatever isn't known to stay as it is ends the layers at once, and that picture is painted as ever: a selection, anything that looks different and isn't among what moves.
- **A layout doesn't end the layers by itself.** Many pages have an animation that needs one for every picture, such as a light that runs over a button by `left`. At first each of them threw the sheets away, and on the glass page not one
  picture was painted in layers. Now the layout says whose boxes changed (`Changes.who`). If all of those are among what moves, and everything else is still on the same sheet and in the same order (`Layers.print`), the sheets stay.
- **What happens far from the view doesn't end them either** (`Page.is_far`, 96 pixels and more away). On that page a word 2,900 pixels below the view gets other letters every two seconds.
- **A box that has something to scroll, or no longer, doesn't have all of the page painted.** `Tree.mend` lays out one changed box after the other and compares each with where it was in the last picture (`Tree.stage`). As soon as
  something in a box reached over its edge, as a light that runs over a button does, it let go of those places, and the next box had nothing to be compared with: all of the page counted as new. Now they are found again in between.
  Hemoglobin has the same mistake. It never showed anything wrong, but painted far too much.
- A canvas for a part of the page that is painted aside is used again instead of asking Windows for a new one each time (`Canvas.tile`, `spare_tile`), and noise made by a filter is kept in its final colours.
- After sheets that were no good the page waits for at most 16 pictures and no longer 240, and three pictures are enough for them to have been worth it.
- A page without a ground colour of its own on which something mixes with what is below it is one group for that. It gets no layers.
- The length of a scrollbar depends on what is in the box. So the bars of a box that something moves in are painted each time.
- What moves has some room around it. If it goes farther, that picture is painted as ever as well, and the next sheets give it more.
- Glass (`backdrop-filter`) is on a sheet only if all that it shows is on the same one: see "Cards with pictures, and a film over all of it". What mixes with the colours below it (`mix-blend-mode`) never is. If something of that kind is in the view there are no layers. Farther away it does no harm.
- There are at most four sheets, each with 4 bytes for a pixel of the view, and they go once nothing moves. With a graphics card that lays them down there may be up to eight (`Page.most_sheets`). If they were of no use, the page waits longer before it makes others.
- No new risk for security: all of it happens inside the locked process of the page, with its own pixels, and nothing new goes to another process.
- Tests: `engine/layout/keep_tests.blood` and `engine/page/stills_tests.blood`, which paint random pages both ways and compare every pixel, also with a layout for each picture and with changes far from the view. Letters on a sheet have no coloured edges, so there a pixel may also be what it is in a page with grey letters. Nothing on those pages may move by itself, or the two pictures are of different moments.

## Layers that the graphics card puts together (v0.1.14, Windows only)

Hemoglobin has nothing like it. While boxes only move, turn or fade, the page paints nothing: each such box is a picture of its own, a plate, and for each picture of the window the page only says where they
lie. Files: `engine/layout/plates.blood` (what can be on one), `engine/page/plates.blood` (the page's side), `processes/plates.blood` (the browser's), `window/plates.blood`, `user32/board.blood` and
`user32/table.blood` (the card).

- The rule stays: it looks as it does without them. Whatever else is new in a picture ends the plates at once, and that picture is painted as ever. So does a card that fails.
- **Glass** over something that moves is painted by the page each time, but only the glass, with what lies below it. If glass takes more than half of the view there are no plates.
- What is blurred far is on a small plate, which the card makes larger.
- Tab previews put the plates in: `Browser.whole_picture`.
- A box that grows, or that jumps out of its room, keeps its sheets: they are made with larger rooms (`Tree.fits_layers`).
- A plate whose box looks different is painted anew, and the others stay (`renew_plates`). If that is more than a third of the view, the page paints as ever.
- What only changes its colours, such as a word, gets the next small box around it on a plate (`Tree.plate_roots`). It is never a part of a line by itself.
- Text that lies on glass is no glass: only the frame of a box with `backdrop-filter` is painted each time (`Stack.paints_glass`).

**What a page could try.** It has no card and never gets one here: it sends pixels and numbers, and the browser and the process of the windows check both.

- At most 256 plates with 33 million pixels together. More is a broken message, and ends the page's process. If fewer bytes come than announced, the browser waits for the rest and shows nothing of it.
- Pixels go into memory that the page can't reach. Later pixels go to a second place, and show together with their new places, not before.
- Places have to be finite numbers. Plates are cut off at the page's edge, so none can lie over the address bar.
- They only show in the tab in front. What the browser itself has over the page lies above all of them: see "What the browser has over a page".

**Tests:** "a page whose boxes only glide paints nothing …", "nothing jumps when a page goes onto plates …", "through glass one sees what moves below it …", "the browser keeps the plates of a page where the page
can't get at them …", "other pixels of a plate show with the next picture …", "a small picture of a page has what lies above its picture as well".

**Not done:** animated `filter`, masks and `mix-blend-mode` on plates, and Linux and macOS. Scrolling with them came later: "Layers that go along when the page scrolls".

## The way of a picture behind the page (v0.1.14, Windows only)

`hemo profile` said where the time of a page goes, and ended where the page hands over its picture. On a page that moves all the time the page made 60 pictures a second, and only 48 to 54 of them changed anything on the screen. The rest got lost behind it, where nothing was measured. So the answer now has a second part, from the browser and the process of the window (`browser/stopwatch.blood`, `user32/stopwatch.blood`):

- For each picture, in milliseconds after the last beat of the screen before the browser heard of it: when the browser heard of it and began to draw, when the window's process began, when the plates were on the card, when all rows had moved or come, when those were on the card, when the plates lay above them, and when the compositor had it. And how long that was before the next beat.
- How many beats had none, one, two or more new pictures of the page. Of two before the same beat nobody sees the first.
- Those that the compositor had too late for the next beat, one by one (the first 12).

**All of it is by one clock.** The beats of the compositor, `now()` of the window's process and `std.sys.Clock.now` of the browser are all the performance counter of Windows, which is the same in every process. So nothing has to be converted.

**No page can read it or start it.** Times that exact would tell a page what else the computer does.
- The numbers stay in the browser and the window's process. Neither sends any of them to a page: the browser writes them behind the page's own words, in the answer to whoever asked.
- Only a `profile` command from outside starts it. The browser's own interface and plugins are pages, and if one of those asks, it gets what the page says of itself, as before.
- It ends after a minute, whoever asked, and everything noted is dropped then. Until then at most 10,000 pictures are kept, about 1 MB.

**While nobody asks it costs next to nothing:** one look at a number for each order that makes a picture, and five for each picture. While somebody asks, the process of the window needs 0.03 ms more for each picture (30 and 31 microseconds in two runs of its test, and that includes the question to the compositor when its next beat is).

**What it doesn't see:** how long the card itself works on a picture after `Commit`. Stamps of Direct3D 11 have a clock of their own, and nothing says how that goes with the beats. If the counts of beats don't explain what gets lost, that is the next thing to measure.

Tests: `browser/stopwatch_tests.blood` (the numbers by hand, numbers that mean nothing, a page that tries to start it or to answer in its place, the end after a minute), `user32/stopwatch_tests.blood` (a window that nobody sees), and "a window is told once that somebody measures it" in `window/windows_tests.blood`.

## One Bloodsmith for as long as a page is at work (v0.1.14)

A page let go of its Bloodsmith as soon as that had nothing to do, and hired another for the next piece of code: a new process about every 50 ms on a busy page, up to the limit of 200, after which the page got none any more.
Now it stays until the page comes to rest (`Forge.let_go`, `processes/child.blood`).

- Security: nothing changes in what the process may do. It is as locked as before, belongs to one page only, and goes with it. It only lives longer.

## Letters on Windows 11 (v0.1.14)

Since 0.7.1 Hemoglobin wakes the part of Windows that puts windows together right after it drew. That helps on Windows 10 and costs a beat of the screen on Windows 11. Taken over from Hemoglobin 0.7.4 (`d7ee93d58`): only before build 22,000.

## Closing a tab goes back to where you were

Hemoglobin shows the neighbour of a tab that closes, which wakes a page nobody asked for. BloodReaper goes back to the tab you were at last. Tabs that you opened from one page still follow one another first. If you were at none of the others, it is the neighbour as before. Test: "one of many tabs that somebody only looks into and closes leads back to where they were last" in `browser/tabs_tests.blood`.

## Less memory per tab (after v0.1.14)

Twenty tabs had 2.4 GB of memory of their own. We looked where it goes, with twenty pages of Wikipedia. What changed:

**Fonts of the system are there once (Windows).** Each page had a copy of every font file it used, 19 to 25 MB, and the same bytes as the next page. The browser puts such a file into a section of memory once,
and pages get to see it (`processes/shelf.blood`).

- Only files that are installed on this computer, and that a page may have anyway. Fonts from websites, and all else that a page made, are never shared.
- The browser fills the section, takes its own view away, and gives the page a handle that can only read. The section has rules of its own: Windows keeps none for a section without a name, and
  then a page could turn its handle into one that writes.
- It is a copy in memory and not the file itself. The name of the file would show the user's name, and the file could change while a page reads it.
- Windows checks the size of the view. More than 256 MB in all are never shared. If anything fails the page gets a copy, as before.
- A page can't ask who else has a font. That one was read before could show in how long the first answer takes, as it could before from what Windows keeps of files.
- The list in the page has no memory of its own (`list_there`). The page first looks how lists lie in memory, and makes a copy if that isn't as expected.

**A smaller stack for scripts.** It had room for a million values, 9 MB, all of it touched when the page began. Now it is a quarter, 2 MB. Chrome has about 1 MB. A small function can still call itself more than 9000 times.

**Lists get their spare room taken away.** A list that grows gets twice the room. Once a page is at rest, large lists of objects, texts and nodes keep a sixteenth more than they need (`fit` in `engine/page/near.blood`).

**Threads for what is there.** A page began four threads to read a single picture or script. Now it begins one for each that waits, up to four (`more_hands`).

**Tests:** "on Windows a page sees the font that the browser has, and can neither write there nor get the right to", "a list that lies in memory of somebody else is read, copied and dropped like any other",
"as many threads begin as there are things to read, up to four", "a page at rest keeps no more room in its lists than they need, and goes on as before", "running away ends in a RangeError".

**Not done:**

- Fonts on Linux and macOS, where each page still has its own copy.
- Fewer threads for each page: the same number says how wide it paints.
- Memory inside the heap of scripts that is free, given back in pieces: that needs a handler for wrong accesses, which would hide mistakes.

## The red at the edges stays off pages

Our faint red corners (since v0.1.0) lay over the whole window, also over pages. Whatever of the interface lies over a page kept the graphics card from putting that page together (now only if it is large: see "What the browser has over a page"), and its rows are drawn anew with each step of scrolling. They are around the tabs and the bar now, and all around only on a new tab. Test: "the red at the edges of the window is never over a page …" in `ui/ui_tests.blood`. `profile` says how many pictures the card put together, and why it didn't others.

## Timers on Windows 11 come in time

A page asked Windows for a fine clock before each short wait and gave it back right after, from another thread. The wait had often begun by the slow clock then. Now that thread keeps the clock fine for a second after the last short wait (`keep_pace` in `processes/child.blood`). Hemoglobin 0.7.5 has a fix of its own for the same fault; this one is ours. Only the first timer after a rest can still be late.


## Layers that stay when something begins or stops moving

Until now one more thing that moved threw away all sheets and plates of a page. The next pictures were painted whole, and then everything was made and sent again. On a page such as the glass page, where something always comes in, that was most of the time.

- **Sheets go on** (`Page.change_stills` in `engine/page/stills.blood`). Each plan of the layers knows what is on each sheet, and where (`Layers.changes`). With another plan only the part of a sheet is painted anew where something came, went or lies elsewhere. The same goes for a layout that changes more than what moves, and for something that leaves the room it had.
- **What stops stays apart** for ten seconds (`RESTS_APART`), and goes back to a sheet only once the sheets change anyway. If it moves again before that, nothing is made anew.
- **Plates keep their numbers** (`arrange_plates` in `engine/page/plates.blood`). `Out.Plates` now says which plates are new and which are gone. The others are neither painted nor sent, and stay on the card. After a layout they are found again by their element.
- **What can have no plate** is painted by the page itself, as glass is: only the room that it moves in, with everything below it. That is so for glass inside something that moves, for a box that something else lies in the middle of, and for what lies above the last sheet. Before, one of these kept the whole page off the card ("their order can't be told").
- **A box is in one place of the order**, with all that is in it, where that is possible. Its parts could be on both sides of something else before.
- **What is in use stays.** Three seconds after the last painted picture a page gives back its canvas and its sheets (`Screen.put_away`). On plates nobody paints, so all of it went every three seconds while things moved, and was made and sent again. Now the time counts from when the sheets were of use last (`Screen.used`).
- **A room grows only when something leaves it** (`Stack.room_of`). It grew with each look at it before, reached other boxes for nothing and changed their order. It also belongs to all steps of a box now, as one more comes and goes when the box lies between two pixels.
- **A page that couldn't lie on plates tries again** after half a second, and later each time, up to eight seconds. Before it did so only once something else moved. The profile says why it failed: "it failed before: …".
- **A large box that came in and stands still** goes back to a sheet when something small in it goes on moving (`Page.shed_stills`). Its whole plate was to be painted for each step before, and so the page was painted as ever.
- **Two small changes are two parts.** `Layers.changes` gave one area around all that was new on a sheet, and all of the sheet if anything had another place in the order. With one change at the top left and one at the bottom right that was the whole view: the first click on a busy page painted 1,158,000 pixels for a box of 60,000. Now there are up to six parts, and of things that changed places in the order only where they lie over each other.
- **What only has other colours gets no room to move in** (`Stills.stay`), until it moves. A button that was clicked had 64 pixels around it, touched its neighbours for nothing and sent them to another sheet.
- **What nobody sees yet doesn't count.** A box less than 64 pixels outside of the view that wasn't there when the sheets were made kept the page off its plates for nearly a second ("their order can't be told").
- **Glass sees only what lies below it.** The standard has a blur look at a mirror at the edges of the box (`backdrop-filter`: `edgeMode="mirror"`), and `Canvas.filter_below` always did. What moves beside glass is nothing to it any more (`Stack.below_glass`). Before, all within three times the blur counted. One difference to the standard stays: ours mirrors at the rectangle around the box as far as the view goes, also where another box cuts the glass off.
- **Glass in a card** doesn't keep the card from a plate if the glass shows nothing but the card (`Stack.sees_only`): the painter sees the card as one group, as while it fades, or a solid ground in the card lies below all of the glass, with round corners taken into account.
- **What sticks out of a box with straight edges** can have a plate. All of it is on that, and the card cuts it off, at the same whole pixels as the painter (`Stack.cut_of`, `Lying.within`). It needs a transform of its own. With round corners it gets no plate, unless it is inside of them. Before, a box that lay over a round corner of the one around it had one, and showed there.
- **Plates are as fine as the window shows the page.** With Windows at 125 or 150 percent they were painted at 100 and made larger by the card, so words on them were blurred while they moved.
- **The profile names what has no plate**, by its first class and the rule: "without a plate 12 times: card: glass in it shows what is below it". At most 24 names, as they come from the page.
- **Tabs that nobody sees give the memory back.** The page drops its sheets and plates. After two seconds the browser puts the plates into the last picture of the tab and frees their memory (`Browser.flatten`). The window takes them off the card once another page shows.

If something large that can have no plate begins to move, the sheets go as before: little would stand still.

**Security.** The numbers of plates come from a page. The browser takes none above 255, none that another plate has, and none without all of its pixels. It chooses the places in its memory itself, never one that is in use or that the window may still read, and all of them together have a fixed room. If there is none left the page begins anew. One that is gone lies nowhere, whatever the page says.

**Tests:** in `engine/page/stills_tests.blood` from "what begins to move gets a plate of its own …" on, two of them with random pages; in `processes/plates.blood` "plates come and go one by one …" and "what goes and comes at random never lies on something else …".

Also "sheets and plates stay for as long as something moves on them, and go some time after that" and "a large box that came in and stands still …".

"The first click on a busy page paints no more …" has the shape of a page on which that took 100 to 180 ms. "A card with a label of glass …" and "what sticks out of a box with straight edges …" are the two shapes that kept the glass page off the card. "What moves right beside glass is nothing to it …" is for the mirror.

**An older test changed:** "a box that only moves, turns or fades is known as such …" in `engine/layout/keep_tests.blood` wanted a box to count as looking different in the picture in which it is first known to go on moving. Only `WILL_GLIDE` is new about it then, which says whether it goes to whole pixels, so its plate is still right. `only_glides` leaves that out since `29f54a55b`.

Also "what is cut off, mixed or masked by something else lies on no plate" in the same file: it wanted no plate for a moving box that a box with straight edges cuts off. It has one now, and the test looks at where the card cuts it. The same with round corners still has none.

**Not done:**

- What mixes with all below it (`mix-blend-mode`) still keeps the page in one piece while it is in view.
- If the last part of a pane of glass is out of the view, the page is painted as ever for a while ("glass has another place in the order now").
- A small box that moves in a large one that moves as well has the large plate painted each time, or the page.

**What each of these costs**, in "random pages look the same in the window …": 24 random pages with 48 pictures each, where two things at a time move, whatever they are. Real pages are calmer, so these numbers say which gaps there are, and not how often a page meets them.

| Pictures of 1,152 | Why | Could we close it? |
| --- | --- | --- |
| 104 | on plates | |
| 477 | little is new: such a small part is quicker to paint | on purpose |
| 143 | a box moves in a large one on the same plate | yes, with plates in plates |
| 97 | the page scrolls or has another size | the scrolling, by moving the sheets along |
| 94 | the first pictures, until it is known that things go on moving | on purpose |
| 90 | much of the view is glass, or boxes that can have no plate | in part |
| 88 | the scrollbars are elsewhere, as the page gets longer | yes, by painting only the bars |
| 25 | the last part of a pane of glass is out of the view | yes |
| 18 | the sheets are made | on purpose |
| 16 | a layout changed more than boxes, or the page can't be taken apart | in part |

**How right the picture is:** the tests compare what the window shows with the page painted anew, at each step. None of the pixels may be off by more than 40 of 255, and there are none, but for one case. Along the edge of a box that is turned the card mixes pixels in another way than the painter. On a view of 1280 by 800 with about 20 turned boxes that were 23 to 56 pixels, each less than 0.7 pixels from the edge of its box. The test looks at each of them, allows none elsewhere and 100 at most, and the same page without turns has none.

The largest case is a card of 200 by 240 pixels that is turned and has a dark ground below its bright picture. At its edge the painter lets a little of the dark ground through, and the card doesn't. In the worst picture that were 1,087 pixels, some off by about 90 of 255. All of them are a mix of the pixels beside them, or less than half a pixel from the edge of the turned card, and the test allows no others and 1,500 at most. The same card without a turn has none.

**Cards with pictures, and a film over all of it.** We call one of our test pages the glass page: a real website with a film of grain over the whole view, glows that drift all the time, five turned cards with pictures and labels of glass, a head of glass over all of the width, and scripts in every picture. After all of the above, the card still put none of its pictures together: 0 in four seconds. There were three reasons, and each hid the next one.

1. *Its cards didn't count as solid* (`Stack.has_plain_ground`). A box that the style says something rare about (`Extra.kept`) was taken for one that may leave its ground away, as an empty cell of a table does. On a page that says how its letters are drawn, with `text-rendering` or `font-smoothing`, all boxes have something there. So each label of glass seemed to show what is behind its card, and no card had a plate. Now only cells are asked that.
2. *Its cards have pictures.* A canvas notes each picture from a file that is drawn on it, so that its pixels stay. Whoever painted a plate, a pane of glass or a part of a sheet took that list for what is missing. So no box with a picture from a file ever had a plate, on any page, and the profile didn't say so. Now a picture counts as missing only if its pixels are (`Canvas.is_short`).
3. *A film of grain lies over all of the view.* It stands still, lets nearly everything through, and is no glass. But each card that stood still with a label of glass on it took a sheet of its own, and so did the card that overlaps it. The grain came to lie above the last of four sheets. What does is painted with each picture, as glass is, and here that was the whole view: too much glass.

What is different now:

- **Glass stays on the sheet of its card** if a box around it has a solid ground below all of it, and nothing that moves lies between (`Stack.solid_below`, `Stack.glass_over`). So cards that stand still are all on one sheet with their labels, and don't climb over each other. Glass that stands still also gets no room to move in any more. That made it lie above what was only near it.
- **A part of a sheet takes whole panes of glass** when it is painted anew (`with_all_glass`). Otherwise a pane would blur only what is in that part.
- **More sheets with a card:** as many as take two thirds of the room for plates, from four to eight. That is eight in a view of 1920 by 1080, six at 2560 by 1440 and four at 3840 by 2160. A page has only as many as it needs. One takes 8.3 MB on the card at 1920 by 1080, and as much in the page and in the browser. Without a card it stays at four, as the processor puts them together then.
- **A picture that is missing keeps a plate away only for now.** If its pixels were let go meanwhile (`Images.rest`) they are read again, and the plate is painted with this very picture (`Page.make_plate`, `Page.paint_area`). If another thread has to read it, the next picture after that tries again (`Page.try_plates_again`). If a script has to draw another one (`paint()` of a worklet) for a box that has a plate, the page is painted once, so that the script draws it, and half a second later the box is tried again. Before, such a box had no plate for as long as the sheets were there.
- **A box that moves by itself and has such a picture itself gets no plate.** A script draws one picture for one style and size, and where a box lies (`transform`) is a part of its style, so the picture for the next place is never there in time. It was like that before, too, only that nobody said why. Now the box goes the way of glass, the profile names the reason (`BY_SCRIPT`), and the page waits twice as long after each try, up to eight seconds. If the picture is on something *in* the box it has a plate.
- **The profile names these too:** "it lies above the last sheet", "it has two places in the order", "it is too large, or can't be painted by itself", "a script draws a picture on it, another one for each style and size", "the largest pane where there was too much glass". A box without a class goes by the name of its element, and one that no element has by the one around it.

**Colours.** What covers a pixel only in part, such as the edge of a round corner, is mixed on its sheet first, and then with what lies below the sheet. Each time the result is rounded to 8 bits, so it can differ from the page painted in one go. For the corner of a solid card with a picture that is one step of 255 at most, and nothing is off where the card is solid, also not below its labels of glass. Where several such edges lie over each other it can be three. That was so for everything on sheets before, and the test allows no more than that. Between one picture made of sheets and the next there is no difference.

**Security.** A page can't get more memory of the browser or of the card by this, only use more of its own. The room for plates is the same 33 million pixels (`PLATES_ROOM`), the browser counts them as before, and the number of sheets follows from that room.

**Tests:** in `engine/page/stills_tests.blood`:

- "cards with pictures and labels of glass are put together by the card, also below a film of grain over all of the view" has the shape of that page: five cards with pictures from a file, labels, names, a light that runs over them, and the grain. At least 430 of 480 pictures have to come from the card, with at most six sheets, and every twentieth is compared with the page painted anew.
- "a card with a picture from a file has a plate, also once nobody has its pixels any more", "a picture that comes late keeps a card off its plate only until it is there", "a card with a picture that a script draws has a plate again once that is drawn", "a card that moves and has a picture itself that a script draws goes the old way, and the profile says why", "glass above a card with a picture is painted from plates" and "a sheet with pictures on it is painted anew only where something left it, with all of the glass there".
- "what only lies above the last sheet says so, and so does the largest pane where there is too much glass".
- "a card with a label of glass has a plate if the label shows nothing but the card" and "cards that are seen in perspective but don't lean have plates …" say now how letters are drawn, as the real page does. That is the first reason.

And in `engine/layout/keep_tests.blood` "cards that stand still are on one sheet with their labels of glass, and glass that shows more isn't", also for a ground that lets something through, and for labels that reach out of the card or into its round corner. For the plain case it also looks where the colours differ: only in the round corners. "with more things over each other than there are sheets whoever asks may have more" is about their number.

These were red with only the first reason gone, except for three. The one about a card that has a script's picture itself came later, and the one about a script's picture in a card had that picture on the card itself then. And the one about the number can't be asked without `most`. That the two older ones fail without the first change was not tried; the real page showed it, where the profile blamed the glass until the two lines about letters were taken out.

**Not done:** there is no test for "it has two places in the order". We found no page that gets there. And a card that moves and has a picture itself that a script draws could have a plate if that picture belonged only to the properties that the script asks for (`inputProperties`), not to the whole style.

**What the browser has over a page.** The interface is a part of the window's own picture, and plates lie above that. So until now the page had to do without plates while anything of ours lay over it, and the address of a link at the lower left does that whenever the mouse is on a link. Measured with the glass page in a real window: with the mouse on a card none of its pictures came from the card, and 135 of 145 did with the mouse elsewhere.

Now that part of the interface goes to the card as well, as a plate of the window's own (`Shell.pixels_over`, `laid_out`, `Browser.lay_over`, `desk.OWN_PLATE`):

- **The page hears nothing of it.** It keeps its plates when a label comes, changes or goes, and sends none of them again. Only what is new of ours goes to the card, and nothing if only the page moves.
- **The plate has two halves.** One has the page's picture alone in those parts and lies below the plates of the page. The other has the interface and lies above all of them. Without the lower one a shadow would be there twice, as the window's picture has it too.
- **Up to 1,048,576 pixels** (`MOST_OVER`), and no more than 64 parts: a menu, the bar for finding, a label. With more than that the page paints as ever while it shows, as before. So it does while somebody drags something, with pages beside each other, and with a film below the window.
- It costs 8 bytes for each pixel, in the browser and on the card, and twice that as there are two such plates. For the address of a link that is about 150 KB, and 16 MB at the most.

**Security.** What belongs to the browser always lies above the page:

- The window's own picture still has all of the interface. If the card lacks our plate, for whatever reason, it lays down nothing of the page either (`lay_layers`). Then one sees the page without its plates for a moment, but never the page in the place of something of ours.
- Both come with the same picture of the window: the label in that, its plate, and the new order. There are two plates that take turns, so the one that shows stays whole while the next is made, even if Windows asks for the last picture in between.
- A page can't name our plates. Their numbers begin behind those that a page can have, and wherever a page says a number (`Out.Plates`, `Again`, `Lay`) one of ours is left out. Their pixels lie in memory that no page has, on places that no plate of a page gets.
- If the window's process can't get the memory of another page, the plates of the last one go at once. Until now they stayed until the next picture, above whatever the interface had there by then.

**Tests:** "the address of a link comes and goes above what the card puts together, and the page hears nothing of it" (`ui/ui_tests.blood`) goes all the way from the interface to the orders for the window's process, and compares what they make with what the browser would put together by itself, to one step of 255. "what the interface has over a page lies above all that the page can have there, whatever that says" and "a menu or the address of a link goes to the card …" (`ui/compose.blood`), "what the window has over a page lies in the same memory on places of its own …" (`processes/plates.blood`), "what the last page had on the card goes with the next picture …" (`window/windows_tests.blood`), and "what the window has over a page lies above its layers also with a new card, and without that nothing of the page is laid down" (`user32/board_tests.blood`).

**Not done:** a tall menu at one side and a label at the other count as one wide part where they share rows, so together they can be too large.

**A page that scrolls while it is on plates** could crash once a pane of glass had left the view: its area had sides without end, and to take one from the other overflowed. `Area.width` and `Area.height` count with 64 bits now, and glass that shows nowhere gets no plate. Test: "a page scrolls while it is on plates, also when glass goes out of the view with that".

**Boxes seen in `perspective`** have plates as long as nothing on their way to the view leans, there is no `preserve-3d` around or in them and they aren't in pieces. When only their transform changes nobody looks at all boxes again: `Stack.slide` works out where they are, how deep, and whether they show their back. Each reason why a box has no plate has words of its own now, and the profile shows them. Tests: "a box that is seen in perspective goes along with its animation, and nobody has to look at all boxes again", and more cases in "what is cut off, mixed or masked by something else lies on no plate".

**What no longer makes the page paint itself:**

- A box with `overflow: hidden` that gets more or less to scroll because something in it moves. It has no scrollbars, so it looks the same.
- What changes far from the view, also after a layout. Up to 256 boxes are looked up for that in one picture.
- Plates that look different, up to half of the view instead of a third. The page would paint the same boxes and what is below them.

**A layout while things move leaves the plates alone.** It names all boxes that look different, also those that an animation moves, and nobody knew any more that these only moved. So a page that said its frames per second in its title every two seconds, with 20 boxes moving in the view, was painted as ever each time ("too much on plates looks different", 47 ms). Now `layout.Changes.glided` says which of them only moved, turned or faded, unless the layout finds anything else about them. Glass keeps its plate if the same boxes go through it at the same place, and the bars of the page keep theirs. Test: "a new title, or whatever else has no box, leaves everything on its plate". It also has text that nobody sees, new elements in the head, and attributes that no rule asks for: nothing is painted, and no plate goes to the card again. New rules, and a class that a rule asks for, show at once. Each such change still needs a layout.

**A box that rests shows the page.** While a box moves, the card puts its plate between the pixels of the window. The page puts edges on whole pixels, and paints letters for just their place. So after 100 ms in the same place a box gets a second plate, painted for that place in the same way as the page paints it (`Page.fit_plates`, `Scene.plate_there`), one box with each picture. For each card that rests on the page of the test that is about 660 KB more at scale 1, and 1 MB at 1.25: 3.2 and 5 MB for all five. Its ordinary plate stays, so nothing has to be painted when the box moves again. The second one goes with the first picture in which the box is elsewhere or looks different. The card frees its memory then. In the memory that the browser shares with the window its place is free for the next plate, and all of that memory goes once the page has no plates.

A box that has a `filter` gets none, nor does one for which the page has no room left. Those rest as they moved, with edges that may be up to half a pixel off. On the cards of the test no pixel is off by more than 2 of 255 at rest, and in their shadows and at their edges none by more than 8, as the card mixes these with what is below them in another order than the painter.

**A box that a script slides** shows the page's own pixels, too. Three cases:

- *By at most three pixels at once.* The page lets it glide between pixels, as if an animation moved it, so its one plate is right. 150 ms after the last step the page puts it on whole pixels, and then its plate for that place is painted again. Without that it kept the place between pixels: 1,401 pixels off by more than 2 on a box of 200 x 150, for as long as it rested.
- *By more, to whole pixels of the window.* Its one plate is right.
- *By more, to a place between them*, as most steps are at 1.25. The page rounds each edge in the box by itself, so no plate that is only moved looks like that. Putting the plate on the nearest whole pixel left 594 pixels off by more than 40 in one picture. So the box is painted for that place in the same picture (`Page.slide_plates`, the same way as for a box that rests). The last three such plates are kept until the box rests, as they are right wherever it has the same part of a pixel: 40 steps of 5 pixels at 1.25 painted the box three times in all.

If such boxes together are larger than half of the view, the rest of them stay with the page until they rested for a second, and the profile says "a script puts it between pixels". Nobody makes a picture to end that: the next one that comes does. Below that limit the plate is less work, as the page has to paint all the room that the box may move in, with what is below. Above it the page paints all of the view, which is as good. It isn't right for all shapes: the limit counts the whole box, but the page paints only what shows of it, so for a strip 1,500 pixels wide in a frame of 300 the page would be less work than the plate. Pixels painted with each picture of 1000 x 600 at 1.25, by the test:

| Box | On a plate for its place | With the page |
| --- | --- | --- |
| 200 x 150 | 37,426 | 227,682 |
| 420 x 300 | 160,590 | its room is more than half of the view, so the page is painted as ever, and what else moves has no plate either |
| 640 x 560 | over the limit | the same |

Only pixels were measured, not the time: the engine has no clock, and a test run takes longer to start than these pictures take.

Letters go to quarters of a pixel. A step can put them just between two of these, and then they may be a quarter of a pixel elsewhere on the plate than on the page, for that picture: at most 53 pixels of a word with steps of 3.3 pixels.

Tests: "what a script slides by less than a pixel each time goes along with the page, and never back", "a box that a script slid shows where it stopped, right away and once it rests", "a large box that a script slides between pixels stays with the page, and nothing else does", "what sticks out of a box with straight edges has a plate, and the card cuts it off".

**What changes while nobody sees it, but lies on a plate.** A plate has all of its box, also what a frame cuts off and what is beyond the view. The page paints only what shows, so until now it forgot a change that showed nowhere, and the plate kept the old picture. A strip of ten items that slides through a frame showed item 7 in its old colour, or with its old words, once that came in: 960 to 8,300 pixels off.

Now such a change is noted with the name of its box (`Parts.unseen`), and the plate knows where on it that is (`OnPlate.hidden`). It is painted again when that place comes into the view, in the same picture (`Page.look_at_hidden`). That covers what an animation changes, new styles, and layouts. A layout said nothing of some changes as the area of them was empty: other words that take the same lines, a box with a colour that got higher, and the bars of a box that has more to scroll. It names those boxes now as well (`Changes.hidden`). Sheets don't need it, as they are compared with the page, and glass is painted only where it shows.

What that costs:

- The first time a box changes unseen, nobody knows where it was on the plate, so the plate is painted once. After that its place is known, and it may change with each picture for nothing more until it comes in.
- If a box comes or goes right in the box that has the plate, or 64 others changed already, all of the plate counts as changed. It is painted once if any of it shows.
- What changes unseen by something without a name marks every plate once.

Test: "what changed while something cut it off is right on its plate once it shows". A strip goes by an animation or by a script, in a frame, beyond the view, and below glass, at scale 1 and 1.25, with five kinds of change, and three more with the script at scale 1: other words of the same length, a second line, and bars. No pixel may be off by more than 40, and the plate may be painted at most once before the change shows.

**The last pictures, for whoever looks for a slow one.** One turn of the wheel took up to 179 ms on a busy page, and the sums in `profile` couldn't say why: they are of hundreds of pictures. So `profile` ends with a list of the last 60 now (`Profile.shots`). For each it has when it began and how long it took, where the page was scrolled to, whether the page painted it as ever, made its layers again, or only had the card put it together, and how many pixels the page, its sheets, its plates and its glass took. Then it says how long after the last turn of the wheel the first picture was there, and the last one that scrolled.

- Before the list it says for how many pictures of the screen the page had no frame since the last profile, and why (`Pace`, `Missed`). The frame before wasn't over by then, as it took longer than a picture of the screen or had begun late in one. Or it was over, and the page woke late, the screen took it late, the page was at work on something else, or nothing was new. Also what a frame takes, how much of that is before it paints, and how long after that the screen has taken it. And how long after the beginning of a picture of the screen its frames begin, and how long it takes until it hears that the screen has taken one. Each line of the list has that for its own frame.
- A page keeps this only once somebody asked it for a profile. Until then it costs a few questions for each picture, and one each time it goes to sleep or wakes.
- **Where the time of each picture went**, in milliseconds (`ShotPart`): what the page finds out first, sheets, plates, glass, a copy of the lowest sheet for the window, finding out what of that is new, telling the browser of plates, a picture painted as ever, the rest of its turn, several threads that paint, waiting for the shared picture, putting together what the browser gets, and writing that into the pipe, with its size. What is left went by until the next turn. The slowest five since the last profile come once more by themselves, as a list of 60 is over after a second. The work named for slow pictures and for others was nearly the same (72 of 720 took 18.5 ms instead of 10.1), so the time goes somewhere that had no name.
- **How the page's thread ran for each picture** (`Ran`): how long its turn took, the cycles of the thread in it, the page faults of the whole process, and how many microseconds a sum takes right after it that is the same every time. On the page with 600 boxes the same 140 thousand pixels of sheets take 2 ms or 6, so the question is whether the thread had the processor at all. Windows counts the cycles of a thread at one fixed rate while it has a processor: a loop measured 2.49 million in each millisecond here, and the same work took 2.20 million in 0.88 ms or 4.52 million in 1.81 ms. So few cycles mean that it didn't run, but many don't tell a slow processor from more work or slow memory. That is what the sum is for: it needs no memory, and takes longer only when the processor is slow or shared. All of it costs some 20 microseconds for each picture, and only while somebody measures the page.
- **The engine reads a clock for this, in one place.** It has no right to any, and the compiler refuses one there (`caps: []` in `engine/package.blood`). But `std.perf.now_ns`, which only tells how much time went by, needs no right, so the compiler lets it through. We didn't know that at first. So another thread wrote the time down for the page about once in a millisecond, and the parts within a turn were right to 1 or 2 ms, for one minute, and only on Windows. Now `Page.mark` reads the clock itself (`own_clock`), on every system, and that thread has nothing to do with it any more. It also had asked Windows for fine ticks as long as it measured, which a page that nobody measures doesn't always have.
- **Why this opens nothing for a page:** only `Page.mark` reads that clock, only after the browser asked for a profile, and what it reads goes into `Profile.shots` and nowhere else. No script can ask for a profile or see one, and `performance.now()`, timers and animations still get the time that the turn began with. "with a real clock the parts of a picture take as long as they do, and nothing else of the page hears of that" has both. In tests the page has the clock of the test and no other (`near.has_clock`), so their results don't depend on how fast the computer is. Our check before each commit refuses `std.perf.now_ns` anywhere else in the engine.
- Looking for memory that nobody needs counts by itself in the first line of a profile (`Part.Cleaning`). Before, some of it counted as rest.
- These are numbers and three fixed words. Nothing in them says what the page is about, and the browser takes nothing else from them: it is text in the answer that `profile` always had.
- A picture counts as over when the page's next turn begins. What the browser and the card take after that isn't in it.

Tests: "a profile lists the last pictures, with what each was made of, and how a turn of the wheel went", "a profile says what the time of each picture went into, and names the slowest five once more", "how the page's thread ran has the time in which it worked, and next to none in which it slept" and "a profile says why the screen had no new picture of a page", which makes each of the six reasons happen.

**The edge of a card that moves and isn't turned, but larger than its plate:** up to eleven pixels in a picture, at the lower edge of the middle card (scale 1.03), are others than on the page and no mix of those beside them, as the card right behind that edge shows through there. The test wants each of them to be within half a pixel of the card's own edge, and allows 14.

Test: "cards that are seen in perspective but don't lean have plates, below glass and between glows, and what is far below the view is nobody's matter". It has the shape of the first view of a real page, at scale 1 and 1.25, with 300 pictures each. More than 280 of them have to be on plates.

## Layers that go along when the page scrolls

Until now each step of scrolling threw all sheets and plates away. The page was painted whole, and some time after it came to rest all of them were made again. So a page on which things move was at its slowest exactly while somebody turned the wheel. Now the sheets go along, and only what came into the view is painted (`Page.change_stills` with `Rolled`, `engine/page/stills.blood`).

- **The sheets are moved by whole pixels.** Painted anew are the rows that came in, and the places of what stays with the view or sticks to it: `position: fixed`, `sticky` and the scrollbars, where they were and where they are now.
- **A plate is right at its new place** if its box only went along with the page (`Page.go_along`). Then nothing of it is painted or sent, only its place. A box with something in it that stays with the view or sticks to it is painted anew (`Page.note_stuck`).
- **The order of the layers is worked out in squares that go along with the page** (`Stack.layers`). They were counted from the edge of the view, so two things shared a square or not by how far the page was scrolled, and went to another sheet for nothing. The rooms of what moves go along as well (`Layers.rooms_only`).
- **Glass on a sheet is painted anew only whole** (`Layers.with_glass`): a part of a pane that reads only a part of what is below it blurs another picture. So rows that come in take along every pane that they cut, and a pane that the edge of the view cuts off is painted with every step, as it mirrors what shows of it.
- **Places are compared to 1/16 of a pixel while the page scrolls** (`Layers.went`), and a sum within 1/256 of a whole pixel of the screen counts as whole (`settled`). What the page is scrolled by is a large number, and sums with it are a little off. Otherwise everything would count as moved with each step.
- **An upper sheet is a plate no larger than what is on it**, and so are scrollbars (`Sheet.bounds`). Each was as large as the view, and was sent whole.
- **No rows are painted ahead while plates show** (`engine/page/beyond.blood`). They would show what moves as well. So the browser can't scroll by itself then, and **a script that is busy holds up the wheel**: see the limits below.

**Limits, and what was measured**, in "a page on plates scrolls with its sheets …" on a view of 1280 by 800, for each step of scrolling:

| Page | Steps with their sheets | Pixels painted on sheets | on plates | for glass | Share of the view | Only copied to the card |
| --- | --- | --- | --- | --- | --- | --- |
| at 100 percent | 52 of 52 | 259,386 | 20,164 | 173,862 | 44 percent | 720,777 |
| with sticky glass | 52 of 52 | 248,371 | 20,165 | 185,667 | 44 percent | 585,412 |
| at 125 percent | 52 of 52 | 394,696 | 31,497 | 273,572 | 43 percent | 1,073,959 |

The whole view has 1,024,000 pixels, and 1,600,000 at 125 percent. What is painted, and why: on the sheets the rows that came in, the old and the new place of the box that stays with the view, and every pane of glass that one of these cuts. On plates the scrollbar with each step, and boxes that come into the view. Glass on plates with each step, as the sheet below it went on. An upper sheet is another picture with each step as well, as the rows that came in are on it, too. Nobody paints it for that, it is only copied.

The test wants nine of ten steps with their sheets, less than half of the view painted, and no more than all of the view copied.

These numbers are from before "A step of scrolling pays only for what is new" below. With that, on 2 January 2027, the same three pages had 126,564, 126,564 and 193,420 pixels painted on sheets for each step, and 48,002, 30,654 and 70,488 of plates, of which 27,838, 10,489 and 38,991 were only copied. Glass and the steps with their sheets were the same.

**How right the picture is:** the window is compared with the page painted anew after every step. At 100 percent no pixel is off by more than 40 of 255, and at 125 percent none is either. The test allows 400 at 125 percent, as a box that moves by itself lies between two pixels there and the card mixes its edge.

The same holds for a page with 18 pictures from files, each with a label of glass: its test was green on 1 January 2027, and again with all tests on 2 January, after the next three sections were written.

**Not done:**

- Glass on a plate is painted anew with every step, also where nothing below it is another.
- A picture that another thread still reads, in the rows that come in, makes all sheets go for that moment.
- It is for scrolling up and down only. To the side, over a fixed ground of the page or over a film the page is painted as before.
- While a script takes 30 ms or more in each picture, a turn of the wheel shows later than in 0.1.13, where the browser scrolled by itself. Worked out from the code: up to twice the time of script and painting. How long it is in a window is not measured yet.

**Tests:** in `engine/page/stills_tests.blood` "a page on plates scrolls with its sheets, and the window shows it as it is" and "random pages look the same in the window while they scroll and things move on them" (24 pages, on 2 January 2027 with 528 of 582 pictures on plates, 264 of those scrolled), "a page with pictures from files scrolls with its sheets, and so does glass on them that the edge of the view cuts off", "a picture that begins with its sheets going along and ends otherwise is right, and so are the next ones" (each of the four ways out, before the first step of a turn of the wheel and after some), and "a picture from a file in the rows that come in shows where it belongs, however long after that another thread has read it". They compare once the picture for where the page is has come, and fail if that takes longer than one more frame (`Lab.run_to_picture`).

**What has run:** "a page on plates scrolls …" and "random pages …" were green on 2 January 2027 with everything that is in the next sections. "A count comes first …", "a page with pictures from files …", "a picture that begins with its sheets …" and "a picture from a file in the rows …" were green on 1 January, before glass was put together from the plates and sheets came in pieces. They run again with all tests before the release.

A page takes sheets only after four pictures in a row that don't scroll and have at least 50,000 new pixels each. So something that large moves on the pages of these tests, and already before they scroll. "a count comes first of what the tests of pages that scroll on plates are about …" goes through the same pages in a short time without comparing a pixel. It fails if the sheets didn't go along, no glass was cut off, no picture came late, or none ended otherwise. Then the longer tests would say nothing.

## What shows through glass comes from the plates

**What changed:** for each pane of glass on a plate the page painted all that lies below it: the sheets were laid down, but every box that moves was painted anew from its styles, with its shadow, its colours and at its angle, for each pane again. Now the page puts that together as the card does, from the plates it painted before (`Page.lay_under_glass`), and paints only the pane itself above that (`PaintState.since`).

**Why:** on a page with 60 turned cards below panes of glass (`lag.html#busy`) nothing but glass was painted at rest, 190,000 pixels with each picture, and that took 5 to 8 of the 16.7 ms that a picture has. Scrolling adds rows, and then every second picture of the screen came too late: 29 of 60 in a second.

- **The page holds the pixels of its plates** while there is glass on it, as they went to the browser and were gone before (`Plates.held`). At most 8,388,608 pixels, which are 32 MB (`HELD_FOR_GLASS`), and those of sheets are there anyway. They go with the plate, with the last pane, and when nobody sees the page any more. With more than that the rest is painted as before.
- **Glass that comes onto a page later** has the plates below it painted once more, each only once (`OnPlate.was_asked`). Until then it is painted as before.
- **If a pane's first step isn't where it was** all below it is painted, as before.
- Pixels go to the browser without another copy of them in between, unless the page holds them.

**How right the picture is:** an edge of a box that is turned or lies between two pixels is mixed by the plate and not by the painter, as everywhere on plates. So below glass it is what the card shows beside the glass. The tests allow no pixel in a pane that is off by more than 40 of 255. How far they are off is printed (`THROUGH`): on 2 January 2027 by up to 2, with 172,761 pixels of glass in each picture, all of them put together from plates, for which the page held 1,043,808 pixels. That is 4 MB. The limit could go down to that.

**Not done:** the panes are still painted one after the other, by one thread. And what goes to the browser is still written pixel by pixel.

**Tests:** in `engine/page/stills_tests.blood` "what shows through glass is put together from the plates that the page holds, and no box is painted anew for it", "glass above glass, two panes that are one, and glass with something in it that moves are right over plates", "glass that comes later has the plates below it painted once more, and the page lets go of their pixels with the last pane" and "the page holds no more pixels of plates than it may, and none of a plate that got others". The first two were green on 2 January 2027. The other two have no green round written down yet, and run with all tests before the release.

## Only the parts of a sheet that are another picture are copied to the card

An upper sheet was one plate around all that is on it. With something at the top of the view and something at its end that plate was as large as the view, and all of it was copied to the card again if a single pixel was another one, or the page scrolled.

- **A sheet comes apart into up to six areas that don't touch** (`Sheet.patches`, `engine/paint/sheet.blood`), each no larger than what is on it, and each is a plate. With so many sheets that there could be too many plates it stays whole. The squares that it is worked out with go along with the page (`Sheet.shift`), so the same things come apart in the same way wherever it is scrolled to.
- **A part whose pixels are the same ones keeps its plate**, and only its place is another (`Page.renew_plates`). To find out, the page reads the part where it lies and compares numbers that stand for its pixels (`prints_within`), as it does for the picture of the window.

Measured with a test that isn't kept, as it could turn this off: on the pages of "a page on plates scrolls with its sheets …" and "a page with pictures from files …", for each step of scrolling:

| Page | Steps with their sheets | Copied before | Copied now | Read for that |
| --- | --- | --- | --- | --- |
| busy, 1280 by 800 | 53 of 53 | 583,705 | 583,705 | 583,705 |
| pictures from files, 800 by 600 | 51 of 51 | 92,130 | 24,314 | 60,599 |

**Where it gains nothing:** on the busy page something new comes into every part with each step, so all of it is copied as before, and reading it first is for nothing. That takes about 0.25 to 0.4 ms for each picture. This was worked out from a program of its own, which reads 675,840 pixels in 0.28 to 0.48 ms. It was not measured in the page.

**Not done:** a sheet could have some rows beyond the view, so that a step brings nothing new for its tall parts. That only the rows that came in are copied is in the next section.

**Tests:** in `engine/paint/sheet_tests.blood` "a sheet comes apart into few areas that don't touch, and all that is on it is in one of them", "a sheet with something at its top and at its end has two small parts, and one that is empty has none" and "a sheet that went along with its page comes apart as it did before". In `engine/page` "a part of a picture has the same numbers as one of its own, and others with one other pixel" and "of a sheet with two parts far from each other only the one that is another now is copied, and neither if they only went along with the page", which counts the pixels that are copied.

## A step of scrolling pays only for what is new

**Why:** on `lag.html#busy` in a window with 1280 by 779 pixels each picture took 22 to 28 ms while somebody turned the wheel, and 29 of 60 pictures of the screen got a new one. At rest it took 5 to 8 ms. For each step 190,000 to 370,000 pixels of sheets were painted, 450,000 to 720,000 of plates were made again, and 190,000 of glass. Four things of that were for nothing:

- **One plate around all that is on an upper sheet.** A box that had other colours within the last ten seconds counts as one that moves, and the text that goes by above it is on a sheet of its own. The labels of the glass are on that sheet too. On a page with more than 21 things in the order of its layers a sheet was one plate, as large as all of that together, and with each step it was cut out, sent and copied to the card.
- **What stays with the view was painted twice**, once as such, and once more as it isn't where the sheet went (`Layers.changes`): the red box 67,000 pixels each time, and the scrollbar 12,000.
- **All empty squares of each upper sheet were read** with each step, to find out that they are empty.
- **Each pane of glass that new rows cut was painted on the sheets**, though it has a plate of its own.

**What changed:**

- **A sheet knows how far it went and where it is another picture since somebody took parts of it** (`Sheet.settle`, `gone_since`, `is_other`). Only `Sheet.take` and `Sheet.shift` change its pixels, and both note it. What is painted once more and comes out the same doesn't count: each row is compared before it is copied.
- **A large part of a sheet comes in pieces of at most 64 rows** (`Sheet.pieces`), by lines that go along with the page. A piece that only went along keeps its plate, also when the edge of the view cuts it off by now, and nobody reads a pixel for that (`Page.plate_gone_along`). Only pieces with new rows are copied again.
- **The scrollbar is a piece by itself**, as it is another picture with each step and everything beside it isn't.
- **Text that gets to another sheet is painted once for both**, and not once for the one that it leaves and once more for the other: after twelve clicks that were 10,000 pixels for each picture on average, and 26,600 at most.
- **What stays with the view is painted once** (`Layers.changes` with `done`). On a sheet everything counts two pixels wider than it is (`BESIDE_EDGES`), and what is painted for it is as wide now: a first try left these two out, and painted the box twice all the same.
- **A pane that has a plate is not painted on the sheets** when rows come in beside it (`Blurred.is_glass`).
- **New rows and what sticks a little below them are two parts.** Joined they are one as wide as the view and as high as both, and while a page with a sticky box rolled up that were 47,500 pixels too many in each picture. A part counts as 50,000 pixels by itself everywhere else (`PER_PART`). For steps of scrolling on sheets it is 14,000 (`PER_STRIP`), from a measurement in a test build: 600 times one joined part of 1280 by 64 pixels took 1.17 ms each, two parts of 1280 by 15 and 310 by 49 took 0.45, and one of 10 by 10 took 0.17. Nothing else uses that number.

**Measured** on 2 January 2027 on the busy page, for each of 74 steps of a turn of the wheel, which took 130 pictures:

| | Painted on sheets | at most | Read for pieces | Copied of pieces | Other plates | Glass | Wrong |
| --- | --- | --- | --- | --- | --- | --- | --- |
| after 760 pictures | 230,824 | 303,360 | 139 | 139 | 56,752 | 290,903 | 0 |
| after 200 pictures and 12 clicks | 248,372 | 336,004 | 15,779 | 13,613 | 54,773 | 290,960 | 0 |

A step can take two pictures, and glass is painted in each of them.

**Limits, and why:** 64 rows for a piece (`BAND_OF_SHEET`), as the squares that sheets come apart in. A step of 35 rows often touches two of them: with 128 rows that were up to 163 to copy, which is more than the limit in the test. Parts with up to 65,536 pixels stay whole (`SMALL_PATCH`). If more than 32 places of a sheet are others (`MOST_SPOTS`) one around all of them counts. If there were more plates than three quarters of `MOST_PLATES`, the parts stay as large as they are.

**Small text on a moving plate is soft until about 0.3 s after it stands.** The card puts the plate between the pixels of the window, or a little larger, and of 8 by 8 pixels of a name up to 35 were another colour than on the page, by more than 40 of 255. Once the plate rests it is painted for its place, and no pixel is wrong. The two tests with such cards ("letters that come in far below and a card that rises leave the sheets of the view" and "two cards whose shadows change stay with the card") allow 40 of 64 while a card is on its way, none from the picture on in which all cards rest, and 30 pictures until then (`SOFT`, `SOON_SHARP`). All other tests have the limit of 32 as before.

**Security:** all of this is in the process of the page. The browser gets the same messages as before. A plate may begin outside of the view now, as those of boxes do, and the browser checks these places as it does for boxes.

**Not done:** what stays with the view is still painted once with each step, where it was and where it is now, unless it has a plate or lies on an upper sheet: see the next section. If it is opaque and nothing lies above it, its pixels could stay. Glass on a plate is painted with each step. A plate whose transition has ended could rest at once. Now it waits for `RESTS_SOON` as one does that a script moves, of which nobody knows whether it goes on.

**Tests:** in `engine/page/stills_tests.blood` "a busy page pays for the new rows with each step of a turn of the wheel, and for nothing that only goes along, also right after somebody clicked on it", which says for each step how many pixels were painted on sheets, read and copied, and has a limit for each (`Lab.may_spend`), and the same limits in "a page on plates scrolls with its sheets, and the window shows it as it is". In `engine/paint/sheet_tests.blood` "a sheet knows how far it went since somebody took parts of it, and where it is another picture since", "a large part that ends far from the scrollbar comes in pieces too, and so does one that is nothing but that" and "what is large on a sheet comes in pieces, and only those are others after a step that rows came in on".

## What covers the view and stays there has a plate of its own

**Why:** a page with a film of grain over all of the view scrolled at 8 to 10 pictures a second on 2 January 2027, no better than 0.1.13, where Chrome had 45. Such a film is a picture over the whole window, hardly to be seen, that stays where it is while the page goes along below it. It lay on a sheet, and sheets go along with the page. So with each step, even one of 10 pixels, all of the film was painted again at its place, and with it all of the page below, 1,351,000 pixels, by one thread. Then the sheet was another picture, and all of it was copied to the card once more. That is read from the code and the profile. Measured in turns on 2 January 2027, twelve rolls each: 10.8 pictures a second in 0.1.13, 24.8 now, 46.5 in Chrome. The first roll after the page opens is no better than before (9 and 10), since the page loses its layers there.

**What changed:**

- **It gets a plate, although it doesn't move** (`Page.wide_that_stay`, `Tree.plates_that_stay`), as soon as the page has sheets. The page and the film are painted once, and the card puts one above the other. Chrome does the same with what stays with the view.
- **What has a plate is on no sheet**, so nobody paints the sheets again where it is (`Page.parts_of_sheets`). If it goes back to a sheet `Layers.changes` finds that there is something new on that.
- **What stays and has no plate is painted only on the sheets that it is on** (`Tree.sheets_of`). The words of a head of glass lie on an upper sheet, so the page below that isn't painted again. A layout gives all boxes other numbers, so the page notes before it who was on which sheet. A box that has nothing to show of its own, like one that only holds others, doesn't count for the sheet that it is on (`Layers.bare`): such boxes lie on the lowest sheet wherever their words are, and for them that one was painted after all. What is on the lowest sheet, and what a blur touches, is painted on all of them as before.
- **Plates are never to be slower than none.** If more than half of the view would be new on the sheets with a step, beyond the rows that came in, the page is painted as ever, by all threads. The profile says "too much is new on its sheets". Such a page scrolls without plates until it rests. The rows themselves count only if two steps one after the other are larger than half of the view: one alone is mostly a step that came late, and the next ones are small again.

**Which boxes:** those that don't always scroll with the page and cover a quarter of the view or more, if the page is longer than the view, nothing in them moves, and they can have a plate at all. What a style makes with `::before` counts as well. And two things on top:

- *No letters.* On a plate they lose the colours at their edges, as nobody knows there what will be below them.
- *No glass above it.* Glass shows what is below it. On one sheet with that it is a part of the sheet, but above a plate it is a picture of its own that changes with every step. A page with much glass over a ground that stays would lose all of its plates.

Letters of the page above a picture that stays *behind* it are on an upper sheet then, and lose these colours where nothing solid is below them, as letters above anything that moves do.

**Memory:** such a plate has as many pixels as the box, 4 bytes for each. The browser keeps two places for it in turns, and the card has it once: 12 bytes for each pixel at the most. In a view with 1,351,000 pixels that is 16.2 MB. The page keeps no copy for glass, as it does of other plates, because none lies above it. The pieces of the upper sheet that held the film until now are gone for that. All such boxes of a tab together may have 4,194,304 pixels (`WIDE_SHARE`), so this is 50 MB for a tab at the most. That is enough for one in a view of 2560 by 1440, and not for one of 3840 by 2160: with the sheets, which are as large, a page could come over its room for plates there and lose all of them. All of it goes when the tab is behind, as with every plate: the page drops its own, and the browser after two seconds. These numbers are worked out from the sizes, and not measured.

**Security:** it is an ordinary plate. The browser gets no new message, and checks number, size and sum as before. Who is on which sheet is known only in the page's own process, and finding that takes one walk over the boxes for each sheet, however deep they lie in each other.

**Not done:** a page that came off its plates while it scrolls gets them back only once it rests. In a view of 3840 by 2160 such a film has no plate. And what stays with the view and lies on the lowest sheet is still painted with each step, where it was and where it is.

**Tests:** in `engine/page/stills_tests.blood`. Each picture is compared with the page; where nothing else is said no pixel may be off by more than 3 of 255, as the card mixes the film with the page and glass is put together from plates.

- "a film of grain over all of the view stays there while the page scrolls below it, and nobody paints it or the page again": the film lies above glass, cards that move and letters. While the wheel turns it gets paler, goes away, comes back, has a box in it that moves, and the view gets another size.
- "grain that a style alone puts over a page has a plate as well".
- "the page below a head of glass isn't painted again while it scrolls, and the glass shows what changes only there": a box below the glass moves and has another colour with each picture, and then there is a layout for each. The test counts the pixels of the lowest sheet, and the steps that kept their sheets.
- "one large step leaves a page on its plates, and two in a row have it painted as ever".
- "a picture that stays behind a page has a plate as well, if there is no glass above it": up to 40 of 255, for the edges of letters.
- "where so much would be new on the sheets with each step a page is painted as ever while it scrolls": pages whose film can have no plate.
- "a page on plates scrolls with its sheets, and the window shows it as it is" has the film on two of its pages, at 100 and at 125 percent. What has a plate doesn't count any more for how much a step may paint on sheets (`Lab.may_spend`).

Measured in these tests on 2 January 2027, in a view of 800 by 600, where the edges of the film have whole pixels:

| What the page has | Steps that kept their sheets | Pixels painted on sheets in a step, at most | Of these for nothing on the lowest sheet |
| --- | --- | --- | --- |
| A film above it | 21 of 21 | 76,400 | 0 |
| The same with `::before` | 21 of 21 | 76,400 | 0 |
| A picture behind it | 21 of 21 | 76,400 | 0 |
| A head of glass | 22 of 22 | 75,600 | 0 |
| A head of glass, and a layout for each picture | 22 of 22 | 73,200 | 0 |
| A film that goes away, comes back or has a box in it that moves, or a view of another size, in the middle of it | 10 of 22 | 74,800 | 0 |

In the last row the page is painted as ever from that moment until it rests. In one more roll, right after the one with the box that moves, it had no plates at all (0 of 21), because there was too much glass. On a busy page that somebody clicked on, a step painted 118,928 pixels on average, and 248,372 before this (182,712 and 336,004 at most).

A film with stripes at 45 degrees was wrong at two pixels of the window in the first run. Its edges lay within a thousandth of a pixel of the middle of a pixel, and there it is a matter of rounding which colour the painter takes, with plates or without. The film of the tests has stripes along the rows and columns since then, and the limit stayed.

## The window has the lowest sheet itself below its plates

While the card puts a page together the window's own picture is the lowest sheet, and everything else lies on it. For that the page made a copy of the sheet with each picture in which it changed, as large as the view, in memory that it got for it and gave back with the next one. In Blood `.clone()` of a list copies it, and nobody had noticed this one.

**What changed:** there is no copy any more. The browser's pixels come from `Page.painted_at`, and that reads the sheet while plates show. The canvas on which the page paints itself has nothing then, and gets its size again as soon as the page is painted as ever.

**What has to hold, and the test for it:**

- **The page's own picture is whole again after plates**, also when the window doesn't want any more, has another size, hides the page, or the sheets are lost in the middle of a turn of the wheel: then all of the page is painted, as before. "the window has the lowest sheet itself below its plates, and the page's own picture is whole again after them" has each of these three times in a row, and compares every picture.
- **The browser never gets half a picture.** It reads the pixels right after the turn that made them, and nothing paints in between. But before that the page may hear something, if the picture has to wait for a window that still reads the last one. Only hiding the page lets go of the sheets then, so the lowest of them goes to the canvas, without a copy (`Page.keep_ground`). "the browser gets what lies below plates as it was in that picture, whatever the page hears before it has sent it" has six things come in just there.
- **Nobody else reads the canvas.** Screenshots, also those for agents, paint on one of their own (`Page.screenshot`), and whoever asks for a whole picture with `In.Paint` has the page leave its plates first. "whoever asks for a picture of a page on plates gets it as it is now, also in the middle of a turn of the wheel" does both again and again. Small pictures of tabs the browser makes by itself, from the pixels and plates that it has (`Browser.whole_picture`, `Browser.flatten`). It never asks the page for that, and can't reach its canvas.

**Only what is new of it is read.** To find out which parts the browser lacks the page has a number for each 64 pixels beside each other (`Prints`), and for those it read the whole sheet again with each picture, although the sheet itself knows where it has another picture since somebody asked last (`Sheet.settle`, which the plates already use). Now the numbers remember from which sheet they are and how far they went (`Prints.follow`). If the sheet went the same way, only its new places are read, and what has no number. In any other case, such as after a picture that was painted as ever, all of it is. "of a sheet that only went along and has some new parts just those are read, and the numbers are as if all of it was" compares that over 60 steps with reading everything, and the lab does so for every picture on plates of every test (`Lab.knows_ground`).

**What is painted aside goes where the last was.** Strips of sheets and panes of glass are painted on canvases of their own, several for each picture while somebody scrolls. Each was new memory, which Windows clears piece by piece as it is used first: for 780 KB that took 0.30 ms in a trial, and 0.023 ms in memory that was there already. For a pane the page made a clear canvas, threw it away, and took a copy of what lies below it instead. Now there is one piece of memory for all of them (`Scratch`), which is cleared each time, and a pane goes right on what was put together for it. It is as large as the largest of them was, 4 MB at the most, and goes when the page rests, as the canvas does. The pixels of plates that the page holds for glass go where those of the same plate were (`Plates.hold`). "memory for what is painted aside is clear each time, and asked for once" and "the pixels of a plate that got others go where the old ones were, and are the new ones" are the tests. The pictures of the single sheets in a strip still get memory of their own each time: they are made deep inside of painting, as layers are. What a pane of glass ends as was put together row by row, each of them in memory of its own first, and where they came together grew again and again. While nobody scrolled the page still asked for 3.6 MB for each picture with 155,000 pixels of glass in "a picture on plates takes no memory for a copy of the view", and more than half of that was this. Now it is asked for once, and that is 1.7 MB for each picture. The test says that it has to stay below half of the view at rest. The first round of tests also showed that one small thing painted aside threw the large piece away: `append_move` into an empty `Vec` takes over the memory of what comes. So half of what was painted aside while somebody scrolled (9.4 of 18.1 million pixels) still went into new memory. Now that is 0.14 million.

**What it saves:** one copy of the view for each picture in which the lowest sheet changed, and as much memory for as long as plates show: 4 MB for a view of 1280 by 800, and 6.4 MB at 125 percent. Worked out from the sizes, not measured in a window yet. "a picture on plates takes no memory for a copy of the view" prints what a picture asks for (`GRABBED`).

## Markdown shows as a page

A file in Markdown opens as a readable page: headings, lists, tables, code, pictures. Until now one saw the bare text. Everybody who writes programs reads such files every day, and somebody in the Blood group had long wanted it.

**When:** in a tab or window of its own, for `text/markdown` and `text/x-markdown` at any address, and for `text/plain` if the path ends in `.md` or `.markdown`, as many servers send it. That goes for local files, too. Frames and Workers get the text as before, and what a server wants downloaded is downloaded (`is_markdown`, `begin_document` in `engine/page/loader.blood`).

**How:** `engine/markdown/markdown.blood` takes text and gives HTML, and has no access to anything. It is written from the rules of CommonMark 0.31.2, with what GitHub adds: tables, strikethrough, task lists, bare addresses and headings that links can go to. `frame.blood` puts our page around that. The page has the text in it twice, formatted and as it came, and two buttons above it choose by CSS alone. A mark in the address would have needed the file again and a say in everything that takes addresses apart. "Save page" gets the file under its own name, and the command `text` gives the file's text, not the formatted one. As with any page, lines in that answer which begin with a sign such as `-` or `>` stand in quotes, so that agents can tell them from what the browser says.

Of the 655 examples of CommonMark 579 come out the same. Of the others 62 have HTML that we leave out or write anew on purpose, 5 have addresses with other schemes, 5 are addresses that GitHub makes links of and CommonMark doesn't, and 4 are small things (`[` in an address, `ẞ` as `SS` in the name of a reference). The examples are not in our tests, as their license asks for more than ours.

**Security.** The text is from a stranger and has the origin of the website, so each of these has to hold by itself:

| Measure | Why | Test |
| --- | --- | --- |
| No tag of the text goes through. Those of a short list are written anew, with named attributes and checked values. No `style`, `class`, `id`, `name` or `on...`, no form, frame, SVG, script, style, `meta`, `base` or `link` | Nothing that we didn't think of gets in | "nothing that runs gets out of markdown": 90 attacks in 8 surroundings each, read once by a strict reader that knows nothing of the converter, and once by our own HTML parser and our own reader of addresses. "no mix of signs gets anything out of markdown": 3,000 texts by chance |
| Links only to `http`, `https`, `mailto` and places relative to the file; pictures only `http`, `https`, relative, and `data:` with pixels. Entities, control characters, spaces and capitals are resolved before the check | `javascript:` and its disguises | the same |
| A policy of our own: nothing loads but pictures and our one style, by its hash. No script runs, no form is sent, `<base>` doesn't count (`guard_markdown` in `engine/page/policy.blood`) | If the converter has a hole | "no script runs in a text in Markdown, even if its tags got through" puts scripts, handlers and styles into the finished page |
| The policies of the website, and of a page that made a `blob:`, count besides. Only our style is let in, in front of their own rules | Ours must not weaken theirs | "our page around markdown lets in pictures and its own style, and no more than the policies of the website" |
| A heading gets `<a name>` and no `id`. Links find it, but it is no name on `window` or `document` | A heading can't pass for something of the page | "what GitHub adds to markdown", and "links of a text in Markdown work, also those to its headings, and two buttons choose how it shows" |
| More than 2 MB, or more than 100 parts in each other, show as plain text | The page needs all of the text before it shows any, and deep trees cost every later step | "markdown that is too long or too deep stays as it is", "frames, other plain texts, and what is too long or too deep show the text as it is" |
| Looking ahead in vain, and what references add, have a budget that depends on the length | Long runs of brackets, stars or quotes stop careless converters for minutes | "the time for markdown grows with its length only": 48 hostile texts |

Pictures from local files and from computers nearby were already kept from websites (`net/local.blood`, `net/site.blood`), and that holds here, too. Only a page from a file may show pictures from files.

**Pictures from other servers** load at once, and a switch in the settings turns that off: "Load pictures from other servers in Markdown files", under Privacy. It is on unless the profile has `off` in the file `pictures`. Whoever writes a file can put a picture in it that only says to their server that somebody opened it, when, and from which internet address. That is a matter of privacy and not of security, as no picture can run anything here. Most files have pictures for good reasons, so it is the user's choice.

- The policy does it, not the converter: with the switch off ours says `img-src 'self' data:` instead of `http: https: data:`. So it also holds for what the converter might miss, and the plain text stays as it is.
- `'self'` is the server that the file came from, also where the website puts its page into a sandbox and it has no origin. Other names of the same website, such as `img.example.com`, are other servers. For a local file there is no such server: it has the pictures beside it (`file:`) and those in the text itself.
- A server of the website can't lead the request elsewhere: each request takes the policies along (`rules_for`), and the network asks them again at every redirect (`Quest.follow` in `net/fetch.blood`).
- The description of a picture shows instead. The line above the text says "Pictures from other servers are off", but only if the file has such a picture. What the policy of the website leaves out isn't meant by that.
- It goes to the page with everything else that it is told when it opens (`Opening.far_pictures`), so open pages keep to what was. Private windows read it from the same profile.

Tests: "without pictures from other servers a text in Markdown has those of its own website, and the line above it says so only if it lacks some" (with sandbox, local file and redirect), "pictures from other servers stay away from a text in Markdown if the user wants it so, and a server can't lead there", "pages hear whether the user wants pictures from other servers in Markdown, also in a private window", and the one for all settings in `ui/ui_tests.blood`. That the network keeps to these rules was tested before (`net/net_tests.blood`, "A server can't lead it where the page doesn't allow it").

**Time:** 1 MB of plain words takes 14 ms, 1 MB as in a README 50 to 60 ms, and the worst that we found 0.7 s.

**What one should know:**

- Websites with a strict policy keep their say. Where one allows no pictures the alternative text shows instead. As far as we know raw.githubusercontent.com is such a one (from memory, not looked up).
- A text that was inert on a website now has links that one can click and pictures that load. It looks like a page of that website, and the line above it is all that says otherwise.

**Not done:** footnotes, coloured code, formulas, diagrams, `:emoji:`, boxes such as `[!NOTE]`, the block of settings that some files begin with, and `colspan` in tables that are written in HTML.

## The pixels of plates go through memory that the page and the browser both have

**Why:** with each step of scrolling a page sends the pixels of its plates and of its glass: some 230,000 on `lag.html#busy`, which is 0.9 MB. They went through the socket like words do. On Windows that is a pipe with room for 64 KB, so the page waited about 14 times until the browser had taken the next piece, and the browser took it with the one thread that does everything else, too. On that way the pixels were copied again and again, twice of it one by one. The picture itself never did that: it lies in the sheet, which both have.

**What changed:**

- **First the plain part:** a message has room for all its plates from the start, 1,024 pixels go into it at a time, and the browser copies each plate in one go. That helps wherever pixels still go through the socket.
- **On Windows the page puts the pixels into memory that both have, and only says where they are** (`page.Hatch`). Behind a message with plates come 12 bytes: the place, and the number of the letter. The browser copies them from there to where its plates are, and no page has that memory. When it asks for the next letter, it writes down the number of this one, and then the page may use the place again. The number 0 says that the pixels follow in the message as before.
- **Nobody waits.** Without a free place the pixels go through the socket. So do all plates of a page that begins with more than fits.

**Which memory:** the last 16 MB of what is reserved for the page's sheet. Of these 3.2 GB Windows only takes what somebody asks for, and the largest picture with all that belongs to it ends at 1.75 GB. So the process of a page starts as it did: no other handle, no other right, and nothing in the rules of its sandbox is different. Both sides take just this piece into their memory, by itself.

**How much memory:** 16 MB for each tab at the most (`HATCH_ROOM`), and only what was used. The page takes the first place that is large enough, so a tab in which somebody scrolls should need 2 to 3 MB; that is worked out and not measured. It doesn't count as part of `PLATES_ROOM`, since that is about what the browser and the card keep, and here nothing stays longer than until the browser has read it. When the tab goes behind, or its page rests, the page tells Windows that nobody needs what is in there (`rest_hatch`). Windows can then use that memory for others, but still counts it for this program until the process of the page ends.

**Limits, and why:** 16 MB, as it is room for eighteen pictures of 230,000 pixels. At most 16 letters that nobody has read yet (`MOST_LETTERS`), so that looking for a place stays short. Neither was tried with other numbers.

**Security.** The page is not trusted with any of this. What is shared, who checks it, and which test shows it (all in `processes/hatch_tests.blood`):

- *Shared:* these 16 MB. The page could write there before, as it can everywhere in the memory of its sheet. The process of the window gets no handle of a page's sheet at all, so it never reads there. It shows plates from memory that no page has, as before, with two places in turns for each plate.
- *Place, size and sum* come with the message, and never from the shared memory. By the time the browser looks at them they are in its own memory, and that is where it looks at them again when it copies. The sizes of all plates together may be no more than `PLATES_ROOM`, and all of their pixels have to lie between the two numbers of the browser and the end. Otherwise the page breaks the protocol, and is stopped. "no number of a page leads the browser out of the memory that both have", and with random letters "whatever place a page names, the browser reads all of it in that memory or nothing".
- *What the page writes while the browser reads* changes colours, and no size or place. The browser looks at each pixel once, when it copies it, and decides nothing by any: "what a page writes into that memory while the browser reads changes colours, and no size or place".
- *Memory that the page never asked Windows for* would end whoever reads there. So the browser asks for it itself before it reads. That is in the first of these tests, too. After that it can't go away, as Windows lets nobody take a part of such memory back, and giving it back (`rest_hatch`) only says that what is in there doesn't matter. We tried with two processes what a page could do to that end: take it back, give it up, set other rights, ask for it first without any, make all of it smaller. The browser could read each time. What we didn't try is how that goes when the computer runs out of memory. "a page can't take memory away that the browser has asked for, nor keep it from reading there".
- *The numbers that the browser writes there* are only for the page. If the page writes over them it gets its own pixels wrong, and nothing else. The browser never reads them.
- *Time:* a letter of a few bytes can have the browser copy up to 16 MB now. It still does what one page sends for 4 ms at a time at the most and one letter more, and then looks after everything else (`PAGE_TURN`).
- *Processors with ARM* may show the page the number of a letter before the browser has read all of its pixels. Then a picture could have colours of the next one, and nothing worse. We build no BloodReaper for Windows on ARM. Whoever does has to put a barrier before that number is written.
- *A place is never written while the browser may still read it:* "a page never writes where the browser may still read, and gets each place back once that has read it" in `engine/page/hatch.blood`, and "while the browser reads nothing a page never waits for a place, and never writes where pixels wait".

**Elsewhere:** Linux, macOS and the lab for tests have no such memory, and everything goes through the socket as before. "the pixels of plates come to the browser as the page has them, and clear where it has none of that size" is about that way.

**One copy, and no more.** At first the browser copied the pixels twice: into memory of its own, and from there to the plates. The first copy made it safe to say right away that the letter was read. Now `Process.next` only notes where the pixels are (`InHatch`), and says that they were read when it is asked for the next letter: by then the plates have them, or nobody wanted them. Three things keep that safe. Nobody keeps the place: `Process.handed` has it only until the next letter. If the process of the page is gone, its memory is gone with it, and then there is no place to ask for either. And the checks are the same ones, before anybody looks. "pixels go from that memory to the plates in one go, and the page may use the place again only after that" and "the browser puts the pixels of a page's plates where the window finds them, and looks nowhere once its process is gone".

What that saves is the copy and, above all, fresh memory for it: tried by itself, the system took 0.30 ms to give 780 KB that nobody had used yet, and a copy of 0.9 MB took 0.04 ms. In the test, a letter of 6 MB now takes 528 bytes of fresh memory from its arrival to the plates, where it took a whole copy of those 6 MB before. What that is in milliseconds in a window isn't measured yet.

A letter for which there was no place brings its pixels through the socket, as before, also right behind one that had a place. Its number is 0 then, and nothing of the letter before is left to be taken for it: "what comes through the socket behind a letter in that memory brings its own pixels, and never those of the letter before".

**Two large letters in a row** have room: the largest that we saw on `lag.html#busy` had 5.8 and 6.5 MB, and both together need 12.3 of the 16 MB. A third one goes through the socket if the browser has read neither, or only the smaller one. That is rare, as the page waits for the browser after each picture with plates. "two letters as large as the largest that we saw have room there one after the other"
