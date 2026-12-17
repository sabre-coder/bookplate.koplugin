local Registry = require("document/documentregistry")
local lfs = require("libs/libkoreader-lfs")
local PNG = {}

function PNG.filter(name)
    if type(name) ~= "string" or name:find("%c") then return false end
    local base = name:match("([^/]+)$")
    return base ~= nil and base:sub(1, 2) ~= "._"
        and base:lower():match("%.png$") ~= nil and Registry:isImageFile(name)
end

local function u32(header, first)
    local a, b, c, d = header:byte(first, first + 3)
    return ((a * 256 + b) * 256 + c) * 256 + d
end

-- A quick size and header check for small readers. KOReader decodes the image.
function PNG.check(path)
    if not PNG.filter(path) or lfs.attributes(path, "mode") ~= "file" then
        return false
    end
    local size = lfs.attributes(path, "size")
    if not size or size < 57 or size > 8 * 1024 * 1024 then return false end
    local file = io.open(path, "rb")
    if not file then return false end
    local header = file:read(24)
    file:close()
    if not header or #header < 24
            or header:sub(1, 16) ~= "\137PNG\r\n\26\n\0\0\0\13IHDR" then
        return false
    end
    local w, h = u32(header, 17), u32(header, 21)
    return w > 0 and w <= 4096 and h > 0 and h <= 4096 and w * h <= 12000000
end

return PNG
