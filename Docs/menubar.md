# MenuBar Widget (`menubar.lua`)

A lightweight top menu bar widget with dropdown lists for **CraftOS / CC:Tweaked** and **lightOS**.

---

## Installation

Place `menubar.lua` inside your system library folder (for example, `/lib/menubar.lua`) and load it in your application using `dofile` or `require`:

```lua
local menubar = dofile("/lib/menubar.lua")
```

---

## API Reference

### `menubar.create(color, text_color [, y])`
Initializes or resets the menu bar with the specified background and text colors.

* **`color`** *(number, optional)*: Background color of the top bar (defaults to `colors.white`).
* **`text_color`** *(number, optional)*: Text color of the top bar items (defaults to `colors.black`).
* **`y`** *(number, optional)*: Row position on the screen (defaults to `1`).

---

### `menubar.setDropColors(bg, fg, activeBg, activeFg)`
Customizes the colors of dropdown menus and highlighted menu headers.

* **`bg`** *(number, optional)*: Dropdown background color (defaults to `colors.lightGray`).
* **`fg`** *(number, optional)*: Dropdown text color (defaults to `colors.black`).
* **`activeBg`** *(number, optional)*: Background color of an open menu title (defaults to `colors.blue`).
* **`activeFg`** *(number, optional)*: Text color of an open menu title (defaults to `colors.white`).

---

### `menubar.addmenu(menuname, table)`
Adds a top-level menu category to the bar.

* **`menuname`** *(string)*: The label displayed on the menu bar (e.g., `"File"`).
* **`table`** *(table)*: A table object that acts as a container for child commands and separators.
* **Returns**: The initialized menu table.

---

### `menubar.addcommand(commandname, parent_menu, func)`
Adds a clickable command item inside a dropdown menu.

* **`commandname`** *(string)*: The label displayed inside the dropdown list (e.g., `"Save"`).
* **`parent_menu`** *(table)*: The menu table created with `menubar.addmenu`.
* **`func`** *(function)*: The callback function executed when the command is clicked.

---

### `menubar.addseparator(parent_menu)`
Adds a horizontal divider line (`---`) inside a dropdown menu.

* **`parent_menu`** *(table)*: The menu table created with `menubar.addmenu`.

---

### `menubar.draw()`
Renders the top menu bar and any currently open dropdown list. Call this function at the end of your UI render pass so dropdowns appear on top of other screen elements.

---

### `menubar.handleEvent(event, p1, p2, p3)`
Processes mouse click events for opening menus, triggering commands, and closing dropdowns when clicking outside.

* **Parameters**: Raw event arguments returned by `os.pullEvent()`.
* **Returns**: `true` if the event was consumed by the menu bar; `false` otherwise.

---

### `menubar.isOpen()`
Checks whether any dropdown menu is currently expanded.

* **Returns**: `boolean` (`true` if a dropdown is open, `false` if closed).

---

## Complete Example

```lua
local menubar = dofile("/lib/menubar.lua")

local statusText = "Ready"

local function save_text()
    statusText = "File saved!"
end

local function open_file()
    statusText = "Opening file..."
end

local function exit_app()
    term.setBackgroundColor(colors.black)
    term.clear()
    term.setCursorPos(1, 1)
    error("Exited", 0)
end

-- 1. Initialize menu bar
menubar.create(colors.white, colors.black)

-- 2. Create "File" menu and populate items
local file_menu = {}
menubar.addmenu("File", file_menu)
menubar.addcommand("Save", file_menu, save_text)
menubar.addseparator(file_menu)
menubar.addcommand("Open", file_menu, open_file)
menubar.addseparator(file_menu)
menubar.addcommand("Exit", file_menu, exit_app)

-- 3. Create "Help" menu
local help_menu = {}
menubar.addmenu("Help", help_menu)
menubar.addcommand("About", help_menu, function()
    statusText = "LightOS MenuBar v1.0"
end)

-- 4. Main application loop
while true do
    term.setBackgroundColor(colors.cyan)
    term.clear()

    term.setCursorPos(2, 4)
    term.setTextColor(colors.white)
    write("Status: " .. statusText)

    -- Render menu bar last to keep dropdowns visible on top
    menubar.draw()

    local ev = { os.pullEvent() }
    if not menubar.handleEvent(table.unpack(ev)) then
        if ev[1] == "mouse_click" then
            statusText = "Clicked at: " .. ev[3] .. ", " .. ev[4]
        end
    end
end
```

---

## Notes & Compatibility
* **ASCII Only**: Standard CraftOS fonts only render ASCII characters. Keep menu and command labels in English.
* **Screen Edge Protection**: Dropdown menus automatically shift left if placed near the right edge of the terminal to prevent text clipping.
* **Window & Tab Manager Support**: Uses standard `term` calls, making it fully compatible with `window.create` and multi-tab managers like `wm.lua`.
