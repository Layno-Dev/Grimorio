# Changelog

All notable changes to Grimorio are documented here. Format based on [Keep a Changelog](https://keepachangelog.com/), versions follow [SemVer](https://semver.org/).

## [Unreleased]
### Added
- **The book** (`/grimorio`, or a key under *Key Bindings → AddOns*): a large black-and-gold window with your keyboard on the left page and key details on the right.
- Latin American Spanish ISO TKL layout (88 keys, modeled on the Redragon Kumara K552), with key names verified in-game.
- Every key shows what it does today: icon + name for action-bar slots, spells, items and macros (gold), game functions (blue), free keys (grey). Keys WoW can't detect (Scroll Lock, Pause) are greyed out.
- Layer bookmarks: Normal, Shift, Ctrl, Alt. Clicking a modifier key on the drawing switches the layer too.
- Keys bound to empty action-bar slots get their own dim-gold color. Game functions show a muted classic icon. 1-unit keys show icon + color only (details on hover); keys are 44 px.
- Spellbook sounds, live refresh when bindings or action bars change, and an in-book language button.
- Key test (`/grimorio test`): records the exact key names WoW reports for your keyboard (guided special keys + free capture of every key, mouse buttons and wheel). Results are saved in `GrimorioDB.probe`.
- Language system: English and Spanish, auto-detected from the client, switchable live with `/grimorio lang es|en|auto`.
- Repository setup: README (EN/ES), license, changelog.
