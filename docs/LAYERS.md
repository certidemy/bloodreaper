# Layers: how a page moves without being painted again

On most pages little changes from one picture to the next: some cards turn, or the page goes up by 40 rows. Until 0.1.13 that often meant painting all that showed once more. Since 0.1.14 the browser takes such a page apart, keeps the pieces, and on Windows the graphics card puts them together. The pieces are still painted by the processor. This is what the code does on 2 January 2027; where it is unfinished, that is said.

## Three words

- **Sheet**: a picture as large as the view, with things that stand still. What moves lies between two sheets, above one and below the next. The lowest sheet is the window's own picture. (`engine/paint/sheet.blood`, `engine/page/stills.blood`)
- **Plate**: a box that moves, turns or fades, painted once with all that is in it. After that only its place is sent: six numbers of a matrix, an opacity, and the part of the view where it may show (`page.Laid`). What is on the upper sheets, and the scrollbars, go to the card as plates, too. (`engine/layout/plates.blood`, `engine/page/plates.blood`)
- **Glass**: a box with `backdrop-filter`, which shows what lies below it, blurred. It has to be painted each time something below it changes. The result goes to the card as a plate.

Sheets work on every system. Plates need Windows and Direct3D 11 (`Display.lays_plates` in `window/plates.blood`). Elsewhere the processor puts sheets and boxes together for each picture.

## When a page gets sheets

After four pictures in a row in which the same things moved and much had to be painted (`CALM_PICTURES`, `MUCH_TO_PAINT`, `QUICK_PICTURE` in `engine/page/`), or later if sheets were of no use on this page before. At most 64 things may move (`MOST_MOVING`), and only those in the view or within 96 pixels of it count. What stops stays apart for ten more seconds, as it may well go on.

There are up to 4 sheets, and with a card up to 8 (`Page.most_sheets`). What lies still higher is painted for each picture.

A large box that stays with the view while the page scrolls, such as a film of grain over everything, gets a plate even if it never moves (`Page.wide_that_stay`). Otherwise each step would paint all of it again.

## What can be on a plate

A box with a transform or an opacity of its own, mostly. `Stack.plate_or_why` answers with a plate or with the reason against it. Some of those reasons:

- it has a mask, or mixes with what is below (`mix-blend-mode`)
- it leans, or things in it have places in space of their own
- there is glass in it that shows what is below the box
- something else of the page lies in the middle of it
- round corners cut it off, or what cuts it off is turned

The sizes at which plates are painted go by powers of two (`plate_size`), so that a box that grows isn't painted for each picture. Once it has been at rest for 100 ms it is painted again for its exact place. Until then small text on it is a little soft.

## The way of a picture

The page's process runs the scripts of a website and may be taken over by one. It can open no file, no connection and no card. So nobody after it takes its word for anything.

1. **The page's process** paints plates and sheets with the processor. It puts the pixels in up to 16 MB of memory that it shares with the browser (`engine/page/hatch.blood`), and the message through the socket says where. What doesn't fit goes through the socket itself. Then it sends `Out.Lay`: the list of what lies where, lowest first.
2. **The browser's process** checks the message before anything is done with it (`Process.next`, `look_in_hatch` in `processes/process.blood`).
   - More than 256 plates, more than 33,554,432 pixels on all of them, or a place outside of the shared memory: the message is broken, and the page's process is ended.
   - The pixels are copied to memory that no page has (`processes/plates.blood`). If the page writes over them later, that changes nothing that shows.
   - In the list, a plate that isn't there, and a number that isn't finite or is beyond a million, are left out (`hear_lay`).
   - New pixels show only with the next list, so that no picture is half old and half new.
3. **The interface** lies over the page: menus, the address bar, a tip at the mouse. Where it does, its pixels go on a plate that belongs to the window and lies above all plates of the page (`laid_out` in `ui/compose.blood`). Without that plate nothing of the page's layers shows there. A page can't cover a menu.
4. **The window's process** talks to the card (`user32/table.blood`, `user32/board.blood`). It can only read the memory with the pixels. It checks sizes, rows and offsets again, leaves out numbers that mean nothing, and cuts off each layer at its part of the view. If the card fails, the page is painted as ever.

Tests for these checks: `processes/hatch_tests.blood` ("no number of a page leads the browser out of the memory that both have", "what a page writes into that memory while the browser reads changes colours, and no size or place"), `ui/compose.blood` ("what the interface has over a page lies above all that the page can have there, whatever that says"), `user32/table_tests.blood` ("numbers that mean nothing leave a layer out, and nothing else").

## A turn of the wheel

Without plates the browser has some rows more than the view and scrolls by itself at first, while the page's process paints the next ones (`engine/page/beyond.blood`, `browser/coast.blood`). While plates show it is different:

1. The page's process moves all sheets by whole pixels (`Sheet.shift`). No pixel is painted for that.
2. It paints what isn't right after the move: the rows that came in, what stays with the view or sticks to it, and the scrollbars. What is only on an upper sheet is painted only there, and what is on a plate not at all.
3. The upper sheets lie on the card in pieces of up to 64 rows. A piece that only went along keeps its pixels and gets another place.
4. Plates that go along with the page get another place. Those with something in them that sticks are painted again.
5. Glass is painted again, as there is something else below it now.
6. All of it goes to the browser as one list.

On the page of the test "a page on plates scrolls with its sheets, and the window shows it as it is" (1280×800, which is 1,024,000 pixels) a step paints 126,564 pixels of sheets and 173,862 of glass on average, and all 52 steps kept their sheets. So on a page with glass most of the work of a step is the glass.

## When the browser gives up

