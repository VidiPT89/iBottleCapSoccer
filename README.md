<p align="center"><img src="docs/icon.png" width="160" alt="iBottleCapSoccer app icon"></p>

# ⚽ iBottleCapSoccer

> A handful of bottle caps, a chalk goal and one flick of the finger. The football we played with collected caps on the schoolyard floor, back in your hand, for iPhone and iPad.

[![Report Bug](https://img.shields.io/badge/Report-Bug-red)](https://github.com/VidiPT89/iBottleCapSoccer/issues) [![Request Feature](https://img.shields.io/badge/Request-Feature-blue)](https://github.com/VidiPT89/iBottleCapSoccer/issues)

<p align="center">
  <img src="docs/screenshots/home.png" width="230" alt="Home screen">
  <img src="docs/screenshots/match.png" width="230" alt="A match on the grass pitch, aiming at the ball">
  <img src="docs/screenshots/collection.png" width="230" alt="Cap collection">
</p>

## ✨ Features

- ✅ Turn-based football with five caps a side: touch a cap, pull back and release, with a rubber band that thickens with power and an aim guide that traces the cap's path to the first touch and shows where the ball will go
- ✅ Nine ways to play: **Quick Match**, **Two Players** on one device, **Neighbourhood Cup**, **Neighbourhood League**, **Penalties**, **Classic (3 caps)**, **Challenges**, **Challenge of the Day** and **Training**
- ✅ One flick each, turn about. The old street rule of three touches is an option before a match: when your cap reaches the ball you flick again, up to three times
- ✅ Classic mode plays the oldest rule of all: three caps, and every flick has to pass between the other two before the last one goes in
- ✅ Play to goals or against the clock, with a golden goal and penalties to settle a draw
- ✅ Three formations and a rival that flicks by the same rules and the same physics, in three levels: Substitute, Starter and Star
- ✅ Five surfaces, each with its own look and slide: a striped Grass Pitch, Schoolyard Floor, School Desk, Café Table and Kitchen Table
- ✅ Neighbourhood League: the eight teams meet twice each over fourteen rounds, with a live table, 3 points for a win and 1 for a draw
- ✅ Twelve hand-made Challenges, each proven solvable in one flick by the tests, with up to three stars and one opening the next
- ✅ Challenge of the Day: one seeded situation per calendar day, the same on every device, with a streak of days
- ✅ A match left half way is saved after every turn and waits on the home screen as **Continue match**
- ✅ Twenty-four caps to collect and eight neighbourhood teams, all invented and drawn in code; they are cosmetic and never change the flick
- ✅ Slow motion, a shaking net, confetti and a replay on every goal
- ✅ A short opening presentation with the logo, then straight into the home screen
- ✅ Language in Settings: Português (PT-PT) and English, independent of the system language
- ✅ Dark mode, Light mode and System mode, in Settings
- ✅ Colour identity taken from [ividi.dev](https://ividi.dev/): burnt orange, amber and near-black
- ✅ Synthesised sound (no audio files) and haptic feedback, both optional
- ✅ VoiceOver play: every cap can be aimed and flicked by voice, with the ball and the rival caps read out; Reduce Motion support, and layouts for iPhone and iPad
- ✅ Offline play, no accounts, no ads and no analytics

## 🛠️ Tech Stack

| Category     | Technology                                           |
| ------------ | ---------------------------------------------------- |
| Language     | Swift                                                |
| UI           | SwiftUI and SpriteKit                                |
| Architecture | Observation, with a UI-free, fixed-step rules engine |
| Physics      | Custom 2D engine at 120 steps per second             |
| Audio        | AVAudioEngine, synthesised, no audio files           |
| Haptics      | Core Haptics                                         |
| Storage      | UserDefaults, on device                              |
| Project      | XcodeGen                                             |
| Min. iOS     | 17.0, iPhone and iPad                                |

## 🚀 Quick Start

**Requirements:** Xcode 15 or later, iOS 17 or later.

1. Clone the repository:

   ```bash
   git clone https://github.com/VidiPT89/iBottleCapSoccer.git
   cd iBottleCapSoccer
   ```

2. Open the project:

   ```bash
   open iBottleCapSoccer.xcodeproj
   ```

3. Select the `iBottleCapSoccer` scheme and run with `⌘R`.

For a physical device, set your own team in `DEVELOPMENT_TEAM` in `project.yml` (then `xcodegen generate`) or under Signing & Capabilities.

To build without signing:

```bash
xcodebuild -project iBottleCapSoccer.xcodeproj -scheme iBottleCapSoccer \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 📖 Usage

From home, pick a surface, then tap **Play** or choose a mode. Read the rules card, pick your team, a formation and Substitute, Starter or Star.

On your turn, touch one of your caps, pull back and release. The cap goes the opposite way, as hard as you pulled. The turn ends when everything stops, and the ball crossing the line between the posts is a goal, whoever touched it last. After a goal both teams go back to their formation and the side that conceded kicks off.

Each side plays one flick per turn. With **three touches** switched on, reaching the ball with your cap gives you another flick, up to three in a turn.

In **Classic (3 caps)** there is no ball: each flick has to send a cap between the other two without touching them, and the last one has to end in the goal. In **Penalties**, drag your keeper into place before the rival shoots. **Challenge of the Day** is one seeded situation for the calendar day. **Neighbourhood Cup** is an eight-team knockout that keeps your place between sessions. **Neighbourhood League** is a fourteen-round season: you play one match a round, the other results come in, and the table updates. **Challenges** are twelve fixed situations: score in three flicks at most, and earn three stars for doing it in one.

Leave a match half way and it waits on the home screen under **Continue match**, until you finish it, discard it or start a new one.

**Collection** shows every cap you have opened; tap one to spin it and use it for your team. **Records** keeps matches, wins, draws, goals, cups, leagues, challenge stars and the daily streak on the device. **Settings** is where you choose Português (PT-PT) or English, and Dark, Light or System appearance, plus sound, haptics, flick sensitivity, the aim line, the turn clock and the hand for the pause button.

## 🧪 Testing

The engine, rules, rival, storage and text catalogue are tested on macOS, without a simulator:

```bash
./scripts/test.sh
```

The checks cover the flick, collisions with caps, boards and posts, goals and own goals, the end of a turn, kick-offs, both match formats, the golden goal, penalties, the three-touch rule, the aim guide's prediction, the Classic rules, the rival at each level, determinism, the daily challenge for a given date, a one-flick solution for every fixed challenge, the league fixtures and table, saving and resuming a match, cap unlocks, cup progress, old saves, and that every user-facing string exists in both languages.

In Xcode, `⌘U` runs those same tests, checks on the app model (cup and league keep their team, VoiceOver aim, a restart discarding a pending result), and interface tests on the simulator: the opening presentation, starting, pausing and leaving a match, a real pull and release on the pitch, switching language and appearance, the collection and records on a fresh install, leaving a match and continuing it from home, a league season, the challenges opening one after another, one flick each with three touches as an option, and landscape on iPad.

## 🔒 Privacy

No accounts, no ads, no analytics and no network requests; everything stays on the device. See [PRIVACY.md](PRIVACY.md).

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for details.

## 👨‍💻 Author

**David Arsénio Martins**

🌐 Website: [ividi.dev](https://ividi.dev/)
🐙 GitHub: [@VidiPT89](https://github.com/VidiPT89/)

## 🤝 Contributing

Issues and feature requests are welcome on the [issues page](https://github.com/VidiPT89/iBottleCapSoccer/issues).

---

<p align="center">Developed by <a href="https://ividi.dev/">David Arsénio Martins</a></p>
<p align="center">If you like this project, consider giving it a ⭐</p>
<p align="center">If you like this project, consider giving it a ⭐</p>
