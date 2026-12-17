-- Run with Lua 5.1 from the repository root. All reader controls are stand-ins.
-- Use an optional argument to run against an extracted release instead.
local root = arg[1] or "."
package.path = root .. "/?.lua;" .. package.path
local mode, cover, backup = "screensaver_type", "screensaver_document_cover", "sabre_bookplate_v1"
local lamp = root .. "/prints/lamp.png"
local personal = "/My screens/Été 2.PNG"
local rawOpen = io.open
local files, data, writes, screens
local count = 0

local function eq(a, b)
    if a ~= b then error("expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end
local function test(title, f)
    files = { [personal] = { source = lamp } }
    data = { screensaver_show_message = true, screensaver_dir = "/other" }
    writes, screens = {}, {}
    f()
    eq(data.screensaver_dir, "/other")
    eq(data.screensaver_show_message, true)
    count = count + 1
    print("ok " .. count .. " - " .. title)
end

G_reader_settings = {
    readSetting = function(_, k) return data[k] end,
    saveSetting = function(_, k, v)
        assert(k == mode or k == cover or k == backup)
        writes[#writes + 1] = k
        data[k] = v
    end,
    delSetting = function(self, k) self:saveSetting(k, nil) end,
}

-- Map virtual file names to the actual bundled art. Never write to disk.
io.open = function(path, flags)
    eq(flags, "rb")
    local record = files[path] or {}
    if record.missing or record.unreadable then return nil end
    if record.header then
        return { read = function() return record.header end, close = function() end }
    end
    return rawOpen(record.source or path, flags)
end
package.loaded["libs/libkoreader-lfs"] = {
    attributes = function(path, name)
        local record = files[path] or {}
        if record.missing then return nil end
        if name == "mode" then return record.mode or "file" end
        eq(name, "size")
        if record.size then return record.size end
        local f = rawOpen(record.source or path, "rb")
        if not f then return nil end
        local size = f:seek("end")
        f:close()
        return size
    end,
}
package.loaded["gettext"] = function(s) return s end
package.loaded["document/documentregistry"] = {
    isImageFile = function(_, name) return name:lower():match("%.png$") ~= nil end,
}
package.loaded["ffi/util"] = {
    basename = function(name) return name:match("([^/]+)$") end,
    realpath = function(path) return path end,
}
package.loaded["apps/filemanager/filemanagerutil"] = {
    getHomeFolder = function() return "/My screens" end,
}
package.loaded["ui/widget/container/widgetcontainer"] = { extend = function(_, obj) return obj end }
package.loaded["ui/uimanager"] = {
    show = function(_, obj) screens[#screens + 1] = obj end,
    close = function(_, obj) eq(table.remove(screens), obj) end,
}
for _, kind in ipairs({ "infomessage", "confirmbox", "buttondialog", "pathchooser", "imageviewer" }) do
    local widget = kind
    package.loaded["ui/widget/" .. widget] = { new = function(_, options)
        options.kind = widget
        return options
    end }
end

local function start()
    local plugin = dofile(root .. "/main.lua")
    eq(plugin.is_doc_only, false)
    plugin.path = root
    local registered
    plugin.ui = { menu = { registerToMainMenu = function(_, p) registered = p end } }
    plugin:init()
    eq(registered, plugin)
    local menu = {}
    plugin:addToMainMenu(menu)
    local entry = menu.bookplate_screens
    eq(entry.sorting_hint, "more_tools")
    return function(i)
        entry.sub_item_table[i].callback()
        return screens[#screens]
    end
end
local function expect(kind)
    local top = assert(screens[#screens])
    eq(top.kind, kind)
    return top
end
local function button(i)
    expect("buttondialog").buttons[i][1].callback()
end
local function accept(label)
    local c = expect("confirmbox")
    eq(c.ok_text, label)
    table.remove(screens)
    c.ok_callback()
    return expect("infomessage").text
end
local function set(i)
    start()(i)
    button(2)
    assert(accept("Use image"):find("Sleep screen set", 1, true))
    eq(data[mode], "document_cover")
end

test("metadata and registration leave the reader alone", function()
    eq(dofile(root .. "/_meta.lua").fullname, "Bookplate")
    local item = start()(6)
    eq(item.kind, "infomessage")
    eq(#writes, 0)
end)
test("each print previews the right file and returns to its own buttons", function()
    local show = start()
    for i, name in ipairs({ "lamp", "folio", "ridge" }) do
        local dialog = show(i)
        button(1)
        eq(expect("imageviewer").file, root .. "/prints/" .. name .. ".png")
        table.remove(screens)
        eq(expect("buttondialog"), dialog)
        button(3)
        eq(#screens, 0)
    end
    eq(#writes, 0)
end)
test("cancelling the final confirmation leaves no backup", function()
    start()(1)
    button(2)
    eq(expect("confirmbox").ok_text, "Use image")
    table.remove(screens)
    eq(#writes, 0)
end)
test("several switches and a new instance keep the first choice", function()
    data[mode], data[cover] = "random_image", "/Other/paper.pdf"
    set(1)
    eq(data[cover], lamp)
    set(2)
    set(3)
    eq(data[cover], root .. "/prints/ridge.png")
    start()(5)
    accept("Restore")
    eq(data[mode], "random_image")
    eq(data[cover], "/Other/paper.pdf")
    eq(data[backup], nil)
end)
test("unset values restore to absent settings", function()
    set(1)
    start()(5)
    accept("Restore")
    eq(data[mode], nil)
    eq(data[cover], nil)
    eq(data[backup], nil)
end)
test("false differs from an absent setting", function()
    data[mode], data[cover] = false, false
    set(2)
    set(1)
    start()(5)
    accept("Restore")
    eq(data[mode], false)
    eq(data[cover], false)
end)
test("an existing choice and an empty restore do nothing", function()
    data[mode], data[cover] = "document_cover", lamp
    local show = start()
    show(1)
    button(2)
    expect("infomessage")
    eq(show(5).kind, "infomessage")
    eq(#writes, 0)
end)
test("the chooser accepts a local PNG with spaces, accents and capitals", function()
    local chooser = start()(4)
    eq(chooser.kind, "pathchooser")
    eq(chooser.path, "/My screens")
    eq(chooser.select_directory, false)
    eq(chooser.select_file, true)
    for _, name in ipairs({ "draft.jpg", "a.png.exe", "._mirror.png", "a\nb.png", "no" }) do
        eq(chooser.file_filter(name), false)
    end
    eq(chooser.file_filter(personal), true)
    chooser.onConfirm(personal)
    eq(expect("buttondialog").title, "Été 2.PNG")
    button(2)
    eq(#writes, 0)
    accept("Use image")
    eq(data[cover], personal)
end)
test("an image removed during confirmation is left alone", function()
    start()(1)
    button(2)
    files[lamp] = { missing = true }
    assert(accept("Use image"):match("Cannot use"))
    eq(#writes, 0)
end)
test("reject unexpected file types, invalid headers and oversized PNGs", function()
    local PNG = require("bookplate_png")
    local prefix = "\137PNG\r\n\26\n\0\0\0\13IHDR"
    for _, record in ipairs({
        { missing = true }, { mode = "directory" }, { size = 0 }, { size = 8388609 },
        { size = 100, unreadable = true }, { size = 100, header = "PNG" },
        { size = 100, header = ("X"):rep(24) },
        { size = 100, header = prefix .. ("\0"):rep(8) },
        { size = 100, header = prefix .. "\0\0\16\1\0\0\0\1" },
        { size = 100, header = prefix .. "\0\0\16\0\0\0\16\0" },
    }) do
        files[personal] = record
        eq(PNG.check(personal), false)
    end
    eq(#writes, 0)
end)
test("changing the mode during confirmation blocks replacement", function()
    start()(2)
    button(2)
    data[mode] = "message"
    assert(accept("Use image"):find("changed"))
    eq(#writes, 0)
end)
test("a different cover blocks restore until explicit review", function()
    set(1)
    local n = #writes
    data[cover] = "/new file.pdf"
    local show = start()
    eq(show(5).ok_text, "Forget backup")
    table.remove(screens)
    eq(#writes, n)
    show(2)
    button(2)
    accept("Forget backup")
    eq(#writes, n + 1)
    eq(data[backup], nil)
    eq(data[cover], "/new file.pdf")
    eq(data[mode], "document_cover")
end)
test("a different mode during restore keeps the active backup", function()
    set(3)
    local old = data[backup]
    start()(5)
    data[mode] = "message"
    assert(accept("Restore"):find("changed"))
    eq(data[mode], "message")
    eq(data[backup], old)
end)
test("a backup altered during confirmation blocks restore", function()
    set(1)
    start()(5)
    data[backup].file = "/changed"
    assert(accept("Restore"):find("changed"))
    eq(data[cover], lamp)
end)
test("damaged or unsupported settings are never applied silently", function()
    data[backup] = { version = 9, active = lamp }
    start()(5)
    eq(#writes, 0)
    accept("Forget backup")
    eq(data[backup], nil)
    data[mode] = {}
    start()(1)
    button(2)
    expect("infomessage")
    eq(#writes, 1)
end)
test("warn if the original document has disappeared", function()
    data[mode], data[cover] = "document_cover", "/gone"
    files["/gone"] = { missing = true }
    set(2)
    assert(start()(5).text:match("missing"))
    accept("Restore")
    eq(data[cover], "/gone")
end)
test("review cannot discard an updated backup", function()
    set(1)
    data[mode] = "cover"
    start()(5)
    local replacement = { version = 1, active = "something else" }
    data[backup] = replacement
    assert(accept("Forget backup"):find("changed"))
    eq(data[backup], replacement)
    start()(5)
    replacement.file = "/changed"
    assert(accept("Forget backup"):find("changed"))
    eq(data[backup], replacement)
end)
print(count .. " tests passed")
