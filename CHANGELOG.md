# Changelog

All notable changes to Grimorio are documented here. Format based on [Keep a Changelog](https://keepachangelog.com/), versions follow [SemVer](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-11-30
First playable release: Phase 1 complete.

### Added
- **Phase 1b: choose what goes on a key.** Click a key and the right page shows a picker with tabs (Spells, Items, Macros, Mounts, Game) and a search box. Click an entry to bind it.
- Spells are bound by name without rank (always your best rank). Items list only usable ones (potions, food, hearthstone, trinkets). Mounts list favorites first.
- Each entry shows if it's already on this key (✓) or on another key.
- Confirmation before replacing a key that already does something; no prompt for free keys or empty bar slots. "Leave free" button to unbind.
- Combat-safe: changes made in combat are queued and applied when combat ends.
- Uses WoW's native bindings, so your keys keep working even without Grimorio.

### Fixed
- "Leave free" button and search box placeholder now follow the addon language.

## [0.1.0-alpha.1] - 2026-11-30
### Added
- **The book** (`/grimorio`, or a key under *Key Bindings → AddOns*): a large black-and-gold window with your keyboard on the left page and key details on the right.
- Latin American Spanish ISO TKL layout (88 keys, modeled on the Redragon Kumara K552), with key names verified in-game.
- Every key shows what it does today: icon + name for action-bar slots, spells, items and macros (gold), game functions (blue), free keys (grey). Keys WoW can't detect (Scroll Lock, Pause) are greyed out.
- Layer bookmarks: Normal, Shift, Ctrl, Alt. Clicking a modifier key on the drawing switches the layer too.
- Keys bound to empty action-bar slots get their own dim-gold color. Icons fill near-square keys (lightly cropped); long keys (Space, Tab, Shift, Enter...) get a square icon instead of a stretched strip, with a dark fade behind the key letter. Your actions show full-color icons; featured game functions (map, bags, spellbook, jump...) show a muted blue icon; repetitive ones (movement, party targets, chat, camera) stay plain blue. Text only on keys 2 units wide or more; keys are 44 px.
- Spellbook sounds, live refresh when bindings or action bars change, and an in-book language button.
- Key test (`/grimorio test`): records the exact key names WoW reports for your keyboard (guided special keys + free capture of every key, mouse buttons and wheel). Results are saved in `GrimorioDB.probe`.
- Language system: English and Spanish, auto-detected from the client, switchable live with `/grimorio lang es|en|auto`.
- Repository setup: README (EN/ES), license, changelog.
