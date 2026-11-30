-- Grimorio - Keyboard layout: Latin American Spanish, ISO, TKL (87/88 keys)
-- Modeled on the Redragon Kumara K552. Key names are the ones WoW reports,
-- verified in-game with /grimorio test (note: the Ñ key is reported as lowercase "ñ").
--
-- Units: 1 = one standard key. Rows are filled left to right; G(n) leaves a gap.
-- kind: nil = bindable | "mod" = modifier (switches layer) | "reserved" = not offered
--       "unknown" = WoW can't see this key | "dead" = no signal (Fn)
local _, ns = ...
ns.Layouts = ns.Layouts or {}

local function K(key, label, w, kind, h) return { key = key, label = label or key, w = w or 1, kind = kind, h = h } end
local function G(w) return { gap = w } end

ns.Layouts.LATAM_TKL = {
  name   = "Español (Latinoamérica) - TKL",
  width  = 18.25,
  height = 6.5,
  rows = {
    { y = 0, keys = {
      K("ESCAPE", "Esc", 1, "reserved"), G(1),
      K("F1"), K("F2"), K("F3"), K("F4"), G(0.5),
      K("F5"), K("F6"), K("F7"), K("F8"), G(0.5),
      K("F9"), K("F10"), K("F11"), K("F12"), G(0.25),
      K("PRINTSCREEN", "ImpPt"), K("SCROLLLOCK", "BloqD", 1, "unknown"), K("PAUSE", "Pausa", 1, "unknown"),
    }},
    { y = 1.5, keys = {
      K("|", "||"), K("1"), K("2"), K("3"), K("4"), K("5"), K("6"), K("7"), K("8"), K("9"), K("0"),
      K("'"), K("¿"), K("BACKSPACE", "Retroceso", 2), G(0.25),
      K("INSERT", "Insert"), K("HOME", "Inicio"), K("PAGEUP", "RePág"),
    }},
    { y = 2.5, keys = {
      K("TAB", "Tab", 1.5), K("Q"), K("W"), K("E"), K("R"), K("T"), K("Y"), K("U"), K("I"), K("O"), K("P"),
      K("´"), K("+"), G(0.25), K("ENTER", "Enter", 1.25, nil, 2), G(0.25),
      K("DELETE", "Supr"), K("END", "Fin"), K("PAGEDOWN", "AvPág"),
    }},
    { y = 3.5, keys = {
      K("CAPSLOCK", "Bloq Mayús", 1.75), K("A"), K("S"), K("D"), K("F"), K("G"), K("H"), K("J"), K("K"), K("L"),
      K("ñ", "Ñ"), K("{"), K("}"),
    }},
    { y = 4.5, keys = {
      K("LSHIFT", "Shift", 1.25, "mod"), K("<"), K("Z"), K("X"), K("C"), K("V"), K("B"), K("N"), K("M"),
      K(","), K("."), K("-"), K("RSHIFT", "Shift", 2.75, "mod"), G(1.25),
      K("UP", "Arr"),
    }},
    { y = 5.5, keys = {
      K("LCTRL", "Ctrl", 1.25, "mod"), K("LMETA", "Win", 1.25, "reserved"), K("LALT", "Alt", 1.25, "mod"),
      K("SPACE", "Espacio", 6.25), K("RALT", "AltGr", 1.25, "mod"), K("FN", "Fn", 1.25, "dead"),
      K("RMETA", "Win", 1.25, "reserved"), K("RCTRL", "Ctrl", 1.25, "mod"), G(0.25),
      K("LEFT", "Izq"), K("DOWN", "Abj"), K("RIGHT", "Der"),
    }},
  },
}
