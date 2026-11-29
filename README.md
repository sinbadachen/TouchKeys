# TouchKeys

A macOS menu-bar prototype for typing on either half of an Apple trackpad. The six rows follow the positions and widths in IMG_5451.heic, including the narrow Up and Down keys. Choose **Layout 1 · Keyboard below** or **Layout 2 · Keyboard above** in the menu. The other half handles pointing. TouchKeys remembers the selection and stores a separate calibration for each layout.

## Try it

1. Run `make test` with the macOS Command Line Tools installed, then `make run`. Look for **TK Off** in the menu bar.
2. Choose **Preview touches**. Touch keys in the selected keyboard half and check the key names in the menu bar. Preview sends no keystrokes.
3. Open a blank TextEdit document and choose **Enable typing**. Allow TouchKeys under **System Settings → Privacy & Security → Accessibility** when prompted. Relaunch if needed.
4. Tap and release a key within 450 ms. Sliding off the key cancels it. Hold either Shift while tapping one or more keys for shifted punctuation or uppercase. Tap a modifier, then a key for shortcuts or uppercase. Tap the same modifier again to clear it.
5. Hold **TouchKeys On/Off** for 650 ms and release. Layout 1 uses the top-left corner. Layout 2 uses the former Eject position at the right end of the function row. The menu also offers **Disable typing** and **Quit**.

Select your preferred Zhuyin or Cangjie input source in macOS. TouchKeys emits physical key codes. The 中/英 position sends Control-Space, which depends on the configured input-source shortcut. The top row sends F1–F12. Layout 1 reserves Eject.

## Hardware milestone

The backend opens the default device through Apple's private MultitouchSupport framework. Device and macOS release compatibility require hands-on verification. Reconnect the desired trackpad and relaunch if the menu reports it unavailable. See the [ABI reference](https://github.com/calftrail/TrackMagic/blob/master/MultitouchSupport.h).

macOS delivers processed pointer events separately from raw contacts. The prototype filters motion, left clicks, and scrolling while only keyboard-half contacts are active, with a brief allowance for delayed tap-to-click events on release. When a pointer-area contact is present it gives native pointing priority. Event timing, gestures, and simultaneous use of another pointing device can affect isolation.

For the first physical check, put the caret in TextEdit and move the pointer over a different line. Tap A on the keyboard and check for one character at the caret with no click or pointer jump. Then point, scroll, and drag from the pointer half. Repeat with one finger in each half and note any unintended gesture or pointer movement. Check the hold-to-toggle twice and verify full-pad pointing after disabling typing.

## Git and verification

The repository tracks source, build instructions, and regression tests. Build products stay under build/. Use `git status` for current changes and `git log --oneline` for milestones. Automated checks cover key geometry, contact recognition, the corner toggle, modifier state, and the mixed-contact filter decision. Physical event routing and input-method behavior need a live session.

## Print and calibrate the overlay

Open **Open printable layout…** in the menu to open the selected layout, or use the US Letter PDFs for [Layout 1](Templates/TouchKeys-Magic-Trackpad.pdf) and [Layout 2](Templates/TouchKeys-Magic-Trackpad-Layout-2.pdf). The outline is 160 × 114.9 mm for the connected Magic Trackpad 2. Print at 100%, check the 50 mm reference with a ruler, cut around the solid outer perimeter, and align the face on the glass. On each tab, fold down at the first dashed line and under at the second. Print in landscape. The corner radius is approximate. The grid and printed target centers come from the same geometry as the touch recognizer.

Choose **Calibrate printed layout…**. Tap and release the center dots in menu-bar order using one finger. The first three dots align translation, scale, and rotation or skew. The fourth checks the fit. When calibration succeeds, the app saves it across launches and enters Preview. Test a few paper keys, then enable typing. If the dots disagree, the sequence restarts and keeps the previous alignment. Use **Cancel calibration** to abandon a run or **Reset calibration** to restore the default mapping. Recalibrate if the paper shifts or you switch trackpads.
