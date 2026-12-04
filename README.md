# Prato · iOS

> **Snap it. Weigh it. Know it.** Take a photo of your plate and see its calories and macros. At a pay-by-weight restaurant, weigh the plate and Prato tells you the real number, out loud.

![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-iOS-0A84FF?logo=apple&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20Clean-black)
![Status](https://img.shields.io/badge/status-Sprint%200-9BE15D)

---

## The problem

Counting calories is boring. You search a database, guess the portion, type numbers and give up after a week. And the portion guess is the biggest error of all.

**Prato removes the typing and the guessing.**

## How it works

1. **Snap** a photo of the plate. On-device AI recognizes the food and estimates calories and macros.
2. **Weigh** it (optional). At a pay-by-weight restaurant ("comida por quilo"), photograph the scale display or type the weight. Prato uses the real grams instead of a guess.
3. **Hear** it. Prato speaks the result: *"About 640 calories, 38 grams of protein."*
4. **Confirm** with one tap. The meal goes to your day and to Apple Health.

## Design principles: the 3 S

| | Meaning |
|---|---|
| **Simple** | One action: point the camera. No food database search, no typing. |
| **Sexy** | Dark look with a fresh green accent, Liquid Glass, haptics when the number lands. |
| **Surprising** | The scale moment: the app reads the weight and talks back with the real calories. |

## Tech stack

| Area | Choice |
|---|---|
| Language | Swift 6 (strict concurrency) |
| UI | SwiftUI, Liquid Glass, SF Symbols |
| Architecture | MVVM with `@Observable` + Clean Architecture in local Swift packages |
| Platform services | Vision / VisionKit, Foundation Models (on-device), AVSpeechSynthesizer, HealthKit, SwiftData |
| Testing | Swift Testing — TDD, BDD and regression policy |
| Quality | SwiftLint, SwiftFormat, gitleaks |
| CI | GitHub Actions |
| Localization | English (base) + Portuguese (Brazil) |

## Environments and release flow

| Environment | Branch | Bundle ID suffix |
|---|---|---|
| Dev | `develop` | `.dev` |
| QA | `qa` | `.qa` |
| Production | `main` | — |

```
feat/* ──PR──▶ develop ──PR──▶ qa ──PR──▶ main ──▶ App Store
```

Every change goes through a pull request with green checks, merged with squash.

## Getting started

Requirements: macOS, Xcode 26 or later, Homebrew. Deployment target: **iOS 18**.

```bash
brew install xcodegen swiftlint swiftformat
xcodegen generate
open Prato.xcodeproj
```

The `.xcodeproj` is generated from [`project.yml`](project.yml) and is not committed. To run on a device, create `Config/Local.xcconfig` (git-ignored) with your team:

```
DEVELOPMENT_TEAM = XXXXXXXXXX
```

Schemes: `Prato-Dev`, `Prato-QA`, `Prato-Prod`. Each installs as a separate app.

Package tests run anywhere Swift runs:

```bash
swift test --package-path Packages/Core
swift test --package-path Packages/DesignSystem
```

## Documentation

Product and technical decisions per feature live in [`docs/features/`](docs/features/).

## License

© 2026 Carlos Ribeiro. **All rights reserved.** The source code is public for portfolio purposes; no license is granted to copy, modify or distribute it.
