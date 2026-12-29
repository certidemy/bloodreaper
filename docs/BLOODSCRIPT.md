# Bloodscript: JavaScript as machine code

Not built yet. This says what it is to be, and why.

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
- Whoever wants it can turn it off for all sites. Then it is as slow and as safe as before.
- Made-up programs run by both, and have to give the same, as in `forge`. All tests of the engine run a second time with each function compiled at once.

## In steps

1. Numbers: arithmetic, comparisons, loops, `Math`, typed arrays. That is what serumui's background and most effects do.
2. Fields of objects and calls between compiled functions.
3. New objects, closures, `map` and its like, texts.

Each step has to pass all tests, and shows its gain on this table and on real pages, before the next one begins.

## What it won't fix

serumui spends 63 % of each picture in scripts and 37 % on painting. With scripts four times as fast it comes from 7 to about 13 pictures a second. The rest needs layers of a page on the graphics card.
