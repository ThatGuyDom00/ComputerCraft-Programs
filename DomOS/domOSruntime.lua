-- DomOS Runtime Enviroment
local configFn = loadfile("osconfig.lua")
local success, config = pcall(function() return loadfile("osconfig.lua")() end)
if not success or type(config) ~= "table" then
    config = { version = "UNKNOWN", role = "UNKNOWN" }
end
local env = {}
if fs.exists("env.dat") then
    local envFile = fs.open("env.dat", "r")
    local envData = envFile.readAll()
    envFile.close()

    local success, loadedEnv = pcall(textutils.unserialize, envData)
    if success and loadedEnv then
        env = loadedEnv
    end
end
local function getTarget()
    local monitorName = config.primaryMonitor
    
    if monitorName then
        local monitor = peripheral.wrap(monitorName)
        if monitor then
            local w, h = monitor.getSize()
            return monitor, w, h
        end
    end
    local w, h = term.getSize()
    return term, w, h
end

local function drawHeader(target, w)
    target.setCursorPos(1, 1)
    target.clearLine()
    target.setBackgroundColor(colors.black)
    target.setTextColor(colors.green)
    target.write("DomOS v." .. config.version .. " | TERMINAL: " .. config.role)
    target.setCursorPos(1, 2)
    target.write(string.rep("-", w))
end

local function drawFooter(target, w, h)
    target.setCursorPos(1, h)
    target.clearLine()
    target.setBackgroundColor(colors.green)
    target.setTextColor(colors.black)
    target.write("[CTRL+R] REBOOT | [CTRL+T] SHUTDOWN ")
    target.setBackgroundColor(colors.black)
    target.setTextColor(colors.green)
end

local function clearConsole(target, h)
    for y = 3, h - 1 do
        target.setCursorPos(1, y)
        target.clearLine()
    end
    target.setCursorPos(1, 3)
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
                                                                                                              
                                                                                                    
"Destroying CPU Architecture since 1997(c)"   

]]
local lines = {}
for line in string.gmatch(splashArt, "[^\n]+") do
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
    elseif input ~= "" then
        clearConsole(target, h)
        
        local program = shell.resolveProgram(input)
        if not program then
            target.setTextColor(colors.yellow)
            target.write("WARNING: COMMAND '" .. input .. "' not found.\n")
            target.setTextColor(colors.green)
            target.setCursorPos(1, 4)
            target.write("[PRESS ANY KEY TO RETURN TO DomOS]")
            os.pullEvent("key")
        else

            if target ~= term then
                term.redirect(target)
            end

            local cmdSuccess, err = pcall(shell.run, input)

            term.redirect(term.native())

            if not cmdSuccess then
                target.setTextColor(colors.red)
                target.write("ERROR: " .. tostring(err))
                target.setTextColor(colors.green)
            end
            target.write("\n[PRESS ANY KEY TO RETURN TO DomOS]")
            os.pullEvent("key")
        end
    end
end