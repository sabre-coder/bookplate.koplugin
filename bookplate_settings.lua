-- Only two native settings change. Keep the first pair across successive picks.
local MODE = "screensaver_type"
local FILE = "screensaver_document_cover"
local BACKUP = "sabre_bookplate_v1"
local CUSTOM = "document_cover"

local Settings = {}

local function valid(value)
    return value == nil or value == false or type(value) == "string"
end

local function same(setting, before)
    if before.fields then
        local saved, copy = before.saved, before.fields
        if saved.mode ~= copy.mode or saved.file ~= copy.file
                or saved.active ~= copy.active or saved.version ~= copy.version then
            return false
        end
    end
    return setting:readSetting(MODE) == before.mode
        and setting:readSetting(FILE) == before.file
        and setting:readSetting(BACKUP) == before.saved
end

local function put(setting, key, value)
    if value == nil then
        setting:delSetting(key)
    else
        setting:saveSetting(key, value)
    end
end

function Settings.snapshot(setting)
    local mode, file = setting:readSetting(MODE), setting:readSetting(FILE)
    local saved = setting:readSetting(BACKUP)
    local state = { mode = mode, file = file, saved = saved }
    if type(saved) == "table" then
        state.fields = { version = saved.version, active = saved.active, mode = saved.mode, file = saved.file }
    end
    if not valid(mode) or not valid(file) then
        state.error = "unsupported"
    elseif saved ~= nil then
        if type(saved) ~= "table" or saved.version ~= 1
                or type(saved.active) ~= "string" or saved.active == ""
                or not valid(saved.mode) or not valid(saved.file) then
            state.error = "invalid"
        elseif mode ~= CUSTOM or file ~= saved.active then
            state.error = "external"
        else
            state.original = state.fields
        end
    end
    return state
end

local function unchanged(setting, before)
    return not before.error and same(setting, before)
end

function Settings.apply(setting, before, path)
    if type(path) ~= "string" or path == "" or not unchanged(setting, before) then
        return false
    end
    if before.mode == CUSTOM and before.file == path then return true end
    local original = before.original or before
    setting:saveSetting(BACKUP, {
        version = 1, active = path, mode = original.mode, file = original.file,
    })
    setting:saveSetting(FILE, path)
    setting:saveSetting(MODE, CUSTOM)
    return true
end

function Settings.restore(setting, before)
    if not before.original or not unchanged(setting, before) then return false end
    put(setting, FILE, before.original.file)
    put(setting, MODE, before.original.mode)
    setting:delSetting(BACKUP)
    return true
end

function Settings.forget(setting, before)
    if not before.error or before.saved == nil or not same(setting, before) then
        return false
    end
    local now = Settings.snapshot(setting)
    if now.error ~= before.error then return false end
    setting:delSetting(BACKUP)
    return true
end

return Settings
