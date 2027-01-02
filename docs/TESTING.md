# Testing: what is checked, how, and what that doesn't show

The numbers are those of version 0.1.14, from 2 January 2027, on Windows 11. Tests are in the files they test or in `*_tests.blood` beside them, as `test "what should be so" { ... }`. `blood test engine/css` runs a folder, `blood test engine/css -k NAME` those with that in their name. A test with `(seed: u64)` runs 8 times with other random numbers.

## The full run for 0.1.14

First `blood check --all-errors .` over everything: no error, 338 seconds. Then every folder, one after the other, as two at once take more memory than the computer has.

| | Tests |
|---|--:|
| In the source | 4,937 in 456 files |
| Left out, as they are only for Linux or macOS | 30 |
| Run | 4,907 |
| Passed | 4,863 |
| Not passed | 44, all in `window/` |

- **The 44** play an X11 or Wayland server for our window code, and get nothing on Windows. 43 fail. The compiler refuses one, "wayland: copying, and what is dropped", as it needs a function that Windows doesn't have. The other 90 of that folder passed. **This run says nothing about the window on Linux.**
- One more was red at first: "a page whose boxes only glide paints nothing, and the window shows it as it is". It expected 4 plates, and there are 7 since large ones are sent in pieces. The program was right and the test was old. We corrected the test and ran it once more.
- `browser/` is too large for the compiler to test at once on this computer. It ran in parts. We compared the names afterwards: none is missing.
- Adding up what the folders print gives about 4,920 passed, as some tests are picked from two folders. Each is counted once here.
- The run was at commit 4e05f4513. Up to c7a64afdf, which these documents describe, only the README and that one test changed.

`.github/workflows/` has such runs for Linux, Windows and macOS on GitHub. Their results are not in these numbers.

## Kinds of tests

**One thing in, one answer out.** Most are like that: a style, a script, a file, and what has to come of it.

**The quick way against the slow one.** Much of the browser is there only to save work. Such code is tested against the plain way, with pages or programs that a random number makes up. Nobody has to know the right answer, only that both agree.

- `engine/layout/keep_tests.blood`: "a changed page comes out as if it were laid out from scratch"
- `engine/page/stills_tests.blood`: "random pages look the same in layers, whatever moves in them", "random pages look the same in the window while they scroll and things move on them"
- `user32/table_tests.blood`: "layers on the card look as the processor paints them, if there is a card". Without a card it passes and has tested nothing, so "layers on Windows in place of a card look as the processor paints them" does the same with Windows' own painter.

**Made-up programs for Bloodscript**, our compiler for JavaScript ([BLOODSCRIPT.md](BLOODSCRIPT.md)).

- `forge/script_tests.blood`, "made-up scripts do the same with machine code", and `forge/call_tests.blood`, "made-up functions that call each other do the same with machine code": 60 programs each, by the interpreter and as machine code. The test fails if 40 or fewer of them became machine code at all.
- `forge/forge_tests.blood`, "the first made-up programs": 300 for WebAssembly.
- `forge/attack_tests.blood`: scripts written to break what the compiler relies on. Each runs by the interpreter, as machine code, and as machine code with the garbage collector at work all the time.
- `forge scripts 0 5000` and `forge calls 0 5000` try as many more as one likes. Such longer runs are done by hand.

**Hostile pages.** A page's process may be taken over, so the tests send the browser what such a page could.

- `processes/apart_tests.blood`: "a real page's messages, changed at random fields and orders, never trap and keep their origin", "whatever a website does with its frames and tabs, nothing of another one gets to it"
- `browser/browser_tests.blood`: "whatever bytes a page sends over its socket, nothing traps"
- `processes/hatch_tests.blood`: "no number of a page leads the browser out of the memory that both have"
- `processes/appcontainer_tests.blood`: "on Windows a page process opens, reaches and starts nothing, and goes on". It starts a real locked process, which then tries.
- `net/hostile_tests.blood`: "whatever comes in, nothing traps"
- `engine/font/hint_tests.blood`: "programs of random bytes end, and leave no trap"

**How much work it is.** A page can look right and still be painted three times. So some tests count pixels instead of milliseconds, as those are the same on every computer. "a busy page pays for the new rows with each step of a turn of the wheel, and for nothing that only goes along, also right after somebody clicked on it" in `engine/page/stills_tests.blood` allows 150,000 pixels of sheets for a step.

**Tests of the tests.** A comparison that never finds anything is worth nothing. "whoever compares the window with the page finds a small thing that is missing or in the wrong place" takes a box of 14×14 pixels away and asks whether the comparison says so. Another test in that file counts how often the cases that the random pages are meant for really come up.

## By hand, with the real program

These are not in the repository, as they are scripts for one computer.

**The ghost test.** When a page scrolls and a script moves something in the same picture, a wrong order leaves a trace of the old place. The test opens a real window, does both at once, takes a picture of the window, has all of it painted anew, and compares. More than 24 of 255 in a channel is wrong. Ten kinds of pages, each in four ways: 40 comparisons, and 0 wrong pixels in 0.1.14. It looks only once everything is at rest, and nothing lies on plates then. So it doesn't show what a picture in the middle of a movement looks like.

**Real websites.** Signing in to Google, GitHub, React, Wikipedia, and a page with very much glass were tried with the release. That shows that they open and answer, and no more.

**CommonMark.** 579 of its 655 examples give the same HTML as the specification. The examples aren't part of our tests because of their license.

## How speed is measured

- A real window of 1500×1000 on a real screen, a fresh profile, and nothing else at work on the computer.
- In turns: the version before, Chrome, the new version. A computer that gets warm or busy then slows down all of them.
- From outside: the program that measures sends a turn of the wheel or a click to the window and reads pixels of the screen until they change. It counts what a person could see, not what the browser says about itself.
- The results for 0.1.14 are in [LAYERS.md](LAYERS.md), also those where Chrome is ahead.

What to keep in mind:

- The screen shows 60 pictures a second, so times come in steps of about 17 ms. A small gain doesn't show, and neither does a small loss.
- There are only two or three runs of most things, on one computer. A difference of a few percent means nothing.
- For rolling, one column of 64 pixels is watched. On a page of text it is often white, and the count is too low, for Chrome as well.
- Websites change, and the network isn't always as fast.

Speedometer 3.1, one run each, with what it says about its own spread: Chrome 26.1 ± 5.3, 0.1.14 7.21 ± 0.36, 0.1.13 5.53 ± 1.4. More is better. Chrome is more than three times as fast with scripts of this kind.

Scripts that anybody can run are in [`bench/`](../bench/README.md): how long browsers take to start and to read a page, and how much an agent has to read.

## What is missing

- **The official suites have not been run**: test262 for JavaScript and the Web Platform Tests for everything else. So we have no pass rate, and can't say how much of the web's rules the browser follows. Our own tests show only what we thought of.
- **Nobody outside the project has audited it.** The tests with hostile pages are ours, too.
- **No test goes the whole way** from a page on plates through the browser and the card to the screen. In `engine/page/stills_tests.blood` the processor puts the plates together in place of the card.
- The tests with the card ran on one card, an RTX 3080.
- The full run for this version was on Windows. We have no such run for Linux or macOS to show.
- Random tests find what their random pages can contain. That they pass doesn't prove that there is no such fault.
