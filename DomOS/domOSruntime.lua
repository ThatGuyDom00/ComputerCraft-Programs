-- DomOS Runtime Enviroment

local domlib = require("/domlib")
local env = domlib.loadEnv()
local config = domlib.loadConfig()

local function drawHeader(target, w)
    target.setCursorPos(1, 1)
    target.clearLine()
    domlib.bgColor(target)
    domlib.tColor(target, "green")
    local rednetStatus = "[OFF]"
        if env and env.rednetEnabled then
            rednetStatus = "[ON]"
        end
    local headerNet = ("[NET] - %s"):format(rednetStatus)
    local header = ("DomOS v.%s | TERMINAL: %s"):format(config.version or "?", config.role or "?")
    local maxHeaderWidth = w - #headerNet - 1
    target.write(header:sub(1, maxHeaderWidth))
    local netX = w - #headerNet + 1
    target.setCursorPos(netX, 1)
    if rednetStatus == "[OFF]" then
        domlib.tColor(target, "red")
    end
    target.write(headerNet)
    domlib.tColor(target, "green")
    target.setCursorPos(1, 2)
    target.write(string.rep("-", w))
end

local function drawFooter(target, w, h)
    target.setCursorPos(1, h)
    target.clearLine()
    domlib.bgColor(target, "green")
    domlib.tColor(target, "black")
    target.write("[CTRL+R] REBOOT | [CTRL+T] SHELL ")
    domlib.bgColor(target, "black")
    domlib.tColor(target, "green")
end

local target, w, h = domlib.getTarget(config.primaryMonitor)
target.clear()
domlib.bgColor(target, "black")
domlib.tColor(target, "green")

local splashArt = [[
                                                                                                    
  ____                   ___  ____  
 |  _ \  ___  _ __ ___  / _ \/ ___| 
 | | | |/ _ \| '_ ` _ \| | | \___ \ 
 | |_| | (_) | | | | | | |_| |___) |
 |____/ \___/|_| |_| |_|\___/|____/ 
                                                                                                              
                                                                                                    
"Destroying CPU Architecture since 1997(r)"   

]]
local lines = {}
for line in (splashArt .. "\n"):gmatch("(.-)\n") do
    table.insert(lines, line)
end

local startY = math.floor(h / 2) - math.floor(#lines / 2)

for i, line in ipairs(lines) do
    local startX = math.floor((w - #line) / 2) + 1
    target.setCursorPos(startX, startY + (i - 1))
    target.write(line)
end

target.setCursorPos(1, h - 3)
target.write("DomOS IS INITALIZING. PLEASE WAIT.")
target.setCursorPos(1, h - 2)
target.clearLine()
target.write("[")
target.write(string.rep(" ", w - 4))
target.write("]")
target.setCursorPos(2, h - 2)
for i = 1, w - 4 do
    target.write("#")
    sleep(0.05)
end
sleep(2)

while true do
    target, w, h = domlib.getTarget(config.primaryMonitor)
    target.clear()
    drawHeader(target, w)
    drawFooter(target, w, h)
    target.setCursorPos(1, 3)
    target.write("DomOS> ")
    local input = read()
    
    if input == "reboot" then
        os.reboot()
    elseif input == "shutdown" then
        os.shutdown()
    elseif input == "clear" then
        target.clear()
    elseif input ~= "" then
        local consoleWin = window.create(target, 1, 3, w, h - 3)
        term.redirect(consoleWin)

        local cmdSuccess, err = pcall(shell.run, input)
        if not cmdSuccess then
            domlib.color("red")
            print("ERROR: " .. tostring(err))
            domlib.color("green")
        end

        print("\n[PRESS ANY KEY TO RETURN TO DomOS]")
        os.pullEvent("key")

        term.redirect(term.native())
    end
end