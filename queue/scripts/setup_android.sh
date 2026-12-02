#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

flutter create --platforms=android --org com.ryzkeos --project-name peso_queue .

manifest=android/app/src/main/AndroidManifest.xml
kotlin_dir=android/app/src/main/kotlin/com/ryzkeos/peso_queue

sed -i 's/android:label="[^"]*"/android:label="Peso Queue"/' "$manifest"

mkdir -p "$kotlin_dir"
cp android_overlay/*.kt "$kotlin_dir/"

cp -r android_overlay/res/. android/app/src/main/res/

if ! grep -q 'com.ryzkeos.peso_collector.queue' "$manifest"; then
  if grep -q '</queries>' "$manifest"; then
    sed -i 's#</queries>#    <package android:name="com.ryzkeos.peso_collector" />\n        <provider android:authorities="com.ryzkeos.peso_collector.queue" />\n    </queries>#' "$manifest"
  else
    sed -i 's#<application#<queries>\n        <package android:name="com.ryzkeos.peso_collector" />\n        <provider android:authorities="com.ryzkeos.peso_collector.queue" />\n    </queries>\n    <application#' "$manifest"
  fi
fi

rm -f test/widget_test.dart

grep -n 'android:label' "$manifest"
grep -n 'peso_collector' "$manifest"
ls "$kotlin_dir"
