-- Grimorio - Core: saved settings, language system, events and slash commands.
-- (c) 2026 Layno-Dev. MIT License.

local ADDON, ns = ...
_G.Grimorio = ns -- handy for /dump while developing

ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "?"
ns.locales = ns.locales or {}

local DEFAULTS = {
  lang   = "auto",      -- "auto" | "enUS" | "esMX"
  layout = "LATAM_TKL", -- keyboard drawing (see Layouts/)
  scale  = 1,           -- book window scale
}

---------------------------------------------------------------------------
-- Language
---------------------------------------------------------------------------
-- Effective language: the user's choice, or the client's when set to "auto".
function ns.GetLang()
  local choice = GrimorioDB and GrimorioDB.lang or "auto"
  if choice == "auto" then
    local client = GetLocale()
    if client == "esMX" or client == "esES" then return "esMX" end
    return "enUS"
  end
  return ns.locales[choice] and choice or "enUS"
end

-- ns.L.KEY looks the key up in the active language, then English, then
-- returns the key itself so a missing string is visible instead of an error.
ns.L = setmetatable({}, {
  __index = function(_, key)
    local active = ns.locales[ns.GetLang()]
    local value = active and active[key]
    if value == nil then value = ns.locales.enUS and ns.locales.enUS[key] end
    return value or key
  end,
})
local L = ns.L

-- Modules register a function here to redraw their text when the language changes.
ns.langListeners = {}
function ns.OnLangChange(fn) table.insert(ns.langListeners, fn) end

function ns.SetLang(choice)
  GrimorioDB.lang = choice
  for _, fn in ipairs(ns.langListeners) do fn() end
  local name = L["LANG_NAME_" .. ns.GetLang()]
  if choice == "auto" then name = L.LANG_AUTO:format(name) end
  ns.Print(L.LANG_SET:format(name))
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
function ns.Print(msg)
  print("|cffd4af37Grimorio|r: " .. tostring(msg))
end

-- Readable key name ("SHIFT-3" -> the client's own wording, e.g. "Mayús-3").
function ns.KeyText(key)
  if not key or key == "" then return "" end
  local text = GetBindingText and GetBindingText(key)
  return (text and text ~= "") and text or key
end

local function applyDefaults(db, defaults)
  for k, v in pairs(defaults) do
    if db[k] == nil then
      db[k] = type(v) == "table" and CopyTable(v) or v
    end
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
-- Entry for the game's own keybinding menu (Bindings.xml)
BINDING_HEADER_GRIMORIO = "Grimorio"
BINDING_NAME_GRIMORIO_TOGGLE = L.BIND_TOGGLE

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function(self, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    GrimorioDB = GrimorioDB or {}
    applyDefaults(GrimorioDB, DEFAULTS)
    ns.Print(L.LOADED:format(ns.version))
    self:UnregisterEvent("ADDON_LOADED")
  elseif event == "PLAYER_REGEN_DISABLED" then
    if ns.Probe and ns.Probe.OnCombat then ns.Probe:OnCombat() end
  end
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local LANG_ALIASES = {
  es = "esMX", esmx = "esMX", ["español"] = "esMX", spanish = "esMX",
  en = "enUS", enus = "enUS", english = "enUS", ["inglés"] = "enUS",
  auto = "auto",
}

local function showHelp()
  ns.Print(L.HELP_HEADER)
  print("  " .. L.HELP_OPEN)
  print("  " .. L.HELP_TEST)
  print("  " .. L.HELP_LANG)
end

SLASH_GRIMORIO1 = "/grimorio"
SLASH_GRIMORIO2 = "/grim"
SlashCmdList.GRIMORIO = function(input)
  local cmd, rest = strtrim(input or ""):match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()

  if cmd == "" then
    ns.Book:Toggle()
  elseif cmd == "test" then
    ns.Probe:Start()
  elseif cmd == "lang" then
    local choice = LANG_ALIASES[(rest or ""):lower()]
    if choice then ns.SetLang(choice) else showHelp() end
  else
    showHelp()
  end
end
