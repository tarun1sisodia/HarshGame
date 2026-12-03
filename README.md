# HarshGame

Simple space shooter game built with Flutter + Flame.

Drag to move. Auto-fire is on. Boss every 5 waves.

## Run

```sh
sh scripts/restore_android_assets.sh
flutter pub get
flutter run
```

Note: launcher icons and the Gradle wrapper jar are not stored in git (binary files). Run the script above once after cloning, and the GitHub Actions pipeline runs it automatically before every build.

## Build Android

```sh
flutter build apk --debug
flutter build appbundle --release
```
