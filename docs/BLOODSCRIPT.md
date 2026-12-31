# Bloodscript: JavaScript as machine code

Steps 1 and 2 below are built in part: loops with numbers, arrays, fields of objects, variables of outer functions, globals, 17 functions of `Math`, comparisons with a text, and calls of plain functions. New objects, new closures and all else about texts still run in the interpreter.

## What we measured (2026-12-29, i7-11700F, milliseconds, less is better)

| Program | Ours, 0.1.9 | V8, interpreter only | V8, simple compiler | V8, compiler that knows types | V8, all of it |
|---|---|---|---|---|---|
| noise (`Math.sin`, `Math.floor`) | 70.6 | 69.8 | 54.0 | 17.1 | 16.9 |
| fields of objects | 29.9 | 31.9 | 25.6 | 1.6 | 1.2 |
| pixels in a typed array | 26.8 | 20.4 | 14.8 | 1.7 | 0.7 |
| calls | 13.9 | 13.1 | 6.2 | 1.5 | 2.1 |
| whole numbers | 135.3 | 129.6 | 83.6 | 29.4 | 29.4 |
| new objects | 29.7 | 14.1 | 9.0 | 2.3 | 1.8 |
| map, filter, reduce | 41.7 | 23.3 | 20.5 | 17.4 | 18.5 |
| texts | 17.1 | 10.7 | 7.6 | 2.5 | 2.4 |
| `Map` | 13.6 | 8.7 | 6.7 | 3.3 | 2.9 |

Our interpreter is about as fast as that of V8, but for new objects, `map` and texts. A simple compiler, which writes the same steps down as machine code, brings 1.3 to 2 times. One that
knows from watching which types come by brings 4 to 20 times. V8's last stage adds little to that here. So we build the second kind, and no other.

## How it works

1. The interpreter counts how often a function or loop runs, and notes for each instruction which types it saw.
2. For what runs often the page sends its instructions and those notes to a **Bloodsmith**, the locked process that makes machine code from WebAssembly today. Pages still can't make code themselves.
3. The code keeps numbers in registers of the processor and asks only once whether something is a number. If something else comes, it writes all back to where the interpreter has it, and that goes on at the same instruction.
4. The registers of a call stay in the interpreter's own row. So one can change between both at every loop and call.

## What keeps it safe

- A page process may still not make or change code. Code goes into memory that is read-only there: `smith.blood`.
- The smith takes nothing on trust: numbers of registers, jumps and instructions are checked before any code is made. Numbers of a page longer than 16 bits never get into the code itself.
- Every access to objects and arrays asks for the bounds in the code, as the interpreter does. No question is left out because a type "must" be right: wrong guesses about that are what most holes in such compilers came from.
- A switch in Settings, under "Speed", turns it off for all sites. A page process is told when it begins (`BLOODSCRIPT=off` in its environment) and then never watches a function nor asks for code. WebAssembly goes on as machine code.
- Code asks for the shapes of objects by their numbers. The collector gives the number of a shape that is gone to another one, so code that asks for such a shape is closed before anything runs again. Code whose shapes are all still there stays.
- All pages of a process share one list of the code that is there, as they share their scripts. Code is only let go when none of them has it. And code only starts while the page whose script it is is the one at work.
- Made-up programs run by both, and have to give the same, as in `forge`. Still to do: all tests of the engine a second time, with each function compiled at once.

## How it is built

- `engine/js/hot.blood` finds what runs often. The interpreter works in slices. A function that is at work at the end of three of them is hot, and then its next 3,000 instructions are watched one by one.
- `engine/wasm/script.blood` turns the instructions and notes into steps of the maker that WebAssembly has too, with questions before each step that took something for granted. `machine_quits.blood` has those questions.
- Each loop that was seen at work is a way in. Where an answer is no, everything goes back into the registers of the interpreter, and it goes on at that very instruction.
- A function has up to four versions, for different kinds of arrays. Each way in is judged by itself: one whose questions are answered with no too often is shut, and
  after the second time the interpreter keeps that loop. A code is closed once all its ways in are shut, and then the function is watched again, six times at most. A code that only the collector closed doesn't count.
- A field is read from its slot after asking for the shape of the object. An instruction can know two shapes. When the engine forgets a shape, all code that asks for it is void, and only that.
- A method of a class is in a prototype. Its slot there is looked up when the code starts, as with globals, and the code asks for the shape of the object only. That is enough: `Vm.epoch` changes with every
  prototype, and what an instruction knew before that no longer counts. The Bloodsmith learns the place of the instruction, never the number of its site, since the collector gives those out anew.
  An instruction knows one such shape, not two. Methods called `name`, `length` or `prototype`, and getters are left to the interpreter.
