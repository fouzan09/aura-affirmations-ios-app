# Aura: Affirmations & Subliminals

**Use it now (web app):** https://fouzan09.github.io/aura-affirmations-ios-app/ 
On iPhone, open it in Safari → Share → *Add to Home Screen* to install it like an app.

This repo has two versions: a web app in `docs/` (no install, works in any browser) and a native SwiftUI iPhone app. It asks about your goals, turns them into personal affirmations, and builds subliminal audio sessions from them.

## Run it

1. You need a Mac with **Xcode 16 or later** (iOS 17+ target).
2. Open `Aura.xcodeproj`.
3. Select the **Aura** target → *Signing & Capabilities* → choose your Team (a free Apple ID works). Change the bundle id `com.example.aura` to something unique, e.g. `com.yourname.aura`.
4. Pick your iPhone or a simulator and press **Run** (⌘R).

> Binaural beats need headphones. Text-to-speech sounds much better with an Enhanced/Premium voice: iPhone Settings › Accessibility › Spoken Content › Voices.

## Features

**Onboarding**
- Name → pick life areas (14 categories) → describe each goal in your own words
- Optional: *why*, *obstacle*, *if-then plan* (WOOP method)
- Choose your affirmation tone: Gentle / Balanced / Bold
- Reminder setup

**Affirmation engine** (offline, `AffirmationEngine.swift`)
- Parses natural goals ("I want to earn 10k a month", "become a doctor", "a loving partner") into grammatical present-tense affirmations
- Bold *and* gentle "bridge" versions ("I am becoming…")
- Name-based second-person affirmations ("Alex, you are capable of…")
- Why/plan become affirmations too ("When I feel lazy, I do just 10 minutes.")
- A curated bank for every life area
- Write your own, with a "polish to present tense" helper and a tip when the wording is negative

**Today**
- Affirmation of the day (heart, speak aloud, share as a 9:16 story image)
- 3-minute daily ritual: box breathing → 5 affirmations said out loud 3× → gratitude → intention
- Streak + 7-day tracker, mood check-in
- Quick tiles: Subliminal, Visual subliminal, Breathe, Mirror work (front camera teleprompter)

**Subliminal Studio**
- Voice: AI text-to-speech (any installed voice, speed, pitch) **or your own recorded voice**
- Modes: Subliminal (masked), Whisper, Audible
- Soundscapes generated in real time: binaural beats (Delta/Theta/Alpha/Beta/Gamma), pink, brown, ocean, rain, voice only
- 1–3 stacked voice layers, panned and offset
- Presets: Sleep, Morning, Focus, Manifest, Calm
- Sleep timer with fade-out, background playback, lock-screen controls
- Script source: all goals / favorites / my own / one area
- Visual subliminal: hypnotic animated screen that flashes affirmations (30–400 ms) or plays them as a slideshow

**Library**: search, filter by area, favorites, swipe actions, a full-screen reader with voice auto-play

**Journal**: mood chart (Swift Charts), gratitude, intention, *evidence log* (wins that prove the new belief)

**Me**: goals (edit, delete, mark achieved), tone, reminders (N per day in a time window + bedtime subliminal nudge), voice picker, stats, a "science" page, reset

Everything is stored on the device (`Documents/aura-data.json`). No account, no network.

## Research behind the features
| Finding | Feature |
|---|---|
| Self-affirmation activates reward/self-processing regions (Cascio 2016) | Daily affirmations |
| Bold affirmations backfire with low self-esteem (Wood 2009) | Gentle bridge tone |
| Using your own name in self-talk helps (Kross 2014) | Name-based affirmations |
| Positive fantasy alone lowers effort; WOOP / if-then plans help (Oettingen, Gollwitzer) | Why / Obstacle / Plan |
| Gratitude improves well-being (Emmons 2003) | Ritual + journal |
| Subliminal effects are small and goal-dependent (Karremans 2006) | Honest science page, audible/whisper modes |
| Binaural beats: small–moderate effects on anxiety (Garcia-Argibay 2019) | Brainwave presets |
| Habits take about 66 days (Lally 2010) | Streaks + reminders |

## Project layout
```
Aura/
  AuraApp.swift              app entry, tabs, mini player
  Models/                    data models, AffirmationEngine, AppStore (persistence and streaks)
  Services/                  SubliminalPlayer, SoundGenerator, SpeechManager, VoiceRecorder, NotificationManager
  Views/                     Onboarding, Today, Library, Studio, Journal, Profile
  Assets.xcassets            app icon + accent color
Info.plist                   background audio mode (other keys are build settings)
```

## Ideas for v2
- Home-screen / lock-screen widget (WidgetKit extension) showing the daily affirmation
- AI-generated affirmations via an LLM API (optional, needs a key and a backend)
- Export a subliminal as an .m4a to listen anywhere
- iCloud sync, Apple Watch reminders, Siri Shortcuts ("Play my sleep subliminal")

## Web app (`docs/`)
- `docs/index.html`: the whole web app in one file (plain HTML/CSS/JS, no build step). Same features as the iOS app: goal-based affirmation engine, daily ritual, streaks, library, subliminal studio (Web Audio soundscapes + speech, or your own recorded voice with stacked layers), visual subliminal, breathing, mirror, journal with mood chart.
- `docs/about.html`: landing page.
- `manifest.webmanifest` + `sw.js`: installable and works offline.
- Data stays in your browser (localStorage + IndexedDB). Use *Me → Copy backup* to move it to another device.
- `.github/workflows/pages.yml` publishes `docs/` to GitHub Pages on every push to `main`.

Differences from the native app: no push notifications, the AI voice can't be layered (your own recording can), and audio may pause when the phone locks.
