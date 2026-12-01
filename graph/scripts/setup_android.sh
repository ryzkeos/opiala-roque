#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

flutter create --platforms=android --org com.ryzkeos --project-name peso_graph .

manifest=android/app/src/main/AndroidManifest.xml
kotlin_dir=android/app/src/main/kotlin/com/ryzkeos/peso_graph

sed -i 's/android:label="[^"]*"/android:label="Peso Graph"/' "$manifest"

mkdir -p "$kotlin_dir"
cp android_overlay/*.kt "$kotlin_dir/"

cp -r android_overlay/res/. android/app/src/main/res/

if ! grep -q 'android.permission.INTERNET' "$manifest"; then
  sed -i 's#<manifest \(.*\)>#<manifest \1>\n    <uses-permission android:name="android.permission.INTERNET" />\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />#' "$manifest"
fi

if ! grep -q 'com.ryzkeos.peso_collector.places' "$manifest"; then
  visible='        <package android:name="com.ryzkeos.peso_collector" />\n        <provider android:authorities="com.ryzkeos.peso_collector.queue" />\n        <provider android:authorities="com.ryzkeos.peso_collector.places" />'
  if grep -q '</queries>' "$manifest"; then
    sed -i "s#</queries>#$visible\n    </queries>#" "$manifest"
  else
    sed -i "s#</manifest>#    <queries>\n$visible\n    </queries>\n</manifest>#" "$manifest"
  fi
fi

rm -f test/widget_test.dart

grep -n 'android:label' "$manifest"
grep -n 'uses-permission\|package android\|provider android' "$manifest"
ls "$kotlin_dir"
ls android/app/src/main/res/mipmap-xxxhdpi
