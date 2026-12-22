# sonorus

Synced lyrics for the song you're playing, floating above your other windows, in the menu bar and below the notch, with a now-playing card in the corner. A native macOS 26 app with no login.

## Build and run

Needs Apple's command line tools (`xcode-select --install`), not Xcode.

```sh
Scripts/build-app.sh
open build/Sonorus.app
```

To install it in Applications instead, so Spotlight and Launchpad find it, run `Scripts/install.sh`.

If the menu bar is too full to show Sonorus, click its Dock icon, or open it again from Spotlight or Applications. That brings up its settings window, which has everything the menu has. Right-clicking the Dock icon turns the card and the floating lyrics on and off. Settings can also hide the Dock icon and open Sonorus at login.

The first time, macOS asks whether Sonorus may control Spotify, and the same for Music. It only uses this to read the current song and position.

To work on the looks without playing music, run the demo song. Quit Sonorus first if it's open.

```sh
open build/Sonorus.app --args --demo
```

Run the tests with `Scripts/test.sh`.

## Where things are

| To change | Look in |
| --- | --- |
| What can be styled, the starting look and the ready-made styles | `Sources/Sonorus/LyricStyle.swift` |
| The app icon (then run `Scripts/make-icon.sh`) | `Scripts/make-icon.swift` |
| The settings window | `Sources/Sonorus/SettingsView.swift`, `AppSettings.swift` |
| The floating line | `Sources/Sonorus/LyricPill.swift`, `FloatingLyricView.swift`, `FloatingPanel.swift` |
| The now-playing card | `Sources/Sonorus/NowPlayingCard.swift`, `CardOptions.swift`, `CardPanel.swift` |
| The notch | `Sources/Sonorus/NotchPanel.swift` |
| The menu | `Sources/Sonorus/MenuContent.swift` |
| Which line shows when | `Sources/Sonorus/AppModel.swift` |
| Reading Spotify and Apple Music | `Sources/Sonorus/ScriptedPlayer.swift` |
| Translation | `Sources/Sonorus/LyricsTranslator.swift` |
| Finding and saving lyrics | `Sources/SonorusCore` |

Lyrics come from [LRCLIB](https://lrclib.net), which is sent the song's title, artist, album and length. Spotify album covers are loaded from the link Spotify gives for them. They are saved in `~/Library/Application Support/Sonorus/Lyrics`.

Translation uses the translator built into macOS. Each language has to be downloaded once: play a song in it, then choose Download in the Sonorus menu.

## Version 1

- [x] Floating line with Spotify
- [x] Lyrics in the menu bar
- [x] Apple Music
- [x] Indonesian translation, on this Mac
- [x] Lyrics at the notch
- [x] Settings: font, size, text colour, background and opacity

## Version 2

- [x] Ready-made styles, and text opacity next to background opacity
- [x] Settings window with a sidebar and a live preview
- [x] Now-playing card: cover, song, artist, album and progress
- [x] Lyrics in the card like Spotify's, previous/play/next buttons, a switch for each part, moved and resized by dragging like a window
- [x] Close button on the card; click a lyric line or the progress bar to jump there

Parts are adapted from Lyric Fever. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
