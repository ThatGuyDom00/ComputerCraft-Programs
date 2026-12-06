-- DomOS 2.0 startup script

-- Utility functions
local function sPrint(text, rate)
    local defaultRate = 10 -- Default rate of printing (characters per second)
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
sPrint("DomOS VERSION " .. config.version .. " INITIALIZING . . .")
nl()
-- Peripheral Detection
sPrint("DETECTING PERIPHERALS . . .")
nl()
color("yellow")
sPrint("DO NOT ADD OR REMOVE ANY PERIPHERALS DURING THIS PROCESS!", 20)
nl()
resetColor()
local numPeripherals = 0
local peripherals = {}
for _, name in ipairs(peripheral.getNames()) do
    if peripheral.isPresent(name) then
        local pName = peripheral.getType(name)
        if pName then
            sPrint(string.upper(pName .. " DETECTED ON " .. name .. " SIDE."))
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
    sPrint(string.upper("ROLE SELECTED FROM CONFIG: " .. config.role))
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
sPrint(string.upper("ROLE SELECTED: " .. roles[roleIndex]))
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
nl()
local modemsOpened = 0
for _, entry in pairs(peripherals) do
    if entry.type == "modem" then
        rednet.open(entry.name)
        sPrint(string.upper("REDNET OPENED ON " .. entry.name .. " SIDE."))
        modemsOpened = modemsOpened + 1
    end
end

if modemsOpened > 0 then
    sPrint("REDNET CONNECTION VALIDATED.")
    nl()
else
    color("red")
    sPrint("NO MODEM DETECTED. REDNET CONNECTION FAILED.")
    resetColor()
    nl()
end