# Writing ComputerCraft programs in TypeScript

The project in `beta/lightOS-ts` uses TypeScriptToLua (TSTL) to compile
TypeScript to Lua for ComputerCraft and CC:Tweaked.

## Setup

From the project directory, install the locked dependencies:

```sh
npm ci
```

## Write and build

Put the entry point in `src/main.ts`. Additional TypeScript modules can be
imported from `src` and are bundled into the output.

```sh
npm run check
npm run build
```

The compiled ComputerCraft program is written to `dist/main.lua`. Copy that
file to the computer and run it with lightOS's Lua command:

```sh
lua /path/to/main.lua
```

The project includes `cc-tweaked-types`, so ComputerCraft APIs such as `term`,
`colors`, and `os.pullEvent` have TypeScript definitions. `npm run watch`
rebuilds the Lua bundle as source files change.
