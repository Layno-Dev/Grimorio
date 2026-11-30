-- Grimorio - English strings (also the fallback for any missing key)
local _, ns = ...
ns.locales = ns.locales or {}

ns.locales.enUS = {
  -- General
  LOADED          = "v%s loaded. Type |cffffd100/grimorio|r for help.",
  HELP_HEADER     = "Commands:",
  HELP_TEST       = "|cffffd100/grimorio test|r - key name test (helps build your keyboard layout)",
  HELP_LANG       = "|cffffd100/grimorio lang es / en / auto|r - change the addon language",
  LANG_SET        = "Language: %s",
  LANG_NAME_enUS  = "English",
  LANG_NAME_esMX  = "Español",
  LANG_AUTO       = "automatic (%s)",
  IN_COMBAT       = "Can't do that in combat. Try again when combat ends.",
  COMBAT_CLOSED   = "Combat started: test paused. Your progress is kept.",

  -- Key test
  PROBE_TITLE     = "Grimorio - Key test",
  PROBE_INTRO     = "Press the key shown below. If your keyboard doesn't have it, click Skip.",
  PROBE_STEP      = "Step %d of %d",
  PROBE_PRESS     = "Press:",
  PROBE_GOT       = "WoW calls it: %s",
  PROBE_SKIP      = "Skip",
  PROBE_FINISH    = "Finish",
  PROBE_CLOSE     = "Close",
  PROBE_FREE_TITLE= "Now press every key on your keyboard",
  PROBE_FREE_INTRO= "One by one, row by row, left to right: F1-F12, numbers, letters, Insert, Home, Page Up, arrows... Mouse side buttons and the wheel count too. Click Finish (or press Esc) when you're done.",
  PROBE_FREE_COUNT= "Keys recorded: %d",
  PROBE_DONE_TITLE= "Test complete!",
  PROBE_DONE_TEXT = "Type |cffffd100/reload|r so WoW saves the results, then tell Hermes it's done.",
  PROBE_DONE_CHAT = "Key test saved. Type |cffffd100/reload|r to write it to disk.",

  -- Hints for each guided key (where it sits on the keyboard)
  HINT_PIPE       = "left of the 1 (shift gives °)",
  HINT_APOS       = "right of the 0 (shift gives ?)",
  HINT_IQUEST     = "left of Backspace (shift gives ¡)",
  HINT_ACUTE      = "right of the P (shift gives ¨)",
  HINT_PLUS       = "right of ´ (shift gives *)",
  HINT_NTILDE     = "right of the L",
  HINT_LBRACE     = "right of the Ñ (shift gives [)",
  HINT_RBRACE     = "next to Enter (shift gives ])",
  HINT_LESS       = "right of the left Shift (shift gives >)",
  HINT_COMMA      = "right of the M",
  HINT_PERIOD     = "right of the comma",
  HINT_MINUS      = "left of the right Shift",
  HINT_ALTGR      = "right of the space bar",
  HINT_RCTRL      = "bottom-right corner",
  HINT_MENU       = "between AltGr/Fn and right Ctrl",
  HINT_CAPS       = "left of the A",
}
