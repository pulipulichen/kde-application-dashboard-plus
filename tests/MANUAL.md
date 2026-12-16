# Desktop acceptance checks (Kubuntu 24.04 / Plasma 5.27 / X11)

1. Confirm Chinese input works in another Qt application with the same IME.
2. Add Plus to two panels, preferably on separate screens. Open one: the
   first Favorite should be highlighted; the search field must NOT have a cursor.
   Press arrow keys to navigate favorites without focusing the search field.
   With no application favorites, the first system favorite should be selected.
3. Start typing from a selected favorite. The first printable key must move
   focus to the search field AND appear in the query (no dropped first letter).
   Compose a Chinese query with several syllables. Preedit text and candidates
   should be visible. Space/Enter must select a candidate without starting an app.
   Continue composing while results arrive: the editor must keep focus.
4. Paste Chinese text; clear it with the clear button; enter English and mixed
   Chinese/English queries. Existing KRunner matching determines available results.
5. Press Down or Tab from search, navigate results, and press Enter to launch.
   Reopen and verify the first Favorite is selected again. Type a query, then
   press Enter directly in the editor to launch the first result.
   Return from the first row using Up, then switch to Chinese input again.
6. Open instance A, then instance B: only B may remain visible. Repeat rapidly.
7. Open A on desktop 1, switch to desktop 2: A closes. Open B, return to desktop
   1, reopen A: no old window should remain or pull you to another desktop.
8. Repeat on both screens; the dashboard must use the launching panel's screen.
9. Verify favorites, categories, widget adding, context menus and the configured
   launcher keyboard shortcut. Check desktop/vertical-panel placement if used.
10. Verify Escape cancels composition first, then clears a committed query, then
    closes the launcher. Verify the original KDE launcher remains available.
11. Check UI in en_US, zh_TW, zh_CN and ja_JP. Update and let update.sh
    restart Plasma Shell before testing the changed native binary; a session
    restart may still be necessary if the plugin is already loaded. Remove only
    Plus with uninstall.sh.

Automated IME tests inject Qt preedit/commit events; they cannot certify an actual
Fcitx/IBus candidate popup or the user's environment variables and IME modules.

## Virtual desktop header

1. Open the dashboard on two desktops. Verify that each header matches KDE
   System Settings and starts at the Favorites heading's left edge. Rename
   the active desktop externally and verify that the open dashboard updates.
2. Hover over the name and icon. Verify that the header stays transparent,
   hover buttons do not move Search, and a long name is elided with a tooltip.
3. Click the name or pencil. Verify all text is selected and that arrows and
   IME typing stay in the editor. Test Enter, Escape, and an outside click.
   Save spaces only and confirm that KDE restores the default name while
   the custom icon stays in place.
4. Add, replace and remove an icon without changing the name. Verify that
   the same icon can be selected for two desktops and that cancel preserves
   the original choice.
5. Test reset with a custom name, an icon only, and both. Cancel once, then
   confirm and verify that only the target desktop is reset and that the
   Reset button disappears when both values are default.
6. Switch desktops during edits, in the chooser, and with Reset open. The
   dashboard closes. Reopen it and verify that no operation changed the
   other desktop.
7. Disable and re-enable Show virtual desktop name in the launcher's General
   settings. Confirm the whole header is hidden when disabled and that names,
   icons and this setting survive a Plasma Shell restart.