- Variables of outer functions, globals and arrays are looked up once, when the machine code starts. That stays right, since nothing is made, moved or thrown away while it runs.
- `Math.abs`, `ceil`, `floor`, `imul`, `max`, `min`, `round`, `sqrt` and `trunc` become a few instructions, after asking whether the page still has the original there.
- `Math.atan2`, `cos`, `exp`, `hypot`, `log`, `pow`, `sin` and `tan` are the only calls that machine code makes. It calls the very functions that the interpreter uses (`js.real_math`), so both say
  the same to the last bit. Their addresses are in the table that `anvil` fills in before each start. The smith never learns them, and the code can choose among these eight only. They get two numbers
  and give one, and can neither see nor change anything else.
- `if (x)`, `!x`, `x ? y : z`, `&&`, `||` and `x == null` take whatever comes, but for a bigint. A text counts as true by its length, whose place `anvil` measures. The only object that counts as false is
  `document.all`. A page that ever asked for it gets no code with such questions, so the code needn't look for it: `Hot.no_truth`. The same holds if the place of the length can't be told for sure.
- `x === "text"` compares the numbers of their names, which the engine gives to short texts. Whoever has none yet gets one when machine code had to end because of that. `anvil` measures where a text
  has it, as with objects. If it can't tell for sure, all such comparisons are left to the interpreter.
- `x[name]` with a text asks the table in which the interpreter keeps where a shape has a key (`js.Vm.lookups`). Only properties of the object itself are found there in machine code. Inherited ones,
  missing ones, getters, names that aren't in the table, and objects that have more than their shape tells, such as arrays, proxies and `dataset`, are left to the interpreter. `anvil` measures where a
  cell has the flag for those. The table has 4,096 places, and one answer in each: a loop over 800 names is still five times faster, one over 1,500 isn't faster at all.
- An ordinary array is lent like a typed one, and any other one may take its place later: `rows[i][k]`. The code asks the cell whether it is one, and gets the address and the length from there
  (`Maker.lend_list`). `anvil` measures where a cell has them, with two arrays that have nothing else in common. If it can't tell for sure, only the array from the start counts. Elements that aren't
  there, and arrays that are frozen or that others inherit from, are left to the interpreter.
- `for in` takes its names from the list that the interpreter keeps for each shape. `js.Vm.named` has it, and the epoch then. As long as that is the same, no
  prototype shows a name. Before each name the code asks whether the object still has the shape of that list (`Op.NamesLeft`).
- `hasOwnProperty` looks a name up like `x[name]` does, and only answers whether there is a slot (`Op.HasOwn`). It uses no loan: the code asks the cell of the function for its `js.Quick`
  (`Op.QuitUnlessQuick`). `has.call(o, k)` asks two cells, that of `call` and that of `has`.
- `x[name] = v` with a text looks the name up in the same way (`Op.NamedPut`). `js.Lookup.flags` tells whether a script may write there, and the collector is told about each write.
- There are no calls of the page's functions in machine code. The steps of the called function are copied in where the call stands, up to six deep and 12,000 words in all. The code asks whether it still is the same function.
  The registers of the called function lie where a call would have put them. So if the code ends in the middle of it, `js.Vm.step_in` writes down the calls that would be there, and the interpreter goes on.
  All that a call gives counts as wanted, even if the copied function ignores it: if another one is there, the interpreter makes the call.
  Functions that call themselves, catch errors, are `async` or generators aren't copied in.
- The Bloodsmith gets the words, and where the copied functions begin and end. Which functions of the page these are, stays with the page.
- Writing to a field tells the garbage collector, as `js.Kept.note` does.
- `anvil/anvil.blood` measures where a cell of an object has its shape and its first slot. If it can't tell for sure, no code that asks for shapes runs.

## How it is tested

- `forge scripts FROM TO` makes up programs and runs each with and without machine code. Both must say the same. It counts how many had machine code, and how often that ran, since a comparison proves nothing if none did.
- `forge page FILE 2` says at which kinds of instructions machine code had to end, and how often. That is the list of what to build next.
- Pages in the real browser, with its locked processes, must say the same as in the version before.

## In steps

1. Numbers: arithmetic, comparisons, loops, `Math`, typed arrays. That is what serumui's background and most effects do.
2. Fields of objects and calls between compiled functions.
3. New objects, closures, `map` and its like, texts.

Each step has to pass all tests, and shows its gain on this table and on real pages, before the next one begins.

## What it won't fix

serumui spends 63 % of each picture in scripts and 37 % on painting. With scripts four times as fast it comes from 7 to about 13 pictures a second. The rest needs layers of a page on the graphics card.
