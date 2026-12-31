# CineVault

Flutter movie and TV discovery for Android and iOS. Search for titles, watch trailers, and find recommendations. Save favourites, track episodes, and review six months of viewing statistics.

## Run locally

Use Flutter with Dart 3.14.3 or a compatible later 3.x SDK and a connected Android device or emulator. iOS builds require macOS and Xcode. Run commands from the folder containing pubspec.yaml.

```powershell
flutter pub get
flutter run
```

Without a token, Home and Explore show a small sample catalogue. Tracking still works. Artwork requires network access on first load. Live feeds, full search, credits, trailers and recommendations require TMDB access.

1. Get an **API Read Access Token** from [TMDB API settings](https://www.themoviedb.org/settings/api).
2. If missing, copy `config/api.example.json` to `config/api.local.json`. Replace the placeholder in the local file with the token, without a Bearer prefix.
3. Stop the app and launch it again with the configuration.

```powershell
flutter run --dart-define-from-file=config/api.local.json
```

The local file is ignored. Keep the example free of credentials. Compile-time values can be recovered from distributed clients. Use a server-side proxy for secrets before distributing publicly.

## Tracking features

- Choose a status in Details. Tap it again to clear it. Favourites and one-to-five-star ratings are independent. Tap the selected rating to clear it.
- Expand a season to log episodes. Completing a series counts the remaining episodes on the completion date. Unchecking an episode returns the series to Watching.
- Statistics count completed movies and watched episodes over six calendar months. Total time uses movie runtimes and estimated episode durations. Missing durations contribute zero minutes. Genres are ranked by watched titles.
- Saved metadata and tracking live in the local SQLite database. Saved details remain usable offline. Images are cached separately and can expire. Remove from library deletes the title and its tracking history.
- Web persistence is unsupported. The mobile app uses sqflite.

## Verification

```powershell
flutter analyze
flutter test
```

Tests use mocked HTTP and in-memory storage. For a device smoke test, save a movie and mark a TV episode watched, restart offline, and check Library and Stats. Reconnect and open an available YouTube trailer.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB.

Data and artwork from [The Movie Database](https://www.themoviedb.org/). See the [TMDB attribution and licensing guidance](https://developer.themoviedb.org/docs/faq).
