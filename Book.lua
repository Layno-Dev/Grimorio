-- Grimorio - Book: the main window. Keyboard on the left page, key details on the
-- right page, layers as bookmarks. Phase 1a: shows what every key does (read only).
-- (c) 2026 Layno-Dev. MIT License.

local _, ns = ...
local L = ns.L

local Book = {}
ns.Book = Book

local LAYERS = {
  { id = "NORMAL", prefix = ""       },
  { id = "SHIFT",  prefix = "SHIFT-" },
  { id = "CTRL",   prefix = "CTRL-"  },
  { id = "ALT",    prefix = "ALT-"   },
}

local PAD, RIGHT_W, TOP, BOTTOM, EXTRA = 26, 360, 96, 48, 44 -- EXTRA: room for the picker list
local frame, kbBox, page, tabs = nil, nil, nil, {}
local current = { layer = "NORMAL", prefix = "", selected = nil }

local function sound(name)
  local id = SOUNDKIT and SOUNDKIT[name]
  if id then PlaySound(id) end
end

local function prefixOf(layerId)
  for _, l in ipairs(LAYERS) do if l.id == layerId then return l.prefix end end
  return ""
end

---------------------------------------------------------------------------
-- Small builders
---------------------------------------------------------------------------
local function fontString(parent, template, layer)
  return parent:CreateFontString(nil, layer or "OVERLAY", template)
end

-- A bookmark-style tab: dark leather with a gold edge.
local function makeTab(parent, index, layer)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(96, 26)
  b:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  b.text = fontString(b, "GameFontNormal")
  b.text:SetPoint("CENTER")
  b.layer = layer
  b:SetScript("OnClick", function(self) Book:SetLayer(self.layer.id) end)
  b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
  return b
end

local function paintTabs()
  for _, t in ipairs(tabs) do
    local on = t.layer.id == current.layer
    t:SetBackdropColor(on and 0.30 or 0.08, on and 0.20 or 0.06, on and 0.04 or 0.04, 0.95)
    t:SetBackdropBorderColor(on and 1 or 0.6, on and 0.82 or 0.5, on and 0 or 0.25, 1)
    t.text:SetText(L["LAYER_" .. t.layer.id])
    t.text:SetTextColor(on and 1 or 0.75, on and 0.82 or 0.65, on and 0 or 0.4)
  end
end

---------------------------------------------------------------------------
-- Right page: selected key (compact header) + picker, or a welcome text
---------------------------------------------------------------------------
local function buildPage(parent)
  page = CreateFrame("Frame", nil, parent)
  page:SetPoint("TOPRIGHT", -PAD, -TOP + 30)
  page:SetPoint("BOTTOMRIGHT", -PAD, BOTTOM)
  page:SetWidth(RIGHT_W)

  page.heading = fontString(page, "GameFontNormalLarge")
  page.heading:SetPoint("TOPLEFT", 4, 0)

  page.icon = page:CreateTexture(nil, "ARTWORK")
  page.icon:SetSize(36, 36)
  page.icon:SetPoint("TOPLEFT", 6, -28)
  page.iconBorder = page:CreateTexture(nil, "OVERLAY")
  page.iconBorder:SetTexture("Interface\\Buttons\\UI-Quickslot2")
  page.iconBorder:SetPoint("TOPLEFT", page.icon, -10, 10)
  page.iconBorder:SetPoint("BOTTOMRIGHT", page.icon, 10, -10)

  page.name = fontString(page, "GameFontHighlightLarge")
  page.name:SetPoint("TOPLEFT", page.icon, "TOPRIGHT", 12, -1)
  page.name:SetPoint("RIGHT", page, "RIGHT", -4, 0)
  page.name:SetJustifyH("LEFT")
  page.name:SetWordWrap(false)

  page.source = fontString(page, "GameFontDisableSmall")
  page.source:SetPoint("TOPLEFT", page.name, "BOTTOMLEFT", 0, -4)
  page.source:SetPoint("RIGHT", page, "RIGHT", -4, 0)
  page.source:SetJustifyH("LEFT")

  page.body = fontString(page, "GameFontHighlight")
  page.body:SetPoint("TOPLEFT", 4, -84)
  page.body:SetPoint("RIGHT", page, "RIGHT", -4, 0)
  page.body:SetJustifyH("LEFT")
  page.body:SetSpacing(3)

  local picker = ns.Picker:Create(page)
  picker:SetPoint("TOPLEFT", 0, -76)
  picker:SetPoint("BOTTOMRIGHT", 0, 0)
  ns.Picker.onPick  = function(entry) Book:Assign(entry) end
  ns.Picker.onClear = function() Book:Clear() end
