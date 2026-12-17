local WidgetContainer = require("ui/widget/container/widgetcontainer")
local UIManager = require("ui/uimanager")
local ConfirmBox = require("ui/widget/confirmbox")
local InfoMessage = require("ui/widget/infomessage")
local ffiUtil = require("ffi/util")
local lfs = require("libs/libkoreader-lfs")
local PNG = require("bookplate_png")
local Settings = require("bookplate_settings")
local _ = require("gettext")

local Bookplate = WidgetContainer:extend{
    name = "bookplate",
    is_doc_only = false,
}

local function info(text)
    UIManager:show(InfoMessage:new{ text = text })
end

local function confirm(text, action, callback)
    UIManager:show(ConfirmBox:new{ text = text, ok_text = action, ok_callback = callback })
end

local function changed()
    info(_("The sleep settings changed. Open Bookplate again to review them."))
end

local function usable(path)
    if PNG.check(path) then return true end
    info(_("Cannot use this file. Choose a readable PNG up to 8 MiB, 4096 pixels per side and 12 megapixels."))
    return false
end

local function preview(path, title)
    if not usable(path) then return end
    local ImageViewer = require("ui/widget/imageviewer")
    UIManager:show(ImageViewer:new{
        file = path,
        title_text = title,
        with_title_bar = true,
        buttons_visible = true,
    })
end

local function review(state)
    if state.saved == nil then
        info(_("Bookplate cannot recognise the current sleep settings. Nothing changed."))
        return
    end
    local message = state.error == "external"
        and _("You changed the sleep screen outside Bookplate. Your current choice will stay in place.")
        or _("Bookplate cannot safely restore the saved settings. Your current choice will stay in place.")
    confirm(message .. "\n\n" .. _("Forget the previous backup? You will lose the option to restore it."),
        _("Forget backup"), function()
            if not Settings.forget(G_reader_settings, state) then return changed() end
            info(_("Backup forgotten. Your current sleep screen is unchanged."))
        end)
end

local function apply(path, label)
    if not usable(path) then return end
    local state = Settings.snapshot(G_reader_settings)
    if state.error then return review(state) end
    if state.mode == "document_cover" and state.file == path then
        return info(_("This is already your sleep screen."))
    end
    confirm(label .. "\n\n" .. _("Use this image on the sleep screen? Bookplate keeps your original choice until you restore it."),
        _("Use image"), function()
            if not usable(path) then return end
            if not Settings.apply(G_reader_settings, state, path) then return changed() end
            info(_("Sleep screen set. Keep the image in place. Use Bookplate to restore your previous choice."))
        end)
end

local function choose(title, path)
    if not usable(path) then return end
    local ButtonDialog = require("ui/widget/buttondialog")
    local dialog
    dialog = ButtonDialog:new{
        title = title,
        buttons = {
            { {
                text = _("Preview"),
                callback = function() preview(path, title) end,
            } },
            { {
                text = _("Use on sleep screen"),
                callback = function()
                    UIManager:close(dialog)
                    apply(path, title)
                end,
            } },
            { {
                text = _("Cancel"),
                callback = function() UIManager:close(dialog) end,
            } },
        },
    }
    UIManager:show(dialog)
end

local function chooseFile()
    local PathChooser = require("ui/widget/pathchooser")
    local filemanagerutil = require("apps/filemanager/filemanagerutil")
    UIManager:show(PathChooser:new{
        path = filemanagerutil.getHomeFolder(),
        select_directory = false,
        select_file = true,
        show_files = true,
        file_filter = PNG.filter,
        onConfirm = function(path)
            if not PNG.filter(path) then
                info(_("Choose a PNG file."))
                return
            end
            choose(ffiUtil.basename(path), path)
        end,
    })
end

local function restore()
    local state = Settings.snapshot(G_reader_settings)
    if state.error then return review(state) end
    local previous = state.original
    if not previous then return info(_("No previous sleep screen is saved.")) end
    local message = _("Restore the previous sleep screen? This clears the Bookplate backup.")
    if previous.mode == "document_cover" and (not previous.file or lfs.attributes(previous.file, "mode") ~= "file") then
        message = _("The previous cover file is missing. Restore the old setting anyway? You may need to choose a replacement.")
    end
    confirm(message, _("Restore"), function()
        if not Settings.restore(G_reader_settings, state) then return changed() end
        info(_("Previous sleep settings restored."))
    end)
end

function Bookplate:init()
    self.ui.menu:registerToMainMenu(self)
end

function Bookplate:addToMainMenu(menu_items)
    local root = ffiUtil.realpath(self.path) or self.path
    local function printItem(title, name)
        local path = root .. "/prints/" .. name .. ".png"
        return { text = title, callback = function() choose(title, path) end }
    end
    menu_items.bookplate_screens = {
        text = _("Bookplate"),
        sorting_hint = "more_tools",
        sub_item_table = {
            printItem(_("Reading lamp"), "lamp"),
            printItem(_("Herbarium"), "folio"),
            printItem(_("Moon lake"), "ridge"),
            { text = _("Choose a PNG…"), callback = chooseFile },
            { text = _("Restore or review backup"), callback = restore },
            {
                text = _("Make your own print"),
                callback = function()
                    info(_("On a computer, open the Bookplate editor, save a PNG and copy it to your reader. In Bookplate, tap “Choose a PNG…”. You can also use any other PNG that fits.") ..
                        "\n\ngithub.com/sabre-coder/bookplate")
                end,
            },
        },
    }
end

return Bookplate
