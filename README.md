# BookmarkXporter

Personal native app that exports bookmarks from X accounts you control.

Supported platforms: macOS, iOS, Windows, and Omarchy Linux.

The app signs in with OAuth 2.0 PKCE, reads bookmarks through the official X API, and writes JSON, CSV, and HTML files. Design notes live in [`docs/superpowers/specs/2026-12-28-x-bookmark-export-design.md`](docs/superpowers/specs/2026-12-28-x-bookmark-export-design.md).

## Requirements

- Flutter 3.50.4 stable (Dart 3.14.4)
- Xcode 27 for iOS and macOS builds
- Visual Studio with the Desktop development with C++ workload for Windows builds
- GTK 3 and libsecret development packages for Linux builds

Omarchy is an Arch-based Linux desktop. Use the Linux build there.

## Setup

```bash
flutter pub get
flutter analyze
flutter test
```

Run on a connected device or desktop:

```bash
flutter devices
flutter run -d macos
flutter run -d linux
flutter run -d windows
flutter run -d ios
```

## Release builds

```bash
flutter build macos
flutter build ios --no-codesign
flutter build windows
flutter build linux
```

iOS installs for personal use are development or ad-hoc builds from Xcode.

## X developer setup

Bookmark reads need a user-context OAuth token. Before exporting:

1. Create an X developer account and a Native App.
2. Enable OAuth 2.0.
3. Register `http://127.0.0.1:17823/callback` for desktop and `bookmarkexport://callback` for iOS.
4. Buy API credits.
5. Paste the OAuth 2.0 Client ID into Settings. Do not commit tokens, client secrets, or `.env` files.

Then add each X account from the Accounts screen and start an export. The app writes `{handle}-bookmarks-YYYY-MM-DD.json`, `.csv`, and `.html`. If the official API truncates a list, the export still writes the returned posts and records a warning.

## Project layout

```
lib/                 Flutter application code
test/                Widget and unit tests
ios/ macos/          Apple platform runners
windows/ linux/      Desktop platform runners
docs/superpowers/    Design spec and implementation plan
```

## License

MIT. See [LICENSE](LICENSE).
