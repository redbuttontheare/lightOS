// Copyright (C) 2026 redbuttontheare@gmail.com

import { greet } from "./lib/greeting";

const [width, height] = term.getSize();

term.setBackgroundColor(colors.black);
term.setTextColor(colors.white);
term.clear();
term.setCursorPos(1, 1);

print(greet("ComputerCraft"));
print(`Terminal size: ${width}x${height}`);
print("This program was written in TypeScript.");
print("Press any key to exit.");

os.pullEvent("key");