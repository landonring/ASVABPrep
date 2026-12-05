<p align="center">
  <img src="Sources/ASVABPrep/Resources/icon-1024.png" alt="ASVAB Prep app icon" width="144">
</p>

<h1 align="center">ASVAB Prep</h1>

<p align="center">
  <a href="https://github.com/landonring/ASVABPrep/releases/latest"><img alt="Download the latest release" src="https://img.shields.io/badge/download-latest_release-2ea44f?style=for-the-badge"></a>
  <img alt="macOS 14 or later" src="https://img.shields.io/badge/macOS-14%2B-1f6feb?style=for-the-badge">
  <img alt="Universal binary" src="https://img.shields.io/badge/Intel_%2B_Apple_Silicon-universal-8b949e?style=for-the-badge">
  <img alt="No dependencies" src="https://img.shields.io/badge/dependencies-none-brightgreen?style=for-the-badge">
</p>

<p align="center">
  <b>Pick your branch, pick your state, then study for the ASVAB the way it is actually given.</b><br>
  Thirty visual lessons, 432 multiple-choice items, a 100-level drill ladder, a 135-item adaptive practice test with 200 difficulty levels, and the jobs your scores actually unlock.
</p>

<p align="center">
  <img src="docs/dashboard.png" alt="ASVAB Prep dashboard" width="860">
</p>

---

## What it is

Recruiting websites tell you the minimum AFQT for your branch, a study book gives you a 600-page
workbook, and neither tells you what to do tonight. The ASVAB also does not feel like a generic
aptitude test: it is ten subtests with fixed item counts, per-subtest clocks, and a score built from
only four of them.

> *"I have four weeks and I need a 31. What do I actually study, and how do I know if I'm close?"*

ASVAB Prep answers both. You choose your branch and your state once, and the app turns that into a
target score, the line scores that branch actually reads, and the Guard education benefits for where
you live. Study is organised by subtest with three lessons each, every lesson ends with four checks,
and Practice serves a full 135-item adaptive test with the real clocks, a 100-level drill ladder, or a
shorter AFQT-only test with the clock off. Results break the attempt down by subtest, estimate your AFQT percentile and category,
compute your branch's line scores, and name the three subtests to work on next.

No account, no subscription, no analytics, no network calls. A 9 MB app, one command to install,
and your work stays in a folder you can open yourself.

---

## Features

