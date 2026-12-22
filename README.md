<p align="center">
  <img src="Support/AppIcon.png" width="128" alt="Sonorus icon">
</p>

<h1 align="center">Sonorus</h1>

<p align="center">
  <b>Synced lyrics for Spotify and Apple Music on your Mac.</b><br>
  Floating above your windows, in the menu bar, below the notch and in a now-playing card.<br>
  No account, no login, nothing to sign up for.
</p>

<p align="center">
  <img src="docs/images/hero.jpg" alt="Sonorus showing the same lyric line in the menu bar, below the notch, in the now-playing card and floating at the bottom of the screen">
</p>

## Features

- **Lyrics that follow the song.** Each line appears as it is sung, a moment early so you can sing along.
- **Show them wherever you like.** Switch each place on or off:
  - a line floating above all your windows, which you can drag anywhere
  - in the menu bar
  - below the notch, joined to it like part of the screen
  - in a now-playing card
- **A now-playing card** with the cover, song, artist, album, progress bar, play controls and lyrics that glide along as the song plays. The line being sung stays in the middle, and the others fade the further they are from it, as in Spotify and Apple Music.
  - Move it by dragging. Resize it by dragging its edges or corners, like any window.
  - The layout fits the size: a small card shows only the lyrics.
  - **Click a lyric line** to play the song from there, or click the progress bar to jump.
  - **Scroll the lyrics** with the trackpad or mouse wheel to read ahead or back. Click **Sync** to return to the line being sung, or wait a few seconds and they return by themselves.
  - Lines, buttons and the progress bar light up under the pointer.
  - Close it with the ✕ that appears in its top-left corner when you point at it.
