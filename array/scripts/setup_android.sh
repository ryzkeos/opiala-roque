#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

flutter create --platforms=android --org com.ryzkeos --project-name peso_collector .

sed -i 's/android:label="[^"]*"/android:label="Peso Collector"/' android/app/src/main/AndroidManifest.xml

rm -f test/widget_test.dart

grep -n 'android:label' android/app/src/main/AndroidManifest.xml