**Branch and state decide what you see**
- Eight branches, each with its published AFQT floor, its GED/alternate floor and a short note on current policy (Navy's 31/50 tier split, the Air Force's 31 versus DAFMAN 36, the Army's prep course at 21).
- Fifty-six states and territories with the state tuition assistance figure from the FY27 Army National Guard Education Benefits Handbook, plus links to your state education office, the MEPS locator and the official ASVAB site.
- States with no state-funded program say so instead of showing a made-up number.
- The app wears your branch's colour: olive for the Army, blue for the Navy and Air Force,
  scarlet for the Marines, orange for the Coast Guard, violet for the Space Force. Buttons,
  tags, progress bars, selection states and diagrams all follow it, and the profile shows each
  branch's swatch so you can see what switching will do.

**Study material for all ten subtests**

| Subtest | Items on the real CAT | Time | Lessons | Practice items |
|---|---|---|---|---|
| General Science (GS) | 15 | 12 min | 3 | 42 |
| Arithmetic Reasoning (AR) | 15 | 55 min | 3 | 55 |
| Word Knowledge (WK) | 15 | 9 min | 3 | 55 |
| Paragraph Comprehension (PC) | 10 | 27 min | 3 | 35 |
| Mathematics Knowledge (MK) | 15 | 31 min | 3 | 55 |
| Electronics Information (EI) | 15 | 10 min | 3 | 44 |
| Auto Information (AI) | 10 | 7 min | 3 | 33 |
| Shop Information (SI) | 10 | 6 min | 3 | 33 |
| Mechanical Comprehension (MC) | 15 | 22 min | 3 | 48 |
| Assembling Objects (AO) | 15 | 18 min | 3 | 32 |

Every practice item is original, multiple choice with four options, one correct answer, a short
explanation, a difficulty level, and a lesson tag so missed questions point back at the reading.

Word Knowledge underlines the word under test in every stem, and that bank runs deliberately
hard - obstreperous, inchoate, perfidious, obloquy, vitiate - with distractors that are close
synonyms, so a decent score there should make the real section feel easier.

**Every lesson teaches in plain English, with a diagram**
- Each lesson opens with a two-sentence plain-English explanation, a real-life analogy, and a diagram drawn from that lesson's own numbers: fraction bars, percent bars, number lines, lever arms, gear pairs, circuits, ramps, triangles, grids and more.
- Then the detail sections, the key facts, a formula where one applies, a step-by-step worked example, and a "what trips people up" list of the exact mistakes the lesson prevents.
- Nothing is a wall of text: a learner who has not done math or science in years can start at the top and follow it down.

**After the test: jobs, gaps, and a class built for you**
- Results names the jobs your line scores qualify for right now, the ones within 10 points, and the composite standing in the way (for example "GT 98 / 110").
- A Jobs tab lists every job the app has published requirements for, filtered to what you qualify for or what is within reach, with a source link on each entry and the real caveat that a score is a floor, not an offer.
- The class on your Dashboard is generated from your last attempt and your lesson checks: an ordered run of lessons, a drill on your weakest subtest and a review of what you missed, each with the reason it is there and a time estimate. It rebuilds every time you take a test.

**A practice test that behaves like the real one**
- Full Practice ASVAB: exactly 135 items in official order, with each subtest's real clock, a countdown, flag-for-review, a jump grid and a submit guard that tells you how many are unanswered.
- Adaptive difficulty, like the computer test: it opens at level 1 of 200 and climbs. Each correct answer moves you up a level and a half; a miss moves you down the same and the level holds there until your next correct answer. The level carries across all ten sections, a badge shows it, and every question carries its own level tag. When a section uses up its hardest items, you get the hardest ones left and the header says so.
- AFQT Focus Test: only AR, WK, PC and MK, untimed by default with a switch for the real per-subtest clocks.
- Subtest drills: 100 levels over the four-band bank with instant feedback and the explanation. One slider picks the level for every subtest, and the Dashboard drill uses the same stored level. A drill serves twelve items around that point, opening on the closest and fanning out. The ladder is shifted up so level 1 is the old medium band. The bank is finite, so nearby levels share items; each level draws its own mix.
- Assembling Objects items are drawn from compact shape specs, with the correct join and three near-misses (mirrored, rotated, gapped). The real subtest uses photographs; the app says so in the lesson.

**Scoring you can reason about**
- Percent correct is adjusted for the difficulty of the items actually served — harder items raise the estimate — then mapped to the ASVAB's mean-50/SD-10 scale, combined as VE from WK and PC, and AFQT = 2(VE) + AR + MK, the formula in force since 1989.
- The composite is converted to a percentile against the 1997 norm (mean 200, SD roughly 24.5) and clamped to the reported 1–99 range, with the official category table (I through V).
- Line scores use the published composites: Army GT, Navy GT/EL/BEE/ENG/MEC/MEC2/NUC/OPS/HM/ADM, Air Force MAGE, Marine GT/MM/EL/CL, and Coast Guard rating sums with their minimums.
- Every screen that shows a score says it is an estimate, and why.

**Local by construction**
- Profile and progress are two JSON files in Application Support.
- No login, no telemetry, no update pings, no third-party frameworks. SwiftUI and Foundation only.

---

## Install

One command in Terminal. Copy it, paste it, press Return.

```bash
curl -fsSL https://github.com/landonring/ASVABPrep/releases/latest/download/install.sh | bash
```

That's the entire installation process. It puts **ASVABPrep.app** in `/Applications` (or
`~/Applications` if that is not writable) and opens it.

What the script does, so there are no surprises:

1. Downloads `ASVABPrep-1.0.1.zip` from the latest release.
2. Fetches `SHA256SUMS` and refuses to continue if the hash does not match.
3. Unpacks with `ditto` and clears the quarantine flag.
4. Verifies the code signature with `codesign --verify --deep --strict`.
5. Quits any running copy, replaces the old app, and launches the new one.

No permissions are requested beyond writing to your Applications folder. The app never asks for
screen recording, accessibility, contacts or network access, because it does not use them.

### Updating

There is no background updater: the app makes no network requests at all, so it cannot check for
releases on its own. Update when you want to:

```bash
curl -fsSL https://github.com/landonring/ASVABPrep/releases/latest/download/install.sh | bash -s -- --update
```

The installer quits the app, replaces the bundle and tells you what it actually did — for example
`Updated 1.0.0 -> 1.0.1`. If you already have the newest published build it says so instead of
pretending something changed:

```
  Already on 1.0.1 — ASVABPrep.app was reinstalled, nothing newer is published.
```

That message is the one to expect when a build has not been published yet: the installer can only
fetch what is on the releases page, so if the version number does not move, there is no newer
release to get. Plain `bash` with no `--update` still installs or reinstalls the latest release.

Your lessons and test history are kept; only the app bundle is replaced.

### Uninstalling

```bash
curl -fsSL https://github.com/landonring/ASVABPrep/releases/latest/download/install.sh | bash -s -- --uninstall
```

