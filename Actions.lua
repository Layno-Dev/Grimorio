-- Grimorio - Actions: turns a WoW binding action ("ACTIONBUTTON3", "SPELL Charge",
-- "JUMP"...) into something we can draw: icon, text and a category.
-- (c) 2026 Layno-Dev. MIT License.

local _, ns = ...
local L = ns.L

local Actions = {}
ns.Actions = Actions

-- Modern API with fallbacks, so a missing function never breaks the book.
local GetSpellName   = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo and GetSpellInfo(id)) end
local GetSpellIcon   = (C_Spell and C_Spell.GetSpellTexture) or function(id) return GetSpellTexture and GetSpellTexture(id) end
local GetItemName    = (C_Item and C_Item.GetItemNameByID) or function(id) return (GetItemInfo and GetItemInfo(id)) end
local GetItemInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

-- Action-bar binding prefixes -> { first action slot - 1, bar number shown to the user }
local BARS = {
  ACTIONBUTTON          = { 0,   1 },
  MULTIACTIONBAR1BUTTON = { 60,  2 },
  MULTIACTIONBAR2BUTTON = { 48,  3 },
  MULTIACTIONBAR3BUTTON = { 24,  4 },
  MULTIACTIONBAR4BUTTON = { 36,  5 },
  MULTIACTIONBAR5BUTTON = { 144, 6 },
  MULTIACTIONBAR6BUTTON = { 156, 7 },
  MULTIACTIONBAR7BUTTON = { 168, 8 },
}

-- Movement and other "core" game functions are drawn in blue.
local MOVEMENT = {
  MOVEFORWARD = true, MOVEBACKWARD = true, TURNLEFT = true, TURNRIGHT = true,
  STRAFELEFT = true, STRAFERIGHT = true, JUMP = true, TOGGLEAUTORUN = true,
  MOVEANDSTEER = true, SITORSTAND = true, PITCHUP = true, PITCHDOWN = true,
}

-- Classic-era icons for common game functions, so blue keys aren't blank.
-- Exact names first, then patterns (checked in order).
local FUNC_ICONS = {
  MOVEFORWARD = "Ability_Rogue_Sprint", MOVEBACKWARD = "Ability_Rogue_Sprint",
  STRAFELEFT = "Ability_Rogue_Sprint", STRAFERIGHT = "Ability_Rogue_Sprint",
  TURNLEFT = "Ability_Rogue_Sprint", TURNRIGHT = "Ability_Rogue_Sprint",
  TOGGLEAUTORUN = "Ability_Rogue_Sprint", MOVEANDSTEER = "Ability_Rogue_Sprint",
  PITCHUP = "Ability_Rogue_Sprint", PITCHDOWN = "Ability_Rogue_Sprint",
  JUMP = "Ability_Rogue_FeignDeath", SITORSTAND = "Spell_Nature_Sleep",
  TOGGLESHEATH = "INV_Sword_04", ATTACKTARGET = "Ability_SteelMelee",
  TOGGLEAUTOATTACK = "Ability_SteelMelee",
  TARGETNEARESTENEMY = "Ability_Hunter_SniperShot", TARGETLASTHOSTILE = "Ability_Hunter_SniperShot",
  TARGETSELF = "Spell_Holy_Renew", INTERACTTARGET = "INV_Misc_Gear_01",
  TOGGLEWORLDMAP = "INV_Misc_Map_01", TOGGLEBACKPACK = "INV_Misc_Bag_08", OPENALLBAGS = "INV_Misc_Bag_08",
  TOGGLESPELLBOOK = "INV_Misc_Book_11", TOGGLETALENTS = "Ability_Marksmanship",
  TOGGLEQUESTLOG = "INV_Misc_Note_01", TOGGLESOCIAL = "INV_Letter_15", TOGGLEGUILDTAB = "INV_Shirt_GuildTabard_01",
  TOGGLEPROFESSIONBOOK = "Trade_BlackSmithing", TOGGLEGROUPFINDER = "INV_Misc_GroupLooking",
  SCREENSHOT = "INV_Misc_Spyglass_02", TOGGLEGAMEMENU = "INV_Misc_Gear_02",
  OPENCHAT = "INV_Letter_02", OPENCHATSLASH = "INV_Letter_02", REPLY = "INV_Letter_02",
  PREVVIEW = "INV_Misc_Spyglass_03", NEXTVIEW = "INV_Misc_Spyglass_03",
}
local FUNC_PATTERNS = {
  { "^TOGGLEBAG%d",         "INV_Misc_Bag_08" },
  { "^TARGETPARTYMEMBER%d", "Spell_Holy_Renew" },
  { "^TOGGLECHARACTER",     "INV_Chest_Cloth_17" },
  { "^CHAT",                "INV_Letter_02" },
  { "^CAMERA",              "INV_Misc_Spyglass_03" },
}
-- "Featured" game functions also get their icon ON the key (muted blue), because
-- they're worth spotting at a glance. Repetitive ones (movement, party targets,
-- one key per bag, chat, camera) stay as plain blue keys to avoid visual noise.
local FEATURED = {
  JUMP = true, TOGGLEAUTORUN = true, SITORSTAND = true, TOGGLESHEATH = true,
  ATTACKTARGET = true, TOGGLEAUTOATTACK = true, TARGETNEARESTENEMY = true, INTERACTTARGET = true,
  TOGGLEWORLDMAP = true, TOGGLEBACKPACK = true, OPENALLBAGS = true,
  TOGGLESPELLBOOK = true, TOGGLETALENTS = true, TOGGLEQUESTLOG = true, TOGGLECHARACTER0 = true,
  TOGGLESOCIAL = true, TOGGLEGUILDTAB = true, TOGGLEPROFESSIONBOOK = true, TOGGLEGROUPFINDER = true,
  SCREENSHOT = true, TOGGLEGAMEMENU = true,
}

