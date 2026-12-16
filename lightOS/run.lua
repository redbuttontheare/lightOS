term.setBackgroundColor(colors.white)
term.setTextColor(colors.black)
term.clear()

print("Write Path to program")
write("Path: ")
term.setBackgroundColor(colors.gray)
term.setTextColor(colors.white)
local program = read()

if fs.exists(program) then
    local num = math.random(1, 1000)
    gelaxy_w.createWindow("Executable " .. num, program)
end
