# Vừa Ngon Vừa Hời (mobile)

Flutter app for Android and iOS. Talks to the NestJS API (`vuangon-vuahoi-be`).

```sh
flutter run                                              # staging API (https://api.vnvh.huybuu.site)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000  # local API from the Android emulator
flutter analyze && flutter test
```

Bundle id: `vn.id.vuangonvuahoi.app`. Fonts (Be Vietnam Pro, Bricolage Grotesque, SIL OFL) are bundled in `assets/fonts`.

Architecture (BLoC + clean architecture), logging and the add-a-feature checklist: [AGENTS.md](AGENTS.md).
