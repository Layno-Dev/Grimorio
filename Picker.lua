-- Grimorio - Picker: the right-page list where you choose what goes on a key.
-- Tabs: Spells, Items, Macros, Mounts, Game functions. Search box filters by name.
-- (c) 2026 Layno-Dev. MIT License.

local _, ns = ...
local L = ns.L

local Picker = {}
ns.Picker = Picker

local ROWS, ROW_H = 7, 28
local TABS = { "SPELLS", "ITEMS", "MACROS", "MOUNTS", "GAME" }

local box, rows, tabs = nil, {}, {}
local state = { tab = "SPELLS", offset = 0, query = "", list = {}, filtered = {}, key = nil }

---------------------------------------------------------------------------
-- Data sources. Each entry: { kind, value, name, icon, sub, spellID?, itemID? }
-- kind/value are what Binder needs; name/icon/sub are what we draw.
---------------------------------------------------------------------------
local GetSpellName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
local GetItemName  = (C_Item and C_Item.GetItemNameByID) or function(id) return (GetItemInfo(id)) end
local GetItemSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
local GetItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount

local function collectSpells()
  local out, seen = {}, {}
  if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return out end
  local bank = Enum.SpellBookSpellBank.Player
  for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
    local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
    if line and not line.shouldHide then
      for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
        local it = C_SpellBook.GetSpellBookItemInfo(slot, bank)
        if it and it.itemType == Enum.SpellBookItemType.Spell and not it.isPassive
          and not it.isOffSpec and it.name and not seen[it.name] then
          seen[it.name] = true
          out[#out + 1] = { kind = "SPELL", value = it.name, name = it.name, icon = it.iconID,
                            sub = line.name, spellID = it.spellID }
        end
      end
    end
  end
  return out
end

local function addItem(out, seen, itemID, icon, link)
  if not itemID or seen[itemID] or not GetItemSpell(itemID) then return end -- only usable items
  local name = GetItemName(itemID) or (link and link:match("%[(.-)%]"))
  if not name then return end
  seen[itemID] = true
  local count = GetItemCount(itemID) or 0
  out[#out + 1] = { kind = "ITEM", value = name, name = name, icon = icon or C_Item.GetItemIconByID(itemID),
                    sub = count > 1 and ("x" .. count) or nil, itemID = itemID }
end

local function collectItems()
  local out, seen = {}, {}
  for _, slot in ipairs({ 13, 14 }) do -- trinkets
    local id = GetInventoryItemID("player", slot)
    if id then addItem(out, seen, id, GetInventoryItemTexture("player", slot)) end
  end
  for bag = 0, (NUM_BAG_SLOTS or 4) + 1 do
    for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info then addItem(out, seen, info.itemID, info.iconFileID, info.hyperlink) end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

