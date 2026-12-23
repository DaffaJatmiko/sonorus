<p align="center">
  <img src="Support/AppIcon.png" width="128" alt="Sonorus icon">
</p>

<h1 align="center">Sonorus</h1>

<p align="center">
  <b>Lyrics that sing along with your music, right on your Mac.</b> 🎤<br>
  Works with Spotify and Apple Music. No login, no account, no drama.
</p>

<p align="center">
  <img src="docs/images/hero.jpg" alt="Sonorus showing the same lyric line in the menu bar, below the notch, in the now-playing card and floating at the bottom of the screen">
</p>

## What it does ✨

- 🎶 **Lyrics show up as the song plays,** line by line, a tiny bit early so you never miss your part.
- 📍 **Put them wherever you want:** floating over your windows, in the menu bar, under the notch, or in a now-playing card. Turn each one on or off.
- 💿 **The now-playing card** shows the cover, song name, play buttons and lyrics that glide along.
  - Click a line to jump to that part of the song.
  - Scroll to read ahead. Hit **Sync** to go back to where the song is.
  - Drag it to move it, drag an edge to resize it, and click the ✕ to close it.
- 🇮🇩 **Indonesian translation** under every line. It runs on your Mac, so your lyrics stay with you.
- 🎨 **Make it yours:** 5 ready-made styles, or pick your own font, size, colours and see-through level.
- 🔒 **Private for real:** no login, no tracking, no ads.

### The card in 3 sizes

Make it big, make it small. It rearranges itself to fit. A tiny card shows just the lyrics.

<p align="center"><img src="docs/images/card-layouts.jpg" alt="The card large with everything, shorter with the buttons beside the song name, and small with lyrics only"></p>

### Pick a vibe

Glass, Midnight, Paper, Clear or Neon. Then tweak it however you like.

<p align="center"><img src="docs/images/styles.jpg" alt="The five styles: Glass, Midnight, Paper, Clear and Neon"></p>

### Settings with a live preview

| Lyrics | Now Playing |
| --- | --- |
| <img src="docs/images/settings-lyrics.png" alt="The Lyrics settings page: style, font, size, colours and opacity"> | <img src="docs/images/settings-now-playing.png" alt="The Now Playing settings page: a preview of the card and a switch for each part of it"> |

*(The song in the pictures is made up, just for show.)*

## What you need

- A Mac with **macOS 26 Tahoe** or newer
- **Spotify** (the desktop app) or **Apple Music**
- Internet to find lyrics. Songs you've played before work offline.

## Install it ⚡

### Easiest: download the app