local function functionIcon(action)
  local name = FUNC_ICONS[action]
  if not name then
    for _, p in ipairs(FUNC_PATTERNS) do
      if action:match(p[1]) then name = p[2]; break end
    end
  end
  return name and ("Interface\\Icons\\" .. name)
end

local function bindingName(action)
  local name = GetBindingName and GetBindingName(action)
  if not name or name == action then name = _G["BINDING_NAME_" .. action] end
  return name or action
end

-- What sits in an action-bar slot right now.
local function describeSlot(slot)
  local kind, id = GetActionInfo(slot)
  local icon = GetActionTexture(slot)
  local name
  if kind == "spell" then
    name = GetSpellName(id)
  elseif kind == "item" then
    name = GetItemName(id)
  elseif kind == "macro" then
    name = GetActionText(slot) or (GetMacroInfo(id))
  elseif kind == "summonmount" and C_MountJournal then
    name = C_MountJournal.GetMountInfoByID(id)
  elseif kind then
    name = GetActionText(slot)
  end
  return kind, name, icon
end

-- Returns nil for an empty action, otherwise a table:
--   category: "action" (spell/item/macro/bar slot) | "empty" (bar slot with nothing in it)
--             | "move" | "wow" (other game function)
--   text:     short name to print on the key
--   icon:     texture (may be nil)
--   source:   longer description for the details page / tooltip
function Actions.Describe(action)
  if not action or action == "" then return nil end

  -- 1) Action-bar buttons: show what's in the slot
  local prefix, n = action:match("^(.-BUTTON)(%d+)$")
  local bar = prefix and BARS[prefix]
  if bar then
    local slot = bar[1] + tonumber(n)
    local kind, name, icon = describeSlot(slot)
    local source = L.SOURCE_BAR:format(bar[2], tonumber(n))
    if not kind then
      return { category = "empty", text = L.EMPTY_SLOT, source = source }
    end
    return { category = "action", text = name or bindingName(action), icon = icon, source = source }
  end

  -- 2) Direct bindings: "SPELL name", "ITEM name", "MACRO name", "CLICK frame:button"
  local typ, rest = action:match("^(%u+) (.+)$")
  if typ == "SPELL" then
    return { category = "action", text = rest, icon = GetSpellIcon(rest), source = L.SOURCE_SPELL }
  elseif typ == "ITEM" then
    local icon = GetItemInstant and select(5, GetItemInstant(rest))
    return { category = "action", text = rest, icon = icon, source = L.SOURCE_ITEM }
  elseif typ == "MACRO" then
    local _, icon = GetMacroInfo(rest)
    return { category = "action", text = rest, icon = icon, source = L.SOURCE_MACRO }
  elseif typ == "CLICK" then
    return { category = "action", text = rest:match("^(.-):") or rest, source = L.SOURCE_CLICK }
  end

  -- 3) Any other game function (map, bags, targeting...)
  return {
    category = MOVEMENT[action] and "move" or "wow",
    text = bindingName(action),
    icon = functionIcon(action),
    featured = FEATURED[action] or nil,
    source = L.SOURCE_WOW,
  }
end

Actions.BindingName  = bindingName
Actions.FunctionIcon = functionIcon
