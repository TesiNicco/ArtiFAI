# ArtiFAI

ArtiFAI is a SwiftUI iOS app that turns art history into a fast, replayable quiz.
Players guess the artist, style, and period of curated artworks, unlock collection items, complete daily content, and track long-term progress.

## Highlights

- Multiple quiz modes:
  - Artist Challenge
  - Style Challenge
  - Period Challenge
  - Pro Mode
  - Time Attack
- Daily Challenge (3 fixed questions per day)
- Daily Missions with bonus rewards
- Unlockable artwork collection
- Medals and museum journey progression
- Curiosity popups for lightweight learning moments
- Bilingual UI: Italian and English

## Project Layout

- `ArtiFAI/`
  - `ArtiFAIApp.swift` - app entry point and global stores
  - `Models/` - domain models (`ArtworkRecord`, `GameRound`, `QuizMode`, `ScoreEntry`)
  - `Services/` - game engine, repositories, parser, stores, localization helpers
  - `Stores/` - persistent gameplay stores (`CollectionStore`, `MistakeStore`)
  - `ViewModels/` - UI state orchestration (`GameViewModel`, `SettingsViewModel`)
  - `Views/` - SwiftUI screens and reusable view components
  - `UI/` - UI helpers/styles/toasts/effects
  - `Tests/` - unit tests for parser and engine behavior
  - `scripts/` - lightweight checks and dataset validation scripts
  - `6_curated_image_metadata.tsv` - main dataset
  - `curiosity.tsv` - supplemental curiosity content
- `ArtiFAI.xcodeproj/` - Xcode project

## Requirements

- macOS with Xcode 15+
- iOS Simulator or device (iOS 17+ recommended)

## Run

1. Open `ArtiFAI.xcodeproj` in Xcode.
2. Select an iPhone simulator.
3. Build and run (`Cmd+R`).

## Tests

### Xcode tests

Run unit tests from Xcode (`Cmd+U`).

### Script checks

From repository root:

```bash
ArtiFAI/scripts/run_core_checks.sh
ArtiFAI/scripts/run_quality_checks.sh
```

The combined checks validate:

- core parser/engine logic
- dataset required columns
- duplicate image references
- missing image files
- unreferenced image files

## Data and Content Notes

- The app loads artwork data from bundled TSV files via `BundleTSVArtworkRepository`.
- `TSVParser` maps header/value rows into dictionaries and then into `ArtworkRecord`.
- Curiosities are keyed by type + normalized key and loaded from `curiosity.tsv`.

## Persistence

Gameplay data is persisted in `UserDefaults`, including:

- scores and cumulative level progression
- unlocked artworks
- daily challenge completion stats
- daily missions progress
- weakness trainer weights
- daily discoveries

## Localization

Localized strings are centralized in `ArtiFAI/Services/L10n.swift`.
Language preference (`it`/`en`) is managed by `SettingsViewModel`.

## Privacy

- See `PRIVACY.md` for the bilingual privacy policy (Italian and English).

## License

- This project is released under a custom non-commercial license.
- See `LICENSE.md` for terms and commercial licensing contact.
