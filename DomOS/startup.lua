-- DomOS 2.0 startup script

-- Utility functions
local function sPrint(text, rate)
    local defaultRate = 20 -- Default rate of printing (characters per second)
    if not rate then
        rate = defaultRate
    end
    textutils.slowPrint(text, rate)
end

local function color(name)
    name = name or "green"
    term.setTextColor(colors[name])
end

local function resetColor()
    term.setTextColor(colors.green)
end

local function nl()
    sPrint("\n")
end

local function sPrintUpper(text, rate)
    sPrint(string.upper(text), rate)
end

-- Load and validate the config file
local ok, configFn = pcall(loadfile, "osconfig.lua")
if not ok or not configFn then
    color("red")
    print("DOM OS CONFIG FILE MISSING OR FAILED TO LOAD")
    os.pullEvent("key")
    error()
end

local ok2, config = pcall(configFn)
if not ok2 or type(config) ~= "table" then
    color("red")
    print("DOM OS CONFIG FILE IS CORRUPTED OR INVALID")
    os.pullEvent("key")
    error()
end

-- Bootscreen
term.clear()
term.setCursorPos(1, 1)
resetColor()
local OSversion = config.version
sPrint("DomOS VERSION " .. OSversion .. " INITIALIZING . . .")
nl()
-- Peripheral Detection
sPrint("DETECTING PERIPHERALS . . .")
nl()
color("yellow")
sPrint("DO NOT ADD OR REMOVE ANY PERIPHERALS DURING THIS PROCESS!", 30)
nl()
resetColor()
local numPeripherals = 0
local peripherals = {}
for _, name in ipairs(peripheral.getNames()) do
    if peripheral.isPresent(name) then
        local pName = peripheral.getType(name)
        if pName then
            sPrintUpper(pName .. " DETECTED ON " .. name .. " SIDE.")
            numPeripherals = numPeripherals + 1
            table.insert(peripherals, {
            name = name,
            type = pName,
            })
            nl()
        end
    end
end
if numPeripherals == 0 then
    color("red")
    sPrint("NO PERIPHERALS DETECTED.")
    resetColor()
    nl()
end

-- Role Menu

local roles = {
    "SERVER",
    "CLIENT",
}

if config.role ~= "" then
    sPrintUpper("ROLE SELECTED FROM CONFIG: " .. config.role)
    nl()
else
sPrint("COMPUTER ROLE: " .. "\n" .. "[1] " .. roles[1] .. "\n" .. "[2] " .. roles[2])
io.write("SELECT ROLE (1-2): ")
local roleInput = read()
local roleIndex = tonumber(roleInput)
if roleIndex == nil or roleIndex < 1 or roleIndex > #roles then
    color("red")
    sPrint("INVALID ROLE SELECTION. REBOOTING . . .")
    sleep(2)
    os.reboot()
end
sPrintUpper("ROLE SELECTED: " .. roles[roleIndex])
local file = fs.open("osconfig.lua", "w")
config.role = roles[roleIndex]
file.writeLine("-- DomOS config file\n\nreturn " .. textutils.serialize(config))
file.close()
nl()
sPrint("CONFIGURATION SAVED.")
nl()
end

-- Rednet Setup
sPrint("BEGINNING REDNET SETUP . . .")
local rednetEnabled = false
local modemsOpened = 0
nl()
for _, entry in pairs(peripherals) do
    if entry.type == "modem" then
        rednet.open(entry.name)
        sPrintUpper("REDNET OPENED ON " .. entry.name .. " SIDE.")
        modemsOpened = modemsOpened + 1
    end
end
if modemsOpened > 0 then
    sPrint("REDNET CONNECTION VALIDATED.")
    rednetEnabled = true
    nl()
else
    color("red")
    sPrint("NO MODEM DETECTED. REDNET CONNECTION FAILED.")
    resetColor()
    rednetEnabled = false
    nl()
end

-- Monitor Setup
if config.primaryMonitor ~= "" then
sPrint("PRIMARY MONITOR DETECTED FROM CONFIG.")
nl()
elseif config.primaryMonitor == "" then
    sPrint("BEGINNING MONITOR SETUP . . .")
    nl()
    local monitorNames = {}
    for _, entry in pairs(peripherals) do
        if entry.type == "monitor" then
            table.insert(monitorNames, entry.name)
        end
    end
    if #monitorNames == 0 then
        sPrint("NO MONITORS DETECTED. SKIPPING MONITOR SETUP. . .")
        nl()
    elseif #monitorNames == 1 then
        sPrintUpper("PRIMARY MONITOR SET TO " .. monitorNames[1] .. " SIDE.")
        local file = fs.open("osconfig.lua", "w")
        config.primaryMonitor = monitorNames[1]
        file.writeLine("-- DomOS config file\n\nreturn " .. textutils.serialize(config))
        file.close()
        sPrint("CONFIGURATION SAVED.")
        nl()
    elseif #monitorNames >= 2 then
        sPrint("MULTIPLE MONITORS DETECTED. PLEASE SELECT SIDE FOR PRIMARY MONITOR:")
        nl()
        for i, mName in ipairs(monitorNames) do
            print("[" .. i .. "] " .. string.upper(mName))
        end

        local validMonitor = false
        while not validMonitor do
            io.write("TYPE MONITOR NAME AS SHOWN: ")
            local monitorInputRaw = read()
            local monitorInput = string.lower(monitorInputRaw)

            for i, mName in ipairs(monitorNames) do
                if monitorInput == mName then
                    validMonitor = true
                    local file = fs.open("osconfig.lua", "w")
                    config.primaryMonitor = monitorInput
                    file.writeLine("-- DomOS config file\n\nreturn " .. textutils.serialize(config))
                    file.close()
                    sPrint("CONFIGURATION SAVED.")
                    nl()
                    break
                end
            end
            if not validMonitor then
                color("red")
                print("INVALID MONITOR. SELECT MONITOR FROM OPTIONS SHOWN.")
                resetColor()
            end
        end
    end
end
if config.primaryMonitor then
    local monitor = peripheral.wrap(config.primaryMonitor)
    if monitor then
        monitor.clear()
        monitor.setTextScale(0.5)
    else
        color("yellow")
        sPrint("NO MONITOR FOUND. SOME PROGRAMS MAY NOT FUNCTION CORRECTLY.")
        resetColor()
        nl()
    end
end

local env = {
    peripherals = peripherals,
    rednetEnabled = rednetEnabled,
}

local envFile = fs.open("env.dat", "w")
envFile.write(textutils.serialize(env))
envFile.close()

sPrint("DomOS SUCCESSFULLY CONFIGURED. LAUNCHING DomOS RUNTIME . . .")
resetColor()
sleep(2)
term.clear()
shell.run("domOSruntime.lua")