end

local function showPage()
  local sel = current.selected
  if not sel then
    page.heading:SetText(L.PAGE_WELCOME_TITLE)
    page.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    page.name:SetText(L.PAGE_WELCOME_NAME)
    page.source:SetText("")
    page.body:SetText(L.PAGE_WELCOME_BODY)
    page.body:Show()
    ns.Picker:Hide()
    return
  end

  page.body:Hide()
  page.heading:SetText(L.KEY_HEADING:format(ns.Keyboard.KeyTitle(current.layer, sel.spec)))
  local info = sel.info
  if info then
    page.icon:SetTexture(info.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    page.name:SetText(info.text)
    page.source:SetText(info.category == "empty" and L.TIP_EMPTY or (info.source or ""))
  else
    page.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
    page.name:SetText(L.KEY_FREE)
    page.source:SetText(L.PAGE_PICK_HINT)
  end
  if ns.Picker:CurrentKey() == sel.full then ns.Picker:Redraw() else ns.Picker:Open(sel.full) end
end

---------------------------------------------------------------------------
-- Confirmation dialog (Blizzard StaticPopup)
---------------------------------------------------------------------------
StaticPopupDialogs.GRIMORIO_CONFIRM = {
  text = "%s",
  button1 = YES,
  button2 = NO,
  OnAccept = function(_, data)
    if ns.Binder:Bind(data.key, data.kind, data.value, data.label) == true then sound("IG_ABILITY_ICON_DROP") end
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local function build()
  local layout = ns.Layouts[GrimorioDB.layout] or ns.Layouts.LATAM_TKL
  local kbW = layout.width * ns.Keyboard.UNIT
  local kbH = layout.height * ns.Keyboard.UNIT

  frame = CreateFrame("Frame", "GrimorioBookFrame", UIParent, "BackdropTemplate")
  frame:SetSize(PAD + kbW + PAD + 2 + PAD + RIGHT_W + PAD, TOP + kbH + EXTRA + BOTTOM)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetBackdrop({
    bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
  frame:SetScale(GrimorioDB.scale or 1)
  frame:Hide()
  tinsert(UISpecialFrames, "GrimorioBookFrame") -- Esc closes the book

  -- Header: book icon + title
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(40, 40)
  icon:SetPoint("TOPLEFT", 22, -18)
  icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
  frame.title = fontString(frame, "GameFontNormalHuge")
  frame.title:SetPoint("LEFT", icon, "RIGHT", 12, 4)
  frame.subtitle = fontString(frame, "GameFontDisableSmall")
  frame.subtitle:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -2)

  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -6, -6)

  -- Spine: thin gold line between the two pages
  local spine = frame:CreateTexture(nil, "ARTWORK")
  spine:SetColorTexture(0.8, 0.62, 0.1, 0.55)
  spine:SetWidth(2)
  spine:SetPoint("TOPLEFT", PAD + kbW + PAD, -TOP + 30)
  spine:SetPoint("BOTTOMLEFT", PAD + kbW + PAD, BOTTOM)

  -- Bookmarks (layers) above the keyboard
  for i, layer in ipairs(LAYERS) do
    local t = makeTab(frame, i, layer)
    t:SetPoint("TOPLEFT", PAD + (i - 1) * 100, -TOP + 30)
    tabs[i] = t
  end

  -- Keyboard (left page)
  kbBox = ns.Keyboard:Create(frame, layout)
  kbBox:SetPoint("TOPLEFT", PAD, -TOP)
  ns.Keyboard.onClick = function(btn) Book:OnKeyClick(btn) end
  ns.Keyboard.onEnter = function(btn) Book:OnKeyEnter(btn) end

  -- Right page
  buildPage(frame)

  -- Footer: summary + language switch
  frame.summary = fontString(frame, "GameFontNormalSmall")
  frame.summary:SetPoint("BOTTOMLEFT", PAD + 2, 22)

  frame.legend = fontString(frame, "GameFontDisableSmall")
  frame.legend:SetPoint("LEFT", frame.summary, "RIGHT", 24, 0)

  frame.langBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  frame.langBtn:SetSize(120, 22)
  frame.langBtn:SetPoint("BOTTOMRIGHT", -PAD, 16)
  frame.langBtn:SetScript("OnClick", function()
    ns.SetLang(ns.GetLang() == "esMX" and "enUS" or "esMX")
  end)

  -- Keep the book in sync with the game
  frame:RegisterEvent("UPDATE_BINDINGS")
  frame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
  frame:RegisterEvent("SPELLS_CHANGED")
  frame:SetScript("OnEvent", function() if frame:IsShown() then Book:Refresh() end end)
  frame:SetScript("OnShow", function()
    sound("IG_SPELLBOOK_OPEN")
    Book:Refresh()
  end)
  frame:SetScript("OnHide", function() sound("IG_SPELLBOOK_CLOSE") end)

  ns.OnLangChange(function() if frame:IsShown() then Book:Refresh() end end)
end

---------------------------------------------------------------------------
-- Behaviour
---------------------------------------------------------------------------
function Book:Refresh()
  frame.title:SetText(L.BOOK_TITLE)
  frame.subtitle:SetText(L.BOOK_SUBTITLE)
  frame.langBtn:SetText(L.LANG_BUTTON)
  paintTabs()
  local counts = ns.Keyboard:Refresh(current.layer, current.prefix, current.selected and current.selected.spec.key)
  frame.summary:SetText(L.SUMMARY:format(L["LAYER_" .. current.layer], counts.action, counts.empty, counts.wow, counts.free))
  frame.legend:SetText(L.LEGEND)
  showPage()
end

function Book:SetLayer(layerId)
  if current.layer == layerId then layerId = "NORMAL" end -- clicking the active layer goes back to Normal
  current.layer, current.prefix = layerId, prefixOf(layerId)
  sound("IG_ABILITY_PAGE_TURN")
  self:Refresh()
end

function Book:OnKeyClick(btn)
  local spec = btn.spec
  if spec.kind == "mod" then
    local layer = ns.Keyboard.MOD_LAYER[spec.key]
    if layer then self:SetLayer(layer) end
    return
  elseif spec.kind then
    return -- reserved / unknown / dead: nothing to do
  end
  current.selected = (current.selected == btn) and nil or btn
  sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
  self:Refresh()
end

-- Put a picker entry on the selected key. Asks first if the key already does something.
function Book:Assign(entry)
  local sel = current.selected
  if not sel then return end
  local key = sel.full
  local newAction = ns.Binder.ActionString(entry.kind, entry.value)
  if (GetBindingAction(key, true) or "") == newAction then return end

  local data = { key = key, kind = entry.kind, value = entry.value, label = entry.name }
  local info = sel.info
  if info and info.category ~= "empty" then
    local title = ns.Keyboard.KeyTitle(current.layer, sel.spec)
    StaticPopup_Show("GRIMORIO_CONFIRM", L.CONFIRM_REPLACE:format(title, info.text, entry.name), nil, data)
  elseif ns.Binder:Bind(data.key, data.kind, data.value, data.label) == true then
    sound("IG_ABILITY_ICON_DROP")
  end
end

-- Leave the selected key free (asks first).
function Book:Clear()
  local sel = current.selected
  if not sel or not sel.info then return end
  local title = ns.Keyboard.KeyTitle(current.layer, sel.spec)
  StaticPopup_Show("GRIMORIO_CONFIRM", L.CONFIRM_CLEAR:format(title, sel.info.text), nil,
    { key = sel.full, kind = "CLEAR" })
end

function Book:OnKeyEnter(btn)
  local spec = btn.spec
  GameTooltip:SetOwner(btn, "ANCHOR_TOP")
  GameTooltip:AddLine(ns.Keyboard.KeyTitle(current.layer, spec), 1, 1, 1)
  if spec.kind == "mod" then
    GameTooltip:AddLine(spec.key == "RALT" and L.TIP_ALTGR or L.TIP_MOD, 0.8, 0.8, 0.8, true)
  elseif spec.kind == "unknown" then
    GameTooltip:AddLine(L.TIP_UNKNOWN, 1, 0.3, 0.3, true)
  elseif spec.kind then
    GameTooltip:AddLine(L.TIP_RESERVED, 0.8, 0.8, 0.8, true)
  elseif btn.info then
    GameTooltip:AddLine(btn.info.text, 1, 0.82, 0)
    if btn.info.source then GameTooltip:AddLine(btn.info.source, 0.7, 0.7, 0.7) end
    if btn.info.category == "empty" then GameTooltip:AddLine(L.TIP_EMPTY, 0.8, 0.6, 0.3, true) end
  else
    GameTooltip:AddLine(L.KEY_FREE, 0.6, 0.6, 0.6)
  end
  GameTooltip:Show()
end

function Book:Toggle()
  if not frame then build() end
  frame:SetShown(not frame:IsShown())
end

-- Used by Bindings.xml ("Toggle Grimorio" in the game's keybinding menu)
function ns.ToggleBook() Book:Toggle() end
