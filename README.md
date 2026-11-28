# TouchKeys

A macOS menu-bar prototype for typing on the lower half of an Apple trackpad. The six rows follow the positions and widths in IMG_5451.heic, including the narrow Up and Down keys. The top half passes native pointer events through.

## Try it

1. Run `make test` with the macOS Command Line Tools installed, then `make run`. Look for **TK Off** in the menu bar.
2. Choose **Preview touches**. Touch keys in the lower half and check the key names in the menu bar. Preview sends no keystrokes.
3. Open a blank TextEdit document and choose **Enable typing**. Allow TouchKeys under **System Settings → Privacy & Security → Accessibility** when prompted. Relaunch if needed.
4. Tap and release a lower-half key within 450 ms. Sliding off the key cancels it. Tap a modifier, then a key for shortcuts or uppercase. Tap the same modifier again to clear it.
5. Hold the top-left corner for 650 ms and release to toggle typing. The active corner spans 10% of each dimension. The menu also offers **Disable typing** and **Quit**.

Select your preferred Zhuyin or Cangjie input source in macOS. TouchKeys emits physical key codes. The 中/英 position sends Control-Space, which depends on the configured input-source shortcut. The top row sends F1–F12. Eject is reserved.

## Hardware milestone

The backend opens the default device through Apple's private MultitouchSupport framework. Device and macOS release compatibility require hands-on verification. Reconnect the desired trackpad and relaunch if the menu reports it unavailable. See the [ABI reference](https://github.com/calftrail/TrackMagic/blob/master/MultitouchSupport.h).

macOS delivers processed pointer events separately from raw contacts. The prototype filters motion, left clicks, and scrolling while only lower-half contacts are active, with a brief allowance for delayed tap-to-click events on release. When an upper contact is present it gives native pointing priority. Event timing, gestures, and simultaneous use of another pointing device can affect isolation.

For the first physical check, put the caret in TextEdit and move the pointer over a different line. Tap A in the lower half and check for one character at the caret with no click or pointer jump. Then point, scroll, and drag from the upper half. Repeat with one finger in each half and note any unintended gesture or pointer movement. Check the hold-to-toggle twice and verify full-pad pointing after disabling typing.

## Git and verification

The repository tracks source, build instructions, and regression tests. Build products stay under build/. Use `git status` for current changes and `git log --oneline` for milestones. Automated checks cover key geometry, contact recognition, the corner toggle, modifier state, and the mixed-contact filter decision. Physical event routing and input-method behavior need a live session.
