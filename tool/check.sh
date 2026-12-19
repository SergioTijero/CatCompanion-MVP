#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
./tool/flutterw pub get
./tool/flutterw dart format --output=none --set-exit-if-changed lib test integration_test test_driver
./tool/flutterw analyze
./tool/flutterw test