1. **[Download Sonorus.zip](https://github.com/DaffaJatmiko/sonorus/releases/latest/download/Sonorus.zip)** from the [latest release](https://github.com/DaffaJatmiko/sonorus/releases/latest).
2. Double-click the zip, then drag **Sonorus** into your **Applications** folder.
3. Open it. The first time, macOS says it can't check the app, because Sonorus isn't signed by Apple. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**. You only do this once.

Heads up: the download runs on Apple silicon Macs (M1 or newer). On an older Intel Mac, build it yourself instead 👇

<details>
<summary><b>Or install with Homebrew 🍺</b></summary>

If you use [Homebrew](https://brew.sh), paste this in Terminal:

```sh
brew tap daffajatmiko/sonorus
brew trust --cask daffajatmiko/sonorus/sonorus
brew install --cask daffajatmiko/sonorus/sonorus
```

The `brew trust` line tells Homebrew it's okay to install from this repo. You still click **Open Anyway** the first time you open it (see step 3 above).

Get new versions later with `brew upgrade --cask sonorus`.
</details>

<details>
<summary><b>Or build it yourself (about 1 minute)</b></summary>

Your Mac builds Sonorus from the code. You don't need Xcode.

**1.** Open **Terminal** (press ⌘ Space and type "Terminal").

**2.** Paste this and press Return. It installs Apple's free tools. If it says they're already installed, all good, skip to step 3.

```sh
xcode-select --install
```

**3.** Paste this and press Return:

```sh
git clone https://github.com/DaffaJatmiko/sonorus.git
cd sonorus
Scripts/install.sh
```

That's it. Sonorus opens by itself when it's done 🎉

**Want the newest version later?** Go back to the same folder in Terminal (`cd sonorus`), then run `git pull` and `Scripts/install.sh`. Your settings stay.
</details>

## First time using it

1. **Play a song** in Spotify or Music.
2. macOS asks if Sonorus can control Spotify (or Music). **Click Allow.** Sonorus needs this to see what's playing and to make the play buttons work.
3. Lyrics pop up. That's literally it ✅

You'll find Sonorus in the **menu bar** (the ♪ icon) and in the **Dock**.

## How to use it

| I want to… | Do this |
| --- | --- |
| Open settings | Click the Sonorus icon in the Dock |
| Turn lyrics on or off somewhere | Use the ♪ menu, or **Settings → Lyrics** |
| Move the card | Drag it |
| Resize the card | Drag an edge or corner |
| Jump in the song | Click a lyric line, or click the progress bar |
| Read ahead | Scroll over the lyrics, then hit **Sync** to go back |
| Close the card | Point at it and click the ✕ at the top left |
| Bring the card back | ♪ menu or Dock menu → **Now-Playing Card** |
| Move the floating lyrics | ♪ menu → **Move Lyrics**, drag, then **Done Moving** |
| Change the look | **Settings → Lyrics** and **Settings → Now Playing** |
| Turn on translation | ♪ menu → **Indonesian Translation** |
| Open it when your Mac starts | **Settings → General → Open at login** |

**Can't see the ♪ icon?** Your menu bar is probably full, so macOS hides it. No stress: everything is also in Settings. Just click the Dock icon.

**About translation:** the first time a song is in a new language, Sonorus asks to download that language. It takes a few minutes, once. Songs already in Indonesian don't get translated.

## Something's off? 🛠️

| Problem | Fix |
| --- | --- |
| It says "Spotify isn't answering" | Quit Spotify and open it again |
| No lyrics show up | Check the switch is on in the ♪ menu. If it says *No lyrics for this song*, the lyrics database doesn't have that song yet. |
| Sonorus can't read Spotify or Music | **System Settings → Privacy & Security → Automation**, find Sonorus, turn on Spotify and Music |
| Lyrics are a bit early or late | Some versions (live, remastered) have different timing. That comes from the lyrics database, not your Mac. |
| The card disappeared | It hides when nothing's playing. If you closed it, bring it back from the ♪ menu. |

## How does it work without a login? 🤔

Sonorus asks Spotify or Music which song is playing and how far in you are. Then it grabs the timed lyrics from [LRCLIB](https://lrclib.net), a free, open lyrics database. Each line has a start time, so Sonorus shows it right when it's sung.

Other lyrics apps make you log in because they take lyrics from Spotify itself. Sonorus doesn't, so it never needs your account. The catch: a few very new or less-known songs might not have lyrics yet.

## Privacy 🔒

- **No login, no account.** Sonorus never asks for your Spotify or Apple ID.
- **What gets sent:** only the song's title, artist, album and length, to LRCLIB, so it can find the lyrics. Spotify covers load from Spotify's own link.
- **What stays on your Mac:** saved lyrics (so songs load instantly next time) and translations.
- No tracking, no analytics, no ads. Ever.

<details>
<summary><b>For developers 👩‍💻</b></summary>

Sonorus is a Swift package, built with Apple's command line tools only (no Xcode).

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

</details>

## Coming soon 👀

- [x] Floating, menu bar and notch lyrics
- [x] Spotify and Apple Music
- [x] Indonesian translation
- [x] Styles, fonts, colours and see-through level
- [x] Now-playing card you can move, resize, scroll and click
- [ ] More lyrics sources, for songs LRCLIB doesn't have
- [ ] More translation languages
- [x] Install with Homebrew

## Credits 🙏

- Lyrics from [LRCLIB](https://lrclib.net).
- Dragging the floating line, and the way Spotify and Music are read, are adapted from [Lyric Fever](https://github.com/aviwad/LyricFever) (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
