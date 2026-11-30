-- Grimorio - Textos en español (latinoamericano). Lo que falte cae en inglés.
local _, ns = ...
ns.locales = ns.locales or {}

ns.locales.esMX = {
  -- General
  LOADED          = "v%s cargado. Escribe |cffffd100/grimorio|r para ver la ayuda.",
  HELP_HEADER     = "Comandos:",
  HELP_TEST       = "|cffffd100/grimorio test|r - prueba de teclas (ayuda a armar tu teclado)",
  HELP_LANG       = "|cffffd100/grimorio lang es / en / auto|r - cambia el idioma del addon",
  LANG_SET        = "Idioma: %s",
  LANG_NAME_enUS  = "English",
  LANG_NAME_esMX  = "Español",
  LANG_AUTO       = "automático (%s)",
  IN_COMBAT       = "No se puede en combate. Inténtalo cuando termine.",
  COMBAT_CLOSED   = "Entraste en combate: prueba en pausa. Tu avance queda guardado.",

  -- Prueba de teclas
  PROBE_TITLE     = "Grimorio - Prueba de teclas",
  PROBE_INTRO     = "Presiona la tecla que aparece abajo. Si tu teclado no la tiene, haz clic en Saltar.",
  PROBE_STEP      = "Paso %d de %d",
  PROBE_PRESS     = "Presiona:",
  PROBE_GOT       = "WoW la llama: %s",
  PROBE_SKIP      = "Saltar",
  PROBE_FINISH    = "Terminar",
  PROBE_CLOSE     = "Cerrar",
  PROBE_FREE_TITLE= "Ahora presiona todas las teclas de tu teclado",
  PROBE_FREE_INTRO= "Una por una, fila por fila, de izquierda a derecha: F1-F12, números, letras, Insert, Inicio, RePág, flechas... Los botones laterales y la rueda del mouse también cuentan. Haz clic en Terminar (o presiona Esc) cuando acabes.",
  PROBE_FREE_COUNT= "Teclas registradas: %d",
  PROBE_DONE_TITLE= "¡Prueba completa!",
  PROBE_DONE_TEXT = "Escribe |cffffd100/reload|r para que WoW guarde los resultados y avísale a Hermes.",
  PROBE_DONE_CHAT = "Prueba de teclas guardada. Escribe |cffffd100/reload|r para escribirla en el disco.",

  -- Pistas de cada tecla guiada (dónde está en el teclado)
  HINT_PIPE       = "a la izquierda del 1 (con Shift da °)",
  HINT_APOS       = "a la derecha del 0 (con Shift da ?)",
  HINT_IQUEST     = "a la izquierda de Retroceso (con Shift da ¡)",
  HINT_ACUTE      = "a la derecha de la P (con Shift da ¨)",
  HINT_PLUS       = "a la derecha de ´ (con Shift da *)",
  HINT_NTILDE     = "a la derecha de la L",
  HINT_LBRACE     = "a la derecha de la Ñ (con Shift da [)",
  HINT_RBRACE     = "junto al Enter (con Shift da ])",
  HINT_LESS       = "a la derecha del Shift izquierdo (con Shift da >)",
  HINT_COMMA      = "a la derecha de la M",
  HINT_PERIOD     = "a la derecha de la coma",
  HINT_MINUS      = "a la izquierda del Shift derecho",
  HINT_ALTGR      = "a la derecha de la barra espaciadora",
  HINT_RCTRL      = "esquina inferior derecha",
  HINT_MENU       = "entre AltGr/Fn y Ctrl derecho",
  HINT_CAPS       = "a la izquierda de la A",
}
