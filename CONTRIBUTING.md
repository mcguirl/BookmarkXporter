# Contributing

BookmarkXporter is a personal Flutter app. Keep changes small, tested, and aligned with the design spec in `docs/superpowers/specs/`.

## Workflow

1. Create a branch from `main`.
2. Make the change.
3. Run `dart format .`, `flutter analyze`, and `flutter test`.
4. Open a pull request that describes the change and how it was tested.

## Rules

- Use the official X API. Do not scrape x.com or reuse browser cookies.
- Do not commit secrets, tokens, client secrets, or local export files.
- Keep platform runners limited to iOS, macOS, Windows, and Linux.
- Match existing Dart style and the lints in `analysis_options.yaml`.
