-- Grimorio - Key test ("/grimorio test").
-- Records the exact key names WoW reports for this keyboard so the on-screen
-- layout can be built from facts, not guesses. Results go to GrimorioDB.probe
-- (written to disk on /reload or logout).
-- (c) 2026 Layno-Dev. MIT License.

local _, ns = ...
local L = ns.L

local Probe = {}
ns.Probe = Probe

-- Keys whose WoW name we need to confirm on a Latin American ISO keyboard.
-- label = what is printed on the keycap (shown big on screen).
local STEPS = {
  { id = "PIPE",   label = "||"      }, -- "||" draws a single | in WoW text
  { id = "APOS",   label = "'"       },
  { id = "IQUEST", label = "¿"       },
  { id = "ACUTE",  label = "´"       },
  { id = "PLUS",   label = "+"       },
  { id = "NTILDE", label = "Ñ"       },
  { id = "LBRACE", label = "{"       },
  { id = "RBRACE", label = "}"       },
  { id = "LESS",   label = "<"       },
  { id = "COMMA",  label = ","       },
  { id = "PERIOD", label = "."       },
  { id = "MINUS",  label = "-"       },
  { id = "CAPS",   label = "Bloq Mayús / Caps Lock" },
  { id = "ALTGR",  label = "AltGr"   },
  { id = "RCTRL",  label = "Ctrl"    },
  { id = "MENU",   label = "Menú / Menu" },
}

local ADVANCE_DELAY = 0.45 -- seconds after the last key before moving on (AltGr sends two keys)

local frame, state, timer

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
local function newResult()
  local version, build, _, interface = GetBuildInfo()
  local guided = {}
  for i, s in ipairs(STEPS) do
    guided[i] = { id = s.id, keys = {}, skipped = false }
  end
  return {
    when      = date("%Y-%m-%d %H:%M"),
    locale    = GetLocale(),
    client    = version .. " (" .. tostring(build) .. ")",
    interface = interface,
    guided    = guided,
    free      = {},      -- [keyName] = { n = timesPressed, binding = currentAction }
    finished  = false,
  }
end

local function record(key)
  local entry = state.result.free[key]
  if not entry then
    entry = { n = 0, binding = GetBindingAction(key) or "" }
    state.result.free[key] = entry
    state.freeCount = state.freeCount + 1
  end
  entry.n = entry.n + 1
end

---------------------------------------------------------------------------
-- UI (built on first use)
---------------------------------------------------------------------------
local function makeButton(parent, width)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width or 110, 24)
  return b
end

