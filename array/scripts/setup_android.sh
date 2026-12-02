#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

flutter create --platforms=android --org com.ryzkeos --project-name peso_collector .

manifest=android/app/src/main/AndroidManifest.xml
kotlin_dir=android/app/src/main/kotlin/com/ryzkeos/peso_collector

sed -i 's/android:label="[^"]*"/android:label="Peso Collector"/' "$manifest"

mkdir -p "$kotlin_dir"
cp android_overlay/*.kt "$kotlin_dir/"

cp -r android_overlay/res/. android/app/src/main/res/

if ! grep -q 'com.ryzkeos.peso_collector.queue' "$manifest"; then
  sed -i 's#</application>#    <provider android:name=".QueueProvider" android:authorities="com.ryzkeos.peso_collector.queue" android:exported="true" />\n    </application>#' "$manifest"
fi

if ! grep -q 'com.ryzkeos.peso_collector.places' "$manifest"; then
  sed -i 's#</application>#    <provider android:name=".PlacesProvider" android:authorities="com.ryzkeos.peso_collector.places" android:exported="true" />\n    </application>#' "$manifest"
fi

rm -f test/widget_test.dart

grep -n 'android:label' "$manifest"
grep -n 'Provider' "$manifest"
ls "$kotlin_dir"
