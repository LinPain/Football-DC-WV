# Football DC WV

Football DC WV is a separate Android/iOS app shell for the existing DC Football
web game. The feature lives in `lib/football_dc_wv/`; its WebView opens the
deployed website so game menus, touch controls, Three.js graphics, authentication
and online matches use the same runtime as the web version.

The default site is `https://footbal.deeplearn.vn/`. Override it when building
for another deployment:

```sh
flutter run --dart-define=DC_WEB_URL=https://your-game-host/
```

## Build

```sh
flutter pub get
flutter run
```

Android supports API 24 and later. iOS builds need an Apple development team to
sign before installation on a physical iPhone.