local function build()
  frame = CreateFrame("Frame", "GrimorioProbeFrame", UIParent, "BackdropTemplate")
  frame:SetSize(600, 400)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetBackdrop({
    bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
  frame:Hide()
  tinsert(UISpecialFrames, "GrimorioProbeFrame") -- Esc closes it when it doesn't have keyboard focus

  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(36, 36)
  icon:SetPoint("TOPLEFT", 20, -18)
  icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")

  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  frame.title:SetPoint("LEFT", icon, "RIGHT", 10, 0)

  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -6, -6)
  close:SetScript("OnClick", function() Probe:Finish() end)

  frame.intro = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  frame.intro:SetPoint("TOPLEFT", 24, -66)
  frame.intro:SetPoint("TOPRIGHT", -24, -66)
  frame.intro:SetJustifyH("LEFT")
  frame.intro:SetSpacing(2)

  frame.step = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  frame.step:SetPoint("TOP", 0, -124)

  frame.press = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.press:SetPoint("TOP", frame.step, "BOTTOM", 0, -14)

  frame.big = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  frame.big:SetPoint("TOP", frame.press, "BOTTOM", 0, -10)
  frame.big:SetTextColor(1, 1, 1)
  frame.big:SetScale(2)

  frame.hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  frame.hint:SetPoint("TOP", frame.big, "BOTTOM", 0, -40)

  frame.got = frame:CreateFontString(nil, "OVERLAY", "GameFontGreen")
  frame.got:SetPoint("TOP", frame.hint, "BOTTOM", 0, -14)

  -- Free mode: running list of recorded key names
  frame.list = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  frame.list:SetPoint("TOPLEFT", 24, -150)
  frame.list:SetPoint("BOTTOMRIGHT", -24, 52)
  frame.list:SetJustifyH("LEFT")
  frame.list:SetJustifyV("TOP")
  frame.list:SetWordWrap(true)

  frame.count = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.count:SetPoint("BOTTOMLEFT", 26, 24)

  frame.skip = makeButton(frame)
  frame.skip:SetPoint("BOTTOMLEFT", 20, 18)
  frame.skip:SetScript("OnClick", function() Probe:Skip() end)

  frame.finish = makeButton(frame)
  frame.finish:SetPoint("BOTTOMRIGHT", -20, 18)
  frame.finish:SetScript("OnClick", function()
    if state and state.mode == "done" then frame:Hide() else Probe:Finish() end
  end)

  -- Input capture
  frame:EnableKeyboard(true)
  frame:EnableMouse(true)
  frame:EnableMouseWheel(true)
  frame:SetScript("OnKeyDown", function(_, key) Probe:OnKey(key) end)
  frame:SetScript("OnMouseDown", function(_, button)
    if state and state.mode == "free" then record("MOUSE:" .. button); Probe:Refresh() end
  end)
  frame:SetScript("OnMouseWheel", function(_, delta)
    if state and state.mode == "free" then
      record(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"); Probe:Refresh()
    end
  end)
  frame:SetScript("OnHide", function()
    if timer then timer:Cancel(); timer = nil end
  end)

  ns.OnLangChange(function() if frame:IsShown() then Probe:Refresh() end end)
end

---------------------------------------------------------------------------
-- Flow
---------------------------------------------------------------------------
function Probe:Start()
  if InCombatLockdown() then ns.Print(L.IN_COMBAT); return end
  if not frame then build() end

  -- Resume an unfinished test, otherwise start a new one.
  local saved = GrimorioDB.probe
  if saved and not saved.finished and state and state.result == saved then
    -- keep current state
  else
    GrimorioDB.probe = newResult()
    state = { result = GrimorioDB.probe, mode = "guided", index = 1, freeCount = 0 }
  end

  frame:SetPropagateKeyboardInput(false) -- keys go to the test, not to the game
  frame:Show()
  self:Refresh()
end

function Probe:OnKey(key)
  if not state then return end
  if key == "ESCAPE" then self:Finish(); return end

  if state.mode == "guided" then
    local step = state.result.guided[state.index]
    table.insert(step.keys, key)
    if timer then timer:Cancel() end
    timer = C_Timer.NewTimer(ADVANCE_DELAY, function() timer = nil; Probe:Next() end)
    self:Refresh()
  elseif state.mode == "free" then
    record(key)
    self:Refresh()
  end
end

function Probe:Next()
  state.index = state.index + 1
  if state.index > #STEPS then state.mode = "free" end
  self:Refresh()
end

function Probe:Skip()
  if state.mode ~= "guided" then return end
  if timer then timer:Cancel(); timer = nil end
  state.result.guided[state.index].skipped = true
  self:Next()
end

function Probe:Finish()
  if not state or state.mode == "done" then if frame then frame:Hide() end; return end
  if timer then timer:Cancel(); timer = nil end
  state.mode = "done"
  state.result.finished = true
  ns.Print(L.PROBE_DONE_CHAT)
  self:Refresh()
end

-- Entering combat: hide the window (keyboard capture is restricted in combat).
function Probe:OnCombat()
  if frame and frame:IsShown() then
    frame:Hide()
    ns.Print(L.COMBAT_CLOSED)
  end
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local function guidedVisible(show)
  frame.step:SetShown(show); frame.press:SetShown(show); frame.big:SetShown(show)
  frame.hint:SetShown(show); frame.got:SetShown(show); frame.skip:SetShown(show)
end

local function sortedFreeKeys()
  local keys = {}
  for k in pairs(state.result.free) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end

function Probe:Refresh()
  if not frame or not state then return end
  frame.skip:SetText(L.PROBE_SKIP)

  if state.mode == "guided" then
    local s = STEPS[state.index]
    local step = state.result.guided[state.index]
    frame.title:SetText(L.PROBE_TITLE)
    frame.intro:SetText(L.PROBE_INTRO)
    frame.step:SetText(L.PROBE_STEP:format(state.index, #STEPS))
    frame.press:SetText(L.PROBE_PRESS)
    frame.big:SetText(s.label)
    frame.hint:SetText(L["HINT_" .. s.id])
    frame.got:SetText(#step.keys > 0 and L.PROBE_GOT:format((table.concat(step.keys, " + "):gsub("|", "||"))) or "")
    frame.finish:SetText(L.PROBE_FINISH)
    guidedVisible(true)
    frame.list:Hide(); frame.count:Hide()

  elseif state.mode == "free" then
    guidedVisible(false)
    frame.title:SetText(L.PROBE_FREE_TITLE)
    frame.intro:SetText(L.PROBE_FREE_INTRO)
    frame.list:SetText((table.concat(sortedFreeKeys(), "   "):gsub("|", "||")))
    frame.count:SetText(L.PROBE_FREE_COUNT:format(state.freeCount))
    frame.finish:SetText(L.PROBE_FINISH)
    frame.list:Show(); frame.count:Show()

  else -- done
    guidedVisible(false)
    frame.list:Hide(); frame.count:Hide()
    frame.title:SetText(L.PROBE_DONE_TITLE)
    frame.intro:SetText(L.PROBE_DONE_TEXT)
    frame.finish:SetText(L.PROBE_CLOSE)
    if not InCombatLockdown() then frame:SetPropagateKeyboardInput(true) end
  end
end
