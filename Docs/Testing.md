# Testing Hivebar

Run `swift test` without a live menu bar. CI tests geometry, insertion order, preference migration, hotkey configuration, input source labels, and timers. These are not end-to-end tests of macOS rearranging items.

## Manual checks

Use a test account when possible. Quit other menu bar managers. Record the original order. Do not move anything if the target is obstructed or you are using the mouse for another task.

1. Install the app. On first launch, check that the permission explanation appears. Deny access, then grant it and refresh. Verify English and Simplified Chinese.
2. Click the dots, use Control–Option–H and open the strip. Check that filled dots become hollow and return on dismissal. Check the two-second leave delay and independent timer. Double-click the empty space to the left.
3. Use a movable item. Move it from each section to both others. Test forward and backward insertion within each row. Compare the physical menu bar with Settings after each move. Check for unintended changes to other items. Restore the original order.
4. Try a built-in notched display and a larger active external display. Switch Spaces, unplug the external display and refresh. Do not treat a successful API call as proof of physical placement.
5. Open an item from the strip and search. Confirm the native menu opens. Change input sources. Test shortcut conflicts, login registration and revocation of Accessibility. Quit and verify the hidden items return where space permits.
6. Check the ZIP and DMG in a clean account. Verify `shasum -a 256 -c SHA256SUMS.txt`, `codesign --verify --strict` and the expected architecture. Document Gatekeeper results separately from local signature integrity.
