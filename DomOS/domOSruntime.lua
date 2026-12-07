-- DomOS Runtime Enviroment
local success, config = pcall(function() return loadfile("osconfig.lua")() end)
if not success or type(config) ~= "table" then
    term.setTextColor(colors.red)
    print("WARNING: DomOS CONFIG UNVERIFIED. PLEASE CHECK ~/osconfig.lua")
    print("PRESS ANY KEY TO CONTINUE STARTUP")
    os.pullEvent("key")
    config = {
        version = "UNKNOWN",
        role = "UNKNOWN",
        primaryMonitor = "",
    }
    term.setTextColor(colors.green)
end
local env = {}
if fs.exists("env.dat") then
    local envFile = fs.open("env.dat", "r")
    local envData = envFile.readAll()
    envFile.close()

    local envSuccess, loadedEnv = pcall(textutils.unserialize, envData)
    if envSuccess and loadedEnv then
        env = loadedEnv
    end
end
local function getTarget()
    local monitorName = config.primaryMonitor
    
    if monitorName and monitorName ~= "" then
        local monitor = peripheral.wrap(monitorName)
        if monitor then
            local w, h = monitor.getSize()
            return monitor, w, h
        end
    end
    local w, h = term.getSize()
    return term.current(), w, h
end

local function drawHeader(target, w)
    target.setCursorPos(1, 1)
    target.clearLine()
    target.setBackgroundColor(colors.black)
    target.setTextColor(colors.green)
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
        target.setTextColor(colors.red)
    end
    target.write(headerNet)
    target.setTextColor(colors.green)
    target.setCursorPos(1, 2)
    target.write(string.rep("-", w))
end

local function drawFooter(target, w, h)
    target.setCursorPos(1, h)
    target.clearLine()
    target.setBackgroundColor(colors.green)
    target.setTextColor(colors.black)
    target.write("[CTRL+R] REBOOT | [CTRL+T] SHELL ")
    target.setBackgroundColor(colors.black)
    target.setTextColor(colors.green)
end

local target, w, h = getTarget()
target.clear()
target.setBackgroundColor(colors.black)
target.setTextColor(colors.green)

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
    target, w, h = getTarget()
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
            term.setTextColor(colors.red)
            print("ERROR: " .. tostring(err))
            term.setTextColor(colors.green)
        end

        print("\n[PRESS ANY KEY TO RETURN TO DomOS]")
        os.pullEvent("key")

        term.redirect(term.native())
    end
end