That keeps your progress. Add `--purge` to delete it too:

```bash
curl -fsSL https://github.com/landonring/ASVABPrep/releases/latest/download/install.sh | bash -s -- --uninstall --purge
```

Dragging the app to the Trash works, but leaves `~/Library/Application Support/ASVABPrep` behind.

### Why there is no .DMG

A disk image is quarantined when it is downloaded, so macOS blocks an unnotarized app opened from
one. A `curl` download never gets that flag, which is what lets a free Apple Development signature
run cleanly on another Mac. If you ever move the app by hand and Gatekeeper objects:

```bash
xattr -dr com.apple.quarantine "/Applications/ASVABPrep.app"
```

---

## Getting started

1. Open **ASVAB Prep**. On first launch it asks for your branch.
2. Pick a branch (for example Army), then Continue.
3. Pick your state or territory. The panel underneath shows that state's tuition assistance figure before you commit.
4. Press **Start studying**. The Dashboard now shows your AFQT target, your best estimate so far, and the next lesson in each subject.
5. Open **Study**, choose a subtest, and read a lesson. Each lesson ends with four checks that score themselves and explain the answer.
6. Open **Practice** and take the **AFQT Focus Test** first — it is the fastest read on whether you are near your branch's minimum. Take the full 135-item test when you want the real clocks and line scores.
7. **Results** shows the AFQT estimate, category, per-subtest breakdown, your branch's line scores, the three subtests to work next, and every question you missed with its explanation.

---

## Interface tour

| Dashboard | Study |
|---|---|
| <img src="docs/dashboard.png" width="420"> | <img src="docs/study.png" width="420"> |

The Dashboard is the one screen that answers "am I close?". The ring compares your latest AFQT
estimate with your branch minimum, the tiles count lessons and attempts, and the state card is the
only place benefits appear — so a figure from the handbook is never mistaken for a score.

Study is a two-column browser: subtests on the left with lesson counts, and the lessons themselves
on the right with their section headings, reading time and completion state. A lesson opens into
the whole window, not a panel floating over the app: **Back** sits at the top left, and the reading
column is centred at a comfortable width. It shows the plain-English explanation and diagram, the
sections, a key-facts panel, a formula where one applies, a worked example with numbered steps, the
common mistakes, and the four checks.

| Practice | Results |
|---|---|
| <img src="docs/practice.png" width="420"> | <img src="docs/results.png" width="420"> |

Practice lists the exact structure of the full test before you start it, including every subtest's
item count and clock, so the time commitment is never a surprise. The AFQT card marks the four
subtests that actually score.

Results leads with the AFQT estimate and category, then breaks down all ten subtests, then shows the
line scores your branch reads with the formula behind each, then the weakest three subtests and the
lessons that cover them, and finally the missed questions with explanations.

| Jobs | A lesson |
|---|---|
| <img src="docs/jobs.png" width="420"> | <img src="docs/lesson.png" width="420"> |

Jobs turns line scores into something concrete: the jobs you qualify for, the ones within ten
points, and the composite that is short. Every row keeps its source link, because these figures are
published floors that move.

A lesson opens with the plain-English explanation, the analogy and a diagram built from the lesson's
own numbers, then the detail, key facts, a formula, the worked example, and the mistakes to avoid.

| Profile |
|---|
| <img src="docs/profile.png" width="520"> |

Profile is where branch, state, daily goal and target date live, along with the data folder and the
reset control. Changing branch instantly changes the target, the line scores and the policy note;
changing state changes the benefits card.

---

## Where your data lives

```
~/Library/Application Support/ASVABPrep/
├── profile.json     branch, state, daily goal, target date
└── progress.json    completed lessons, check scores, test history
```

Profile → **Reveal data folder** opens it in Finder. Both files are plain JSON and safe to copy
between Macs.

Privacy summary: there is no network code in the app. It does not check for updates, send analytics,
load fonts or fetch content. Deleting the folder removes everything it knows about you. Links to
nationalguard.com, mepcom.army.mil and officialasvab.com open in your browser only when you click
them.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| "ASVAB Prep is damaged and can't be opened" | The build is not notarized. Clear the flag: `xattr -dr com.apple.quarantine "/Applications/ASVABPrep.app"` |
| Nothing happens after the install command | Run the script directly to see the error: `curl -fsSL .../install.sh -o /tmp/i.sh && bash /tmp/i.sh` |
| The window is blank or refuses to resize | Quit and reopen. If it persists, run the app from Terminal (`/Applications/ASVABPrep.app/Contents/MacOS/ASVABPrep`) and check the output |
| Progress disappeared | Lessons and tests live in `~/Library/Application Support/ASVABPrep`; check that folder exists and is writable by your user |
| A state shows no program | That territory has no program listed in the FY27 handbook. Use the state education office link on the card |
| Score looks lower than expected | The model is deliberately conservative and is an estimate. Compare subtests you did not finish, and check the AFQT-only estimate separately |

