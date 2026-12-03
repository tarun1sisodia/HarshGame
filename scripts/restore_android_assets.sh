#!/bin/sh
set -e
cd "$(dirname "$0")/.."
for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  f="android/app/src/main/res/mipmap-$d/ic_launcher.png"
  if [ ! -f "$f" ]; then
    mkdir -p "android/app/src/main/res/mipmap-$d"
    curl -fsSL -o "$f" "https://raw.githubusercontent.com/flutter/flutter/stable/packages/flutter_tools/templates/app/android.tmpl/app/src/main/res/mipmap-$d/ic_launcher.png"
  fi
done
jar="android/gradle/wrapper/gradle-wrapper.jar"
if [ ! -f "$jar" ]; then
  curl -fsSL -o "$jar" "https://raw.githubusercontent.com/gradle/gradle/v9.5.0/gradle/wrapper/gradle-wrapper.jar"
fi
echo "Android assets restored."
