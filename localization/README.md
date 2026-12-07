# Interface languages

The prototype supports English (`en`) and Georgian (`ka`). English is the first-launch default. **F8** or the HUD's **English / ქართული** button switches language immediately, including an open dialogue or journal. The choice is saved in `user://settings.cfg`; story discoveries remain in their existing separate save file. Startup does not write settings. If the settings file cannot be written, the selected language still works for the session.

`messages.csv` contains current interface, dialogue, journal, objective, and equipment display strings. `weapon_parts.csv` contains researched weapon terminology. The first column is the exact English message ID; remaining columns are locales. Presentation calls `tr()` without modifying shared Resources or IDs. Existing English source dialogue stays in its authored `.tres` files; translating it does not change the plot or award discoveries.

For another language, add a locale column to the CSV files, import them in Godot, register the generated `.translation` files in `project.godot`, and add the code to `SUPPORTED_LOCALES` in `manager.gd`. Add a bundled font fallback when that script is not covered. Recheck wrapping, every open modal, keyboard focus, placeholders such as `%s`/`%d`, and names with the author. Georgian wording is a working translation for author review.

## Font provenance

Godot 4.7.2's built-in Open Sans font was checked and lacks Georgian glyphs. The unmodified **Noto Sans Georgian Regular 2.001** font is therefore included as an explicit fallback. The Latin font remains unchanged. The binary was copied from the installed Noto core font distribution and its embedded name table identifies copyright 2019 Google LLC. `fonts/OFL.txt` carries the SIL Open Font License 1.1. No locally installed font is required by the exported game.

Upstream font project and license: https://github.com/notofonts/georgian

Use Georgian's standard locale code **`ka`**, not `ge`. All text files are UTF-8. Input action names, resource paths, item IDs, discovery IDs, and saved JSON keys are language-neutral and must not be translated.

Game settings (F1) use the same bilingual catalogue and font. Gameplay key hints are formatted from the live InputMap. The game preferences are saved separately in `user://game_settings.cfg`; changing them does not alter language or journal data.
