# TouchKeys

TouchKeys turns half of an Apple trackpad into a six-row keyboard and leaves the other half available for pointing. A paper overlay shows where to tap. TouchKeys sends macOS key events to the active app, so you can type in TextEdit, enter punctuation, or use keyboard shortcuts.

| Layout 1 fitted to a Magic Trackpad 2 | Typing with the paper overlay |
| --- | --- |
| <img src="docs/media/touchkeys-trackpad.jpg" width="520" alt="Printed English and Chinese keys cover the lower half of the trackpad, with cursor control above."> | <a href="https://raw.githubusercontent.com/sinbadachen/TouchKeys/main/docs/media/touchkeys-demo.mp4"><img src="docs/media/typing-preview.gif" width="220" alt="Video preview showing a finger tapping the printed keys while text appears on the Mac."></a> |

[Watch or download the full demonstration (MP4, 22 seconds)](https://raw.githubusercontent.com/sinbadachen/TouchKeys/main/docs/media/touchkeys-demo.mp4).

**Keyboard languages:** English, Chinese (Zhuyin/Cangjie), Japanese (Romaji), Korean (2-Set), Thai, Hindi, Spanish, Arabic, French, and Bengali. Each language has an upper-half and a lower-half overlay.

| Layout | Keyboard | Pointer | Hold to toggle typing |
| --- | --- | --- | --- |
| 1 | Lower half | Upper half | Top-left corner |
| 2 | Upper half | Lower half | Top-right key in the Eject position |

**Compatibility.** The downloadable builds target macOS 13 or later. The external Magic Trackpad 2 is the reference device, and its 160 × 114.9 mm surface matches the paper templates. The Apple silicon build was cross-compiled on Intel. Trackpad input uses Apple's private MultitouchSupport framework, so behavior on other devices and macOS versions needs hands-on verification.

## Install

1. Open [TouchKeys releases](https://github.com/sinbadachen/TouchKeys/releases). Download `TouchKeys-Apple-silicon.zip` for an M-series Mac or `TouchKeys-Intel.zip` for an Intel Mac. **About This Mac** identifies your chip or processor.
2. Unzip the archive, drag the app into **Applications**, and launch that copy. Look for **TK Off** in the menu bar. These builds are locally signed and have no Apple notarization.
3. Select your layout and choose **Preview touches**. Tap the keyboard half and check the key names in the menu bar. You can try this before granting typing access.

## Choose a keyboard language

Choose **Keyboard language** in the TouchKeys menu, then choose your trackpad layout. **Open printable layout…** opens the matching language and orientation. Both layouts share the same physical key positions and four calibration marks for every language.

TouchKeys sends key events through the selected macOS input source, including composition and candidate selection. If TouchKeys asks you to add a source, open **System Settings → Keyboard → Text Input → Edit**, add the source below, then select the language again in TouchKeys. The English/Chinese overlay supports either English or your preferred Zhuyin/Cangjie source through the macOS input menu.

| Language | macOS input source or method | Example |
| --- | --- | --- |
| Japanese | Japanese – Romaji, Hiragana mode | Type `ka` for か. Use Space to convert and Return to confirm. |
| Korean | 2-Set Korean | Type ㅎ, ㅏ, ㄴ in sequence to compose 한. |
| Thai | Thai | The English A position types ฟ. |
| Hindi | Hindi – Standard | The English K position types क. |
| Spanish | Spanish | The English semicolon position types ñ. |
| Arabic | Arabic | The English A position types ش. |
| French | French | The English Q position types A on AZERTY. |
| Bengali | Bangla – Standard | The English K position types ক. |

The overlays show the base and Shift layers. A dotted circle makes a combining mark visible on paper. The system input source handles accents, vowel signs and joined characters while typing.

## Print and calibrate

![Cut the solid outline with all five tabs attached. Center the paper on the Magic Trackpad 2 glass. Fold each tab down over the edge, then inward underneath.](docs/media/fit-overlay.svg)

1. Choose **Open printable layout…** in TouchKeys, or download the [Layout 1 overlay](Templates/TouchKeys-Magic-Trackpad.pdf) or [Layout 2 overlay](Templates/TouchKeys-Magic-Trackpad-Layout-2.pdf).
2. Print on US Letter paper in landscape at **100% / Actual Size**. Measure the 50 mm line with a ruler before cutting.
3. Cut around the solid outer perimeter, keeping the five tabs attached. Align the keyboard face with the glass. Fold each tab down at its first dashed line and under the trackpad at its second.
4. Choose **Calibrate printed layout…**. Tap and release each numbered dot in the order shown in the menu bar. After the fourth tap, a successful calibration returns you to Preview. If the taps disagree, the sequence restarts.
5. Check several keys in Preview. The app remembers your layout and saves its calibration separately. Recalibrate when the paper shifts, or use **Reset calibration** to return the selected layout to its default mapping.

## Type and point

Open a blank TextEdit document and choose **Enable typing**. When prompted, grant the copy in Applications access under **System Settings → Privacy & Security → Accessibility**. **TK On** indicates typing is enabled.

- Tap and release a key to type once. Hold a typing key, Delete, or an arrow to repeat using the Mac’s **Delay until repeat** and **Key repeat rate** in System Settings → Keyboard. Lift your finger or slide off the key to stop.
- Hold either printed Shift key and tap another key. For example, Shift and `/` produce `?` with the US input source. You can tap several keys while holding Shift.
- For a one-handed shortcut, tap a modifier and then the key. For example, tap Command, then C to copy a selection. Tap a latched modifier again to clear it.
- Choose a Zhuyin or Cangjie input source in macOS to use the Chinese legends. The 中/英 position sends Control-Space and depends on your macOS input-source shortcut.
- The top row follows the photographed Apple keyboard. F1/F2 adjust display brightness, F3 opens Mission Control, and F4 opens Launchpad (or Applications on Macs without Launchpad). F7–F9 select previous, play/pause, and next. F10 mutes, and F11/F12 adjust volume. Hold brightness or volume to change it continuously. Brightness and audio controls depend on the selected hardware.
- Tap the printed **Fn**, then a function-row key for its standard F-key. F5 and F6 always send their ordinary function keys. Layout 1 includes media Eject for supported drives. Layout 2 uses that position for TouchKeys On/Off.
- Use the pointer half for native pointing and scrolling. Hold the selected layout's toggle for about two-thirds of a second and release to return to full-pad pointing. You can also choose **Disable typing** or **Quit** in the menu.

## Troubleshooting

**The menu bar icon disappeared.** Open TouchKeys from Applications after quitting it.

**macOS keeps asking for Accessibility access.** Quit any copy running from Downloads or a build folder. In Accessibility settings, remove the old TouchKeys entry, add the installed app from Applications, enable it, and relaunch that copy. A new locally signed build may need fresh approval.

**Preview shows the wrong keys or no input.** Confirm that the menu selection matches the printed layout and recalibrate. If TouchKeys reports that the trackpad is unavailable, reconnect it and relaunch. The app opens the system's default multitouch device.

**A tap also moves the pointer.** First test a single tap with the pointer over a different line in TextEdit. TouchKeys gives native pointing priority when both halves have active contacts. Gesture timing and another pointing device can affect isolation.

## Build from source

On a Mac with Apple's Command Line Tools installed, clone this repository and run the following commands from its root.

```sh
make test           # Build for the host Mac and run layout and gesture tests
make run            # Launch the host build
make apple-silicon  # Build the native arm64 app for macOS 13 or later
```

The app bundles are written to `build/`. Tests simulate taps, held Shift, zone selection, the toggle, and calibration. Physical cursor behavior and paper fit need a trackpad.
