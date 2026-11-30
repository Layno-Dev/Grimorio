-- Grimorio - Keyboard: draws a layout as clickable keys and paints what each key does.
-- (c) 2026 Layno-Dev. MIT License.

local _, ns = ...
local L = ns.L

local Keyboard = {}
ns.Keyboard = Keyboard

local UNIT = 44 -- pixels per key unit (key + gap)
Keyboard.UNIT = UNIT
local GAP  = 3

-- Border colors per state (traditional WoW palette)
local COLORS = {
  action   = { 1.00, 0.82, 0.00 }, -- gold: does something you chose
  move     = { 0.35, 0.60, 1.00 }, -- blue: movement / core game function
  wow      = { 0.35, 0.60, 1.00 },
  empty    = { 0.55, 0.42, 0.15 }, -- dim gold: bound to an action-bar slot that is empty
  free     = { 0.35, 0.35, 0.35 }, -- grey: free
  mod      = { 0.75, 0.62, 0.30 }, -- dim gold: modifier
  modOn    = { 1.00, 0.95, 0.60 },
  disabled = { 0.20, 0.20, 0.20 },
}
local BG = {
  action   = { 0.16, 0.11, 0.02, 0.95 },
  move     = { 0.04, 0.08, 0.16, 0.95 },
  wow      = { 0.04, 0.08, 0.16, 0.95 },
  empty    = { 0.07, 0.05, 0.02, 0.95 },
  free     = { 0.06, 0.06, 0.06, 0.95 },
  mod      = { 0.10, 0.08, 0.04, 0.95 },
  modOn    = { 0.30, 0.22, 0.05, 0.95 },
  disabled = { 0.03, 0.03, 0.03, 0.80 },
}

-- Which layer each modifier key opens. AltGr (RALT) sends Ctrl+Alt in WoW, so it has no layer of its own.
local MOD_LAYER = { LSHIFT = "SHIFT", RSHIFT = "SHIFT", LCTRL = "CTRL", RCTRL = "CTRL", LALT = "ALT" }
Keyboard.MOD_LAYER = MOD_LAYER

local function paint(btn, state)
  local c, b = COLORS[state], BG[state]
  btn:SetBackdropBorderColor(c[1], c[2], c[3], 1)
  btn:SetBackdropColor(b[1], b[2], b[3], b[4])
end

local function createKey(parent, spec, x, y)
  local w = spec.w * UNIT - GAP
  local h = (spec.h or 1) * UNIT - GAP
  local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
  btn:SetSize(w, h)
  btn:SetPoint("TOPLEFT", x * UNIT, -y * UNIT)
  btn:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
  btn.spec = spec

  btn.icon = btn:CreateTexture(nil, "ARTWORK")
  local s = math.min(w, h) - 12
  btn.icon:SetSize(s, s)
  btn.icon:SetPoint("CENTER", 0, -2)
  btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  btn.icon:SetAlpha(0.9)

  btn.label = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  btn.label:SetPoint("TOPLEFT", 4, -3)
  btn.label:SetText(spec.label)

  btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  btn.text:SetPoint("BOTTOMLEFT", 3, 3)
  btn.text:SetPoint("BOTTOMRIGHT", -3, 3)
  btn.text:SetJustifyH("CENTER")
  btn.text:SetWordWrap(false)
  btn.text:SetScale(0.85)
  btn.showText = spec.w >= 1.5 -- 1-unit keys are too narrow: icon + color only, details on hover

  btn.selected = btn:CreateTexture(nil, "OVERLAY")
  btn.selected:SetPoint("TOPLEFT", -6, 6)
  btn.selected:SetPoint("BOTTOMRIGHT", 6, -6)
  btn.selected:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  btn.selected:SetBlendMode("ADD")
  btn.selected:SetVertexColor(1, 0.25, 0.15)
  btn.selected:Hide()

  btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

  btn:SetScript("OnClick", function(self) if Keyboard.onClick then Keyboard.onClick(self) end end)
  btn:SetScript("OnEnter", function(self) if Keyboard.onEnter then Keyboard.onEnter(self) end end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return btn
end

-- Builds the keyboard inside `parent` and returns the container frame.
function Keyboard:Create(parent, layout)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(layout.width * UNIT, layout.height * UNIT)
  self.box, self.layout, self.keys = box, layout, {}

  for _, row in ipairs(layout.rows) do
    local x = row.x or 0
    for _, item in ipairs(row.keys) do
      if item.gap then
        x = x + item.gap
      else
        local btn = createKey(box, item, x, row.y)
        table.insert(self.keys, btn)
        x = x + item.w
      end
    end
  end
  return box
end

-- Paints every key for the given layer prefix ("", "SHIFT-", "CTRL-", "ALT-").
-- Returns counts { action = n, empty = n, wow = n, free = n } for the summary line.
function Keyboard:Refresh(layer, prefix, selectedKey)
  local counts = { action = 0, empty = 0, wow = 0, free = 0 }
  for _, btn in ipairs(self.keys) do
    local spec = btn.spec
    btn.icon:Hide()
    btn.text:SetText("")
    btn.selected:SetShown(spec.key == selectedKey)
    btn.label:SetTextColor(1, 0.82, 0)

    if spec.kind == "mod" then
      paint(btn, MOD_LAYER[spec.key] == layer and "modOn" or "mod")
    elseif spec.kind then -- reserved / unknown / dead
      paint(btn, "disabled")
      btn.label:SetTextColor(0.4, 0.4, 0.4)
    else
      btn.full = prefix .. spec.key
      btn.info = ns.Actions.Describe(GetBindingAction(btn.full, true))
      local info = btn.info
      if info then
        local state = info.category
        paint(btn, state)
        if info.icon then
          local game = state == "move" or state == "wow"
          btn.icon:SetTexture(info.icon)
          btn.icon:SetDesaturated(game)                       -- game functions: muted blue icon
          if game then btn.icon:SetVertexColor(0.55, 0.7, 1) else btn.icon:SetVertexColor(1, 1, 1) end
          btn.icon:SetAlpha(game and 0.6 or 0.95)
          btn.icon:Show()
        end
        if btn.showText then btn.text:SetText(info.text) end
        local bucket = (state == "move" or state == "wow") and "wow" or state
        counts[bucket] = counts[bucket] + 1
      else
        paint(btn, "free")
        counts.free = counts.free + 1
      end
    end
  end
  return counts
end

-- Text used for "Shift + E" style names.
function Keyboard.KeyTitle(layer, spec)
  if layer == "NORMAL" then return spec.label end
  return L["LAYER_" .. layer] .. " + " .. spec.label
end