Layers that cost more than they save are worse than none.

**The sheets end**, and the page is painted as ever until it is calm again, when

- a turn of the wheel makes more than half of the view new besides the rows that came in, or two steps in a row are larger than half of the view: "too much is new on its sheets"
- the page scrolls sideways, or its ground stays with the view (`background-attachment: fixed`)
- the page scrolls while no plates show.

**The plates end**, and the processor puts the page together again, when

- glass covers more than half of the view: "there is too much glass"
- plates that have to be painted again cover more than half of the view: "too much on plates looks different"
- there would be more than 256, or more than 33,554,432 pixels on all of them: "there are too many", "they are too large".

The page tries plates again after half a second, and waits longer each time, up to 8 seconds.

**There are no plates at all** in night view, on paper, while a page is cast, with a video that lies below the page, for a page that is a frame in another one, or with two pages side by side (`Page.may_lie` in `engine/page/plates.blood`, `ui/shell.blood`).

The command `profile` of `hemo` shows these reasons.

## What we measured

2 January 2027, Windows 11, Intel i7-11700F, RTX 3080, a screen with 60 pictures a second at 1920×1080. A real window of 1500×1000, a fresh profile, the three browsers in turns, nothing beside them. Chrome is 159.0.8154.113. Each number is one run; three numbers are three runs.

- *Wheel* and *click*: milliseconds until a pixel on the screen changes, the middle of 10 turns or 12 clicks. They come in steps of about 17, as the screen does.
- *Rolling*: a turn of the wheel every 50 ms for two seconds, and how many different pictures a second were on the screen. 60 is the most.
- *Busy page*: made for this, with 60 turning cards and 12 panes of glass. *Calm page*: the same without those. *Glass page*: a website with very much glass.
- *MB*: what all processes of the browser have for themselves in memory, and on the card, with a window of 1296×868.

| | 0.1.13 | 0.1.14 | Chrome |
|---|---|---|---|
| Busy page, wheel, ms, less is better | 67 66 66 | 33 34 33 | 83 82 64 |
| Busy page, click, ms, less is better | 33 33 33 | 33 33 33 | **17** 49 49 |
| Busy page, rolling, more is better | 53 40 42 | 53 51 56 | 54 54 54 |
| Calm page, wheel, ms | 34 33 34 | 33 33 33 | 66 50 66 |
| Calm page, click, ms | 17 17 17 | 17 17 17 | 17 33 17 |
| Calm page, rolling | 59 60 60 | 60 60 60 | 50 50 49 |
| Glass page, rolling, mean of 12 | 10.8 | 24.8 | **46.5** |
| Wikipedia, rolling | 48 48 50 | 50 51 50 | 43 44 43 |
| GitHub, rolling | 60 60 60 | 60 60 60 | 51 52 50 |
| blood.so, rolling | **50 50 51** | 46 46 48 | 44 46 45 |
| Yahoo, rolling | 26 35 42 | 53 54 46 | 52 48 53 |
| MDN, rolling | 22 21 20 | 21 20 20 | 16 16 17 |
| Glass page, MB in memory + on the card | 401 + 19 | 407 + 39 | **263** + 53 |
| 10 pages of Wikipedia, MB | 1,261 + 19 | 966 + 19 | 1,221 + 128 |

What doesn't look good in it:

- **On the glass page Chrome is nearly twice as fast.** In our profiles about 61 % of the pictures that are missing there were lost while the page's own scripts ran, as scrolling waits for them, and 39 % while the processor painted. The first roll after the page opens is the worst (9 and 10 pictures a second), as there are no sheets yet. Others had 20 to 35.
- **On blood.so 0.1.14 is a little slower than 0.1.13.** We measured it again in turns, 20 rolls for each: 48.3 pictures a second against 50.9, and every set was lower. In two seconds of rolling our painter works for 352 ms there, and in 0.1.13 for 221, as the page now has sheets and plates to keep. Scripts got faster in return, 269 ms against 363. That is what the profile says; which part of it costs the pictures we don't know yet.
- A page with much glass takes more memory than in Chrome. Layers aren't the reason, as 0.1.13 needed about as much. We don't know yet what is.
- The 966 MB for Wikipedia can't be put down to layers. Other things changed between the versions, too.
- On pages of text the numbers for rolling are less certain. The program looks at one column of the screen, and where that is white before and after, it sees no new picture.

The scripts and pages for this are not in the repository yet. [TESTING.md](TESTING.md) says how they work.

## How exact it is

The card mixes the pixels along an edge in another way than our painter. So a page on plates isn't the same to the last bit, and the tests say how far off it may be.

- Most tests count a pixel as wrong if it is off by more than 40 of 255, and fail if more than half of any 8×8 square is wrong, as then something is missing (`Lab.wrong_in_window` in `engine/page/stills_tests.blood`).
- Layers at rest on the card may be off by 2 of 255, turned ones by 24, and by 0.6 on average ("layers on the card look as the processor paints them, if there is a card").
- Letters on upper sheets have grey edges instead of coloured ones, as nobody knows what will be below them.

## What isn't done

- **Blur on the card.** Glass is painted by one thread of the processor.
- **Scrolling by the browser with plates.** While plates show, each step waits for the page's process. A script that is busy for long holds up the wheel. Without plates the browser can go on for some rows.
- Sideways scrolling, a ground that stays with the view, masks, `mix-blend-mode` and a `filter` that changes.
- Plates in plates. If a box in a moving box moves by itself, the outer plate is painted again.
- Linux and macOS have sheets, but no plates.
- No test goes the whole way from a page through the browser and the card to the screen. Each part has its own.
