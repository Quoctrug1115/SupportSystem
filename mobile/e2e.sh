#!/usr/bin/env bash
# Runs the demo scenarios on the connected phone or emulator, against an API with its own database.
# Started by `make e2e-mobile`, which builds the test version of the app first.
# It replaces the installed app. `make phone` puts the normal one back.
set -euo pipefail
cd "$(dirname "$0")"
adb=${ADB:-adb}

# Android drops the connection for a moment while it starts, so the answer must be the same twice.
ready() { [ "$($adb shell getprop sys.boot_completed 2>/dev/null)" = 1 ]; }
echo "Connect a phone or start an emulator now."
until ready && sleep 4 && ready; do sleep 1; done

(cd ../backend && exec .venv/bin/python -m tests.e2e_server) &
server=$!
trap 'kill $server; $adb reverse --remove tcp:8000 || true' EXIT
until curl -sf -o /dev/null http://127.0.0.1:8001/api/v1/health; do
  kill -0 $server # stop here if the server could not start
  sleep 0.5
done

$adb reverse tcp:8000 tcp:8001 # the app asks for port 8000 and reaches the test API
flutter drive --driver test_driver/integration_test.dart --target integration_test/app_test.dart \
  --use-application-binary build/app/outputs/flutter-apk/app-debug.apk
