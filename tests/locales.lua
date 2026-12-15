-- Checks every translation: no text missing or left over, and each keeps the English
-- placeholders (%d, %s, %.1f) in the same order.
-- usage: luajit tests/locales.lua   (from the repository root)

local LOCALES = { "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }
local OPTIONAL = { YoMissingRecipes = true }
local BRAND = { zhCN = true, zhTW = true }

local function read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a")
    f:close()
    return s
end

local function sourceFiles()
    local files = {}
    for line in io.lines("YoMissingRecipes.toc") do
        line = line:gsub("\r", "")
        if line ~= "" and not line:match("^#") and not line:match("^Locales") then
            files[#files + 1] = (line:gsub("\\", "/"))
        end
    end
    return files
end

local used = {}
for _, file in ipairs(sourceFiles()) do
    for key in read(file):gmatch('L%["(.-)"%]') do used[key] = true end
end

local function specs(s)
    local out = {}
    for spec in s:gmatch("%%[%d%.]*[ds]") do out[#out + 1] = spec end
    return table.concat(out, " ")
end

local failed = 0
for _, locale in ipairs(LOCALES) do
    GetLocale = function() return locale end
    local ns = {}
    assert(loadfile("Locales/enUS.lua"))("YoMissingRecipes", ns)
    local file = locale == "esMX" and "Locales/esES.lua" or ("Locales/" .. locale .. ".lua")
    assert(loadfile(file))("YoMissingRecipes", ns)
    local L = ns.L
    local have = {}
    for key, value in pairs(L) do
        have[key] = true
        if not used[key] then
            print(locale, "not used:", key)
            failed = failed + 1
        elseif specs(key) ~= specs(value) then
            print(locale, "placeholders differ:", key, "->", value)
            failed = failed + 1
        end
    end
    for key in pairs(used) do
        local optional = OPTIONAL[key] and not BRAND[locale]
        if not have[key] and not optional then
            print(locale, "missing:", key)
            failed = failed + 1
        end
    end
end

local n = 0
for _ in pairs(used) do n = n + 1 end
if failed > 0 then
    print(failed .. " problem(s)")
    os.exit(1)
end
print("locales OK: " .. n .. " texts in " .. #LOCALES .. " locales")