local function collectMacros()
  local out = {}
  local global, perChar = GetNumMacros()
  local first = (MAX_ACCOUNT_MACROS or 120) + 1
  local function add(i, sub)
    local name, icon = GetMacroInfo(i)
    if name then out[#out + 1] = { kind = "MACRO", value = name, name = name, icon = icon, sub = sub } end
  end
  for i = 1, global do add(i, L.MACRO_GLOBAL) end
  for i = first, first + perChar - 1 do add(i, L.MACRO_CHAR) end
  return out
end

local function collectMounts()
  local out = {}
  if not (C_MountJournal and C_MountJournal.GetMountIDs) then return out end
  for _, id in ipairs(C_MountJournal.GetMountIDs()) do
    local name, spellID, icon, _, _, _, isFavorite, _, _, hide, isCollected = C_MountJournal.GetMountInfoByID(id)
    if isCollected and not hide and spellID then
      out[#out + 1] = { kind = "SPELL", value = GetSpellName(spellID) or name, name = name, icon = icon,
                        sub = isFavorite and L.FAVORITE or nil, spellID = spellID, fav = isFavorite }
    end
  end
  table.sort(out, function(a, b)
    if (a.fav or false) ~= (b.fav or false) then return a.fav end
    return a.name < b.name
  end)
  return out
end

local function collectGame()
  local out = {}
  for i = 1, GetNumBindings() do
    local command, category = GetBinding(i)
    if command and command ~= "" and not command:find("^HEADER_") then
      local name = ns.Actions.BindingName(command)
      if name ~= command then -- skip internal commands without a readable name
        out[#out + 1] = { kind = "COMMAND", value = command, name = name,
                          icon = ns.Actions.FunctionIcon(command), sub = category and _G[category] or nil }
      end
    end
  end
  return out
end

local SOURCES = { SPELLS = collectSpells, ITEMS = collectItems, MACROS = collectMacros,
                  MOUNTS = collectMounts, GAME = collectGame }

---------------------------------------------------------------------------
-- Filtering and drawing
---------------------------------------------------------------------------
local function applyFilter()
  local q = state.query:lower()
  wipe(state.filtered)
  for _, e in ipairs(state.list) do
    if q == "" or e.name:lower():find(q, 1, true) then state.filtered[#state.filtered + 1] = e end
  end
  state.offset = 0
end

local function drawRows()
  local current = state.key and GetBindingAction(state.key, true) or ""
  local n = #state.filtered
  for i, row in ipairs(rows) do
    local e = state.filtered[state.offset + i]
    row.entry = e
    if e then
      row.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.name:SetText(e.name)
      local action = ns.Binder.ActionString(e.kind, e.value)
      local onKey = action and GetBindingKey(action)
      if action == current then
        row.sub:SetText(L.ON_THIS_KEY); row.sub:SetTextColor(0.3, 1, 0.3)
        row.mark:Show()
      elseif onKey then
        row.sub:SetText(L.ON_KEY:format(ns.KeyText(onKey))); row.sub:SetTextColor(1, 0.82, 0)
        row.mark:Hide()
      else
        row.sub:SetText(e.sub or ""); row.sub:SetTextColor(0.6, 0.6, 0.6)
        row.mark:Hide()
      end
      row:Show()
    else
      row:Hide()
    end
  end
  box.empty:SetShown(n == 0)
  box.empty:SetText(state.query ~= "" and L.PICKER_NO_MATCH or L["PICKER_EMPTY_" .. state.tab])
  box.pos:SetText(n > ROWS and L.PICKER_POS:format(state.offset + 1, math.min(state.offset + ROWS, n), n) or "")
  box.up:SetEnabled(state.offset > 0)
  box.down:SetEnabled(state.offset + ROWS < n)
end

local function scroll(delta)
  local maxOffset = math.max(0, #state.filtered - ROWS)
  state.offset = math.min(maxOffset, math.max(0, state.offset - delta * 3))
  drawRows()
end

local function paintTabs()
  for _, t in ipairs(tabs) do
    local on = t.id == state.tab
    t:SetBackdropColor(on and 0.30 or 0.08, on and 0.20 or 0.06, on and 0.04 or 0.04, 0.95)
    t:SetBackdropBorderColor(on and 1 or 0.6, on and 0.82 or 0.5, on and 0 or 0.25, 1)
    t.text:SetText(L["TAB_" .. t.id])
    t.text:SetTextColor(on and 1 or 0.75, on and 0.82 or 0.65, on and 0 or 0.4)
  end
end

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------
local function makeRow(parent, i)
  local row = CreateFrame("Button", nil, parent)
  row:SetHeight(ROW_H - 2)
  row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("TOPRIGHT", 0, -(i - 1) * ROW_H)
  row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ROW_H - 4, ROW_H - 4)
  row.icon:SetPoint("LEFT", 2, 0)
  row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  row.mark = row:CreateTexture(nil, "OVERLAY")
  row.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  row.mark:SetSize(18, 18)
  row.mark:SetPoint("BOTTOMRIGHT", row.icon, 6, -4)

  row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  row.sub:SetPoint("RIGHT", -4, 0)
  row.sub:SetJustifyH("RIGHT")

  row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
  row.name:SetPoint("RIGHT", row.sub, "LEFT", -6, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)

  row:SetScript("OnClick", function(self) if self.entry and Picker.onPick then Picker.onPick(self.entry) end end)
  row:SetScript("OnEnter", function(self)
    local e = self.entry
    if not e then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if e.spellID then GameTooltip:SetSpellByID(e.spellID)
    elseif e.itemID then GameTooltip:SetItemByID(e.itemID)
    else GameTooltip:AddLine(e.name, 1, 1, 1); if e.sub then GameTooltip:AddLine(e.sub, 0.7, 0.7, 0.7) end end
    GameTooltip:AddLine(L.PICKER_CLICK, 0.3, 1, 0.3)
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return row
end

function Picker:Create(parent)
  box = CreateFrame("Frame", nil, parent)

  -- Tabs
  local tabW = 70
  for i, id in ipairs(TABS) do
    local t = CreateFrame("Button", nil, box, "BackdropTemplate")
    t:SetSize(tabW - 2, 22)
    t:SetPoint("TOPLEFT", (i - 1) * tabW, 0)
    t:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                    edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    t.text = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t.text:SetPoint("CENTER")
    t.id = id
    t:SetScript("OnClick", function(self) Picker:SetTab(self.id) end)
    t:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    tabs[i] = t
  end

  -- Search
  box.search = CreateFrame("EditBox", nil, box, "SearchBoxTemplate")
  box.search:SetSize(240, 20)
  box.search:SetPoint("TOPLEFT", 6, -30)
  box.search:SetAutoFocus(false)
  box.search:HookScript("OnTextChanged", function(self)
    state.query = self:GetText() or ""
    applyFilter(); drawRows()
  end)

  -- List
  box.list = CreateFrame("Frame", nil, box)
  box.list:SetPoint("TOPLEFT", 0, -58)
  box.list:SetPoint("TOPRIGHT", 0, -58)
  box.list:SetHeight(ROWS * ROW_H)
  box.list:EnableMouseWheel(true)
  box.list:SetScript("OnMouseWheel", function(_, delta) scroll(delta) end)
  for i = 1, ROWS do rows[i] = makeRow(box.list, i) end

  box.empty = box.list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  box.empty:SetPoint("TOPLEFT", 8, -10)
  box.empty:SetPoint("RIGHT", -8, 0)
  box.empty:SetJustifyH("LEFT")

  -- Footer: leave free + scroll controls
  box.clear = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
  box.clear:SetSize(120, 22)
  box.clear:SetPoint("TOPLEFT", box.list, "BOTTOMLEFT", 2, -4)
  box.clear:SetScript("OnClick", function() if Picker.onClear then Picker.onClear() end end)

  box.down = CreateFrame("Button", nil, box)
  box.down:SetSize(24, 24)
  box.down:SetPoint("TOPRIGHT", box.list, "BOTTOMRIGHT", 0, -3)
  box.down:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
  box.down:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Down")
  box.down:SetDisabledTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Disabled")
  box.down:SetScript("OnClick", function() scroll(-1) end)

  box.up = CreateFrame("Button", nil, box)
  box.up:SetSize(24, 24)
  box.up:SetPoint("RIGHT", box.down, "LEFT", 0, 0)
  box.up:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up")
  box.up:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Down")
  box.up:SetDisabledTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Disabled")
  box.up:SetScript("OnClick", function() scroll(1) end)

  box.pos = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  box.pos:SetPoint("RIGHT", box.up, "LEFT", -4, 0)

  box:Hide()
  return box
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------
function Picker:SetTab(id)
  state.tab = id
  state.list = SOURCES[id]()
  applyFilter()
  paintTabs()
  drawRows()
end

-- Texts owned by the picker itself (redone on language change).
local function setTexts()
  box.clear:SetText(L.LEAVE_FREE)
  -- SearchBoxTemplate shows the client's own "Search" word; use ours instead.
  if box.search.Instructions then box.search.Instructions:SetText(L.SEARCH) end
end

-- Show the picker for a full key name ("SHIFT-E").
function Picker:Open(fullKey)
  state.key = fullKey
  setTexts()
  box.clear:SetEnabled((GetBindingAction(fullKey, true) or "") ~= "")
  box:Show()
  self:SetTab(state.tab) -- re-reads the data, so new spells/items show up
end

-- Key the picker is showing, or nil when hidden.
function Picker:CurrentKey()
  return box and box:IsShown() and state.key or nil
end

function Picker:Hide()
  if box then box:Hide() end
end

-- Redraw after a binding changed (keeps tab, search and scroll position).
function Picker:Redraw()
  if box and box:IsShown() then
    setTexts()
    box.clear:SetEnabled((GetBindingAction(state.key, true) or "") ~= "")
    paintTabs(); drawRows()
  end
end