- **Indonesian translation** under each line, done by the translator built into macOS. Lyrics never leave your Mac for this.
- **Your own look.** Five ready-made styles, or choose the font, size, text colour, background colour, opacity and a shadow or glow.
- **Works with Spotify and Apple Music**, and follows whichever one is playing.
- **Private.** No login, no analytics. See [Privacy](#privacy).

### The now-playing card at three sizes

<p align="center"><img src="docs/images/card-layouts.jpg" alt="The card large with everything, shorter with the buttons beside the song name, and small with lyrics only"></p>

### Ready-made styles

Glass, Midnight, Paper, Clear and Neon. Each one is a starting point you can change further.

<p align="center"><img src="docs/images/styles.jpg" alt="The five styles: Glass, Midnight, Paper, Clear and Neon"></p>

### Settings with a live preview

| Lyrics | Now Playing |
| --- | --- |
| <img src="docs/images/settings-lyrics.png" alt="The Lyrics settings page: style, font, size, colours and opacity"> | <img src="docs/images/settings-now-playing.png" alt="The Now Playing settings page: a preview of the card and a switch for each part of it"> |

The pictures use a made-up demo song. They are drawn from Sonorus's own views.

## Requirements

- macOS 26 Tahoe or later
- The Spotify desktop app, or the Music app
- An internet connection to find lyrics. Songs you have played before work offline.

## Install

Sonorus isn't on the App Store or in Homebrew yet, so you build it on your Mac. It takes about a minute and does not need Xcode.

1. Install Apple's command line tools, if you don't have them:

   ```sh
   xcode-select --install
   ```

2. Download Sonorus and install it in Applications:

   ```sh
   git clone https://github.com/DaffaJatmiko/sonorus.git
   cd sonorus
   Scripts/install.sh
   ```

   Sonorus opens by itself when it's done. Later you can open it from Spotlight, Launchpad or Applications.

To update, run `git pull` and then `Scripts/install.sh` again in the same folder. Your settings are kept.

### If someone sent you a copy of the app

The app isn't signed by Apple, so macOS blocks it the first time:

1. Move `Sonorus.app` to Applications and open it. macOS says it can't check the app.
2. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to Sonorus.

A copy built on an Apple silicon Mac only runs on Apple silicon Macs. On an Intel Mac, build it yourself with the steps above.

## Getting started

1. **Play a song** in Spotify or Music.
2. **Click Allow** when macOS asks whether Sonorus may control Spotify (or Music). Sonorus only uses this to read the song and its position, and to send play, pause, next, previous and jumps when you use the card's controls.
3. The lyrics appear. Sonorus lives in the **menu bar** (the ♪ icon) and the **Dock**.

### Everyday use

| To… | Do this |
| --- | --- |
| Open settings | Click the Dock icon, or choose **Settings…** from the ♪ menu |
| Turn a place on or off | Use the switches in the ♪ menu or **Settings → Lyrics**. Right-clicking the Dock icon has switches for the card and the floating line. |
| Move the floating lyrics | Choose **Move Lyrics**, drag the line, then choose **Done Moving**. It snaps to the middle of the screen. |
| Move the card | Drag it |
| Resize the card | Drag any edge or corner |
| Jump in the song | Click a lyric line in the card, or click or drag its progress bar |
| Read ahead or back | Scroll over the card's lyrics. Click **Sync** to return to the line being sung. |
| Close the card | Point at it and click the ✕ in its top-left corner. Bring it back from the ♪ menu, the Dock menu or Settings. |
| Change how it looks | **Settings → Lyrics** for styles, fonts and colours. **Settings → Now Playing** for the parts of the card. |
| Translate to Indonesian | Turn on **Indonesian Translation** in the ♪ menu or **Settings → Translation** |
| Start Sonorus with your Mac | **Settings → General → Open at login** |

**Menu bar too full?** When there's no room, macOS hides the ♪ icon. Everything in that menu is also in the settings window, which opens when you click the Dock icon.

**Translation:** each song language has to be downloaded once. When a song needs a language you don't have yet, Sonorus offers to download it. The download takes a few minutes, and the song is translated when it finishes. Indonesian songs are not translated.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| "Spotify isn't answering" | Quit Spotify and open it again. |
| No lyrics show up | Check that the switch for that place is on. If the card says *No lyrics for this song*, LRCLIB doesn't have timed lyrics for it yet. |
| Sonorus isn't allowed to read Spotify or Music | Open **System Settings → Privacy & Security → Automation**, find Sonorus and turn on Spotify and Music. |
| Lyrics are early or late | The timing comes from LRCLIB and can be off for some recordings, especially live or remastered versions. |
| The card disappeared | It hides while nothing is playing. If you closed it, turn on **Now-Playing Card** in the ♪ menu, the Dock menu or Settings. |

## How it works

1. Sonorus asks Spotify or Music, through AppleScript on your Mac, which song is playing and how far in it is.
2. It looks up timed lyrics on [LRCLIB](https://lrclib.net), a free and open lyrics database. Every line has a start time, such as `[00:42.10]`.
3. It shows the line whose time has come, and checks the position every couple of seconds so it keeps up when you skip.

Other lyrics apps ask you to log in to Spotify because they take lyrics from Spotify itself. Sonorus uses LRCLIB instead, so it never needs your account. The trade-off is that a few newer or less known songs may not have lyrics yet.

## Privacy

- **No login and no account.** Sonorus never asks for your Spotify or Apple ID details.
- **What leaves your Mac:** the song's title, artist, album and length are sent to LRCLIB to find its lyrics. Spotify covers are loaded from the link Spotify provides.
- **What stays on your Mac:** lyrics are saved in `~/Library/Application Support/Sonorus/Lyrics`, so songs load instantly the next time. Translation runs on your Mac.
- No analytics, no tracking, no ads.

## For developers

Sonorus is a Swift package. It is built with Apple's command line tools only, without Xcode.

```sh
Scripts/build-app.sh                        # build build/Sonorus.app
Scripts/install.sh                          # build, install in Applications and open
Scripts/test.sh                             # run the tests
open build/Sonorus.app --args --demo        # play a made-up song, to work on the looks without music
```

Quit Sonorus before running the demo.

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
| Reading and controlling Spotify and Apple Music | `Sources/Sonorus/ScriptedPlayer.swift` |
| Translation | `Sources/Sonorus/LyricsTranslator.swift` |
| Finding and saving lyrics | `Sources/SonorusCore` |

### Roadmap

- [x] Floating lyrics, menu bar lyrics and notch lyrics
- [x] Spotify and Apple Music
- [x] Indonesian translation, on your Mac
- [x] Settings window with styles, fonts, colours and opacity
- [x] Now-playing card with scrolling lyrics, controls and window-like moving and resizing
- [x] Jump through the song from the card's lyrics and progress bar
- [x] Scroll the card's lyrics, with Sync to return, and hover effects
- [ ] More lyrics sources for songs LRCLIB doesn't have
- [ ] More translation languages
- [ ] Install with Homebrew

## Credits

- Lyrics from [LRCLIB](https://lrclib.net).
- Dragging the floating line, and the way Spotify and Music are read, are adapted from [Lyric Fever](https://github.com/aviwad/LyricFever) (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
