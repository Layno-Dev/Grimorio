-- Grimorio - Binder: writes key bindings, safely.
--  * Uses WoW's native binding calls (SetBindingSpell/Item/Macro, SetBinding), so the
--    keys keep working even if Grimorio is disabled later.
--  * Spells are bound by NAME without rank, so the key always casts your best rank.
--  * Bindings can't change in combat: changes made then are queued and applied
--    as soon as combat ends.
-- (c) 2026 Layno-Dev. MIT License.

local _, ns = ...
local L = ns.L

local Binder = {}
ns.Binder = Binder

local queue = {}

-- kind: "SPELL" | "ITEM" | "MACRO" | "COMMAND" | "CLEAR"
local function apply(key, kind, value)
  local ok
  if kind == "SPELL" then
    ok = SetBindingSpell(key, value)
  elseif kind == "ITEM" then
    ok = SetBindingItem(key, value)
  elseif kind == "MACRO" then
    ok = SetBindingMacro(key, value)
  elseif kind == "COMMAND" then
    ok = SetBinding(key, value)
  elseif kind == "CLEAR" then
    ok = SetBinding(key, nil)
  end
  return ok ~= false
end

local function save()
  SaveBindings(GetCurrentBindingSet())
end

-- Binds `key` (full name, e.g. "SHIFT-E"). Returns true if applied now,
-- false if it failed, "queued" if it waits for combat to end.
function Binder:Bind(key, kind, value, label)
  if InCombatLockdown() then
    queue[#queue + 1] = { key = key, kind = kind, value = value, label = label }
    ns.Print(L.BIND_QUEUED:format(label or value or "", ns.KeyText(key)))
    return "queued"
  end
  local ok = apply(key, kind, value)
  if ok then
    save()
    if kind == "CLEAR" then
      ns.Print(L.BIND_CLEARED:format(ns.KeyText(key)))
    else
      ns.Print(L.BIND_DONE:format(label or value, ns.KeyText(key)))
    end
  else
    ns.Print(L.BIND_FAILED:format(label or value or "", ns.KeyText(key)))
  end
  return ok
end

-- Applies everything queued during combat.
function Binder:Flush()
  if #queue == 0 then return end
  local done = 0
  for _, q in ipairs(queue) do
    if apply(q.key, q.kind, q.value) then done = done + 1 end
  end
  wipe(queue)
  save()
  ns.Print(L.BIND_FLUSHED:format(done))
end

-- The binding action a direct bind would produce, used to find other keys
-- that already run the same thing ("SPELL Charge", "MACRO Heal"...).
function Binder.ActionString(kind, value)
  if kind == "COMMAND" then return value end
  if kind == "SPELL" or kind == "ITEM" or kind == "MACRO" then return kind .. " " .. value end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function() Binder:Flush() end)