Still stuck? [Open an issue](https://github.com/landonring/ASVABPrep/issues).

---

## Building from source

Requirements: macOS 14 or later and Xcode command line tools with Swift 6 (Xcode 16 or newer).

```bash
git clone https://github.com/landonring/ASVABPrep.git
cd ASVABPrep
./build.sh
```

`build.sh` produces `dist/`: the assembled app, `ASVABPrep-1.0.1.zip`, and `SHA256SUMS`. It builds
arm64 and x86_64 separately and merges them with `lipo`, so the result runs natively on Intel and
Apple Silicon. Icon conversion uses `sips` and `iconutil`; nothing else is required.

You can check the app's content and scoring without opening a window:

```bash
./dist/ASVABPrep.app/Contents/MacOS/ASVABPrep --self-check
```

That validates every lesson, question, check, state record, job entry, generated class and scoring
path (3,188 assertions) and exits non-zero if anything fails. It also checks that no answer position
dominates a bank, that Assembling Objects items cannot have two identical choices, and that every
lesson carries a plain-English explanation and a diagram kind the renderer knows.

### Code signing

| What's in your keychain | Result |
|---|---|
| `Developer ID Application` | Hardened runtime; notarized when `NOTARY_PROFILE` is set |
| `Apple Development` | Signed for your Macs and for terminal installs |
| Nothing | Ad-hoc signature, still fine for a local build |

Gatekeeper rejects unnotarized builds when opened from Finder, which is why the installer uses
`curl` and strips quarantine.

### Installing a build you made

```bash
./install.sh "dist/ASVABPrep-1.0.1.zip"
```

Use `--prefix ~/Applications` to install somewhere else, or `--no-launch` to skip opening it.

### Publishing a release

Version-bump `VERSION` in `build.sh`, `install.sh` and `Support/Info.plist`, run `./build.sh`, then
create a tag `v1.0.1` in the GitHub web UI and attach exactly three assets:

- `install.sh`
- `ASVABPrep-1.0.1.zip`
- `SHA256SUMS`

The download badges and the install command point at `/releases/latest/download/`, so they follow
the newest release automatically.

### Project structure

```
Package.swift                     SwiftPM manifest, macOS 14, no dependencies
Support/Info.plist                bundle template used when assembling the app
build.sh                          universal build, icon, signing, zip, checksums
install.sh                        installer, updater, uninstaller
Sources/ASVABPrep/
├── App/          app entry, window, borderless drag area, menu commands
├── Engine/       content loading, test engine and clocks, scoring, job matching,
│                the generated study class, persistence, self-check, snapshots
├── Models/       subtests, questions, lessons, branches, jobs, profile and progress
├── UI/           shell, onboarding, dashboard, study, lesson diagrams, practice,
│                test runner, jobs, results, profile
└── Resources/    icon, subtests.json, states.json, jobs.json, 10 lesson files, 10 question banks
docs/             screenshots and the content format reference
```

Content is data, not code: adding a lesson means editing one JSON file. `docs/content-spec.md`
documents both file shapes.

---

## Content accuracy

Item counts and time limits come from officialasvab.com's CAT-ASVAB table. The AFQT formula and the
VE weighting come from the ASVAB technical bulletins and the 1997 score scale report. Branch
minimums come from AR 601-210, the Navy Recruiting Manual, DAFMAN 36-2032, marines.com and
COMDTINST 1100.2I, and they do change with recruiting conditions. State figures come from the FY27
ARNG Education Benefits Handbook (updated 25 September 2026), which lists programs state by state.

Job requirements come from published service score tables compiled into `jobs.json`, with a source
link on every entry. They are minimums, they change with recruiting conditions, and many jobs add
medical, security, citizenship or prior-service rules on top, so every job screen says to confirm
with a recruiter.

ASVAB Prep is a study aid. It is not affiliated with the Department of Defense, the ASVAB Program or
any branch of the armed forces, and it cannot issue an official score.

---

## License

Free for personal and commercial use, including at work. Redistribution, rehosting, or selling the
source code or prebuilt binaries is strictly prohibited. In short: use it, do not ship it.

See [LICENSE](LICENSE) for the full text.

---

<p align="center"><sub>Pick your branch, pick your state, then study for the test you will actually take.</sub></p>

<p align="center"><sub>Built by Landon Ring.</sub></p>
