-- DomOS 2.0 startup script
local domlib = require("/domlib")

-- Load and validate the config file
local ok, configFn = pcall(loadfile, "osconfig.lua")
if not ok or not configFn then
    domlib.color("red")
    print("DOM OS CONFIG FILE MISSING OR FAILED TO LOAD")
    os.pullEvent("key")
    error()
end

local ok2, config = pcall(configFn)
if not ok2 or type(config) ~= "table" then
    domlib.color("red")
    print("DOM OS CONFIG FILE IS CORRUPTED OR INVALID")
    os.pullEvent("key")
    error()
end

-- Bootscreen
term.clear()
term.setCursorPos(1, 1)
domlib.resetColor()
local OSversion = config.version
domlib.sPrint("DomOS VERSION " .. OSversion .. " INITIALIZING . . .")
domlib.nl()
-- Peripheral Detection
domlib.sPrint("DETECTING PERIPHERALS . . .")
domlib.nl()
domlib.color("yellow")
domlib.sPrint("DO NOT ADD OR REMOVE ANY PERIPHERALS DURING THIS PROCESS!", domlib.fastRate)
domlib.nl()
domlib.resetColor()
local numPeripherals = 0
local peripherals = {}
for _, name in ipairs(peripheral.getNames()) do
    if peripheral.isPresent(name) then
        local pName = peripheral.getType(name)
        if pName then
            domlib.sPrintUpper(pName .. " DETECTED ON " .. name .. " SIDE.")
            numPeripherals = numPeripherals + 1
            table.insert(peripherals, {
            name = name,
            type = pName,
            })
            domlib.nl()
        end
    end
end
if numPeripherals == 0 then
    domlib.color("red")
    domlib.sPrint("NO PERIPHERALS DETECTED.")
    domlib.resetColor()
    domlib.nl()
end

-- Role Menu

local roles = {
    "SERVER",
    "CLIENT",
}

if config.role ~= "" then
    domlib.sPrintUpper("ROLE SELECTED FROM CONFIG: " .. config.role)
    domlib.nl()
else
domlib.sPrint("COMPUTER ROLE: " .. "\n" .. "[1] " .. roles[1] .. "\n" .. "[2] " .. roles[2])
io.write("SELECT ROLE (1-2): ")
local roleInput = read()
local roleIndex = tonumber(roleInput)
if roleIndex == nil or roleIndex < 1 or roleIndex > #roles then
    domlib.color("red")
    domlib.sPrint("INVALID ROLE SELECTION. REBOOTING . . .")
    sleep(2)
    os.reboot()
end
domlib.sPrintUpper("ROLE SELECTED: " .. roles[roleIndex])
config.role = roles[roleIndex]
domlib.saveConfig(config)
domlib.nl()
domlib.sPrint("CONFIGURATION SAVED.")
domlib.nl()
end

-- Rednet Setup
domlib.sPrint("BEGINNING REDNET SETUP . . .")
local rednetEnabled = false
local modemsOpened = 0
domlib.nl()
for _, entry in pairs(peripherals) do
    if entry.type == "modem" then
        rednet.open(entry.name)
        domlib.sPrintUpper("REDNET OPENED ON " .. entry.name .. " SIDE.")
        modemsOpened = modemsOpened + 1
    end
end
if modemsOpened > 0 then
    domlib.nl()
    domlib.sPrint("REDNET CONNECTION VALIDATED.")
    rednetEnabled = true
    domlib.nl()
else
    domlib.color("red")
    domlib.sPrint("NO MODEM DETECTED. REDNET CONNECTION FAILED.")
    domlib.resetColor()
    rednetEnabled = false
    domlib.nl()
end

-- Monitor Setup
if config.primaryMonitor and config.primaryMonitor ~= "" then
domlib.sPrint("PRIMARY MONITOR DETECTED FROM CONFIG.")
domlib.nl()
elseif config.primaryMonitor == "" then
    domlib.sPrint("BEGINNING MONITOR SETUP . . .")
    domlib.nl()
    local monitorNames = {}
    for _, entry in pairs(peripherals) do
        if entry.type == "monitor" then
            table.insert(monitorNames, entry.name)
        end
    end
    if #monitorNames == 0 then
        domlib.sPrint("NO MONITORS DETECTED. SKIPPING MONITOR SETUP. . .")
        domlib.nl()
    elseif #monitorNames == 1 then
        domlib.sPrintUpper("PRIMARY MONITOR SET TO " .. monitorNames[1] .. " SIDE.")
        config.primaryMonitor = monitorNames[1]
        domlib.saveConfig(config)
        domlib.sPrint("CONFIGURATION SAVED.")
        domlib.nl()
    elseif #monitorNames >= 2 then
        -- Note: CTRL+T here will hard exit - desired behaviour. 
        domlib.sPrint("MULTIPLE MONITORS DETECTED. PLEASE SELECT SIDE FOR PRIMARY MONITOR:")
        domlib.nl()
        for _, mName in ipairs(monitorNames) do
            print("[ " .. string.upper(mName) .. " ]")
        end

        local validMonitor = false
        while not validMonitor do
            io.write("TYPE MONITOR NAME AS SHOWN: ")
            local monitorInputRaw = read()
            local monitorInput = string.lower(monitorInputRaw)

            for _, mName in ipairs(monitorNames) do
                if monitorInput == mName then
                    validMonitor = true
                    config.primaryMonitor = monitorInput
                    domlib.saveConfig(config)
                    domlib.sPrint("CONFIGURATION SAVED.")
                    domlib.nl()
                    break
                end
            end
            if not validMonitor then
                domlib.color("red")
                print("INVALID MONITOR. SELECT MONITOR FROM OPTIONS SHOWN.")
                domlib.resetColor()
            end
        end
    end
end
if config.primaryMonitor and config.primaryMonitor ~= "" then
    local monitor = peripheral.wrap(config.primaryMonitor)
    if monitor then
        monitor.clear()
        monitor.setTextScale(1)
    else
        domlib.color("yellow")
        domlib.sPrint("NO MONITOR FOUND. SOME PROGRAMS MAY NOT FUNCTION CORRECTLY.")
        domlib.resetColor()
        domlib.nl()
    end
end

local env = {
    rednetEnabled = rednetEnabled,
}

local envFile = fs.open("env.dat", "w")
envFile.write(textutils.serialize(env))
envFile.close()

domlib.sPrint("DomOS SUCCESSFULLY CONFIGURED. LAUNCHING DomOS RUNTIME . . .")
domlib.resetColor()
sleep(2)
term.clear()
shell.run("domOSruntime.lua")
