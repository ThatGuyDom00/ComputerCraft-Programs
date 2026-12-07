-- Library for DomOS functions
local domlib = {}

-- const declarations

local defaultRate = 20 -- default rate of text speed: characters per second.
local fastRate = 30 -- see above, but for faster typing.

-- functions

local function sPrint(text, rate)
    if not rate then
        rate = defaultRate
    end
    textutils.slowPrint(text, rate)
end

local function color(name)
    name = name or "green"
    term.setTextColor(colors[name])
end

local function tColor(target, name)
    name = name or "green"
    target.setTextColor(colors[name])
end

local function bgColor(target, name)
    name = name or "black"
    target.setBackgroundColor(colors[name])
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

local function saveConfig(cfg)
    local file = fs.open("osconfig.lua", "w")
    file.writeLine("-- DomOS config file")
    file.writeLine("")
    file.writeLine("return " .. textutils.serialize(cfg))
    file.close()
end

local function getTarget(monitorName)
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

local function loadEnv()
    local env = {}
    if fs.exists("env.dat") then
        local envFile = fs.open("env.dat", "r")
        local envData = envFile.readAll()
        envFile.close()

        local envSuccess, loadedEnv = pcall(textutils.unserialize, envData)
        if envSuccess and loadedEnv then
            return loadedEnv
        end
    end
    return env
end

local function loadConfig()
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
    return config
end

-- return
domlib.tColor = tColor
domlib.bgColor = bgColor
domlib.getTarget = getTarget
domlib.sPrint = sPrint
domlib.color = color
domlib.resetColor = resetColor
domlib.nl = nl
domlib.sPrintUpper = sPrintUpper
domlib.saveConfig = saveConfig
domlib.loadEnv = loadEnv
domlib.loadConfig = loadConfig
domlib.fastRate = fastRate
domlib.defaultRate = defaultRate

return domlib