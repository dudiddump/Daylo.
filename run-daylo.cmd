@echo off
cd /d "%~dp0"
flutter run -d chrome --web-port=8080 --dart-define-from-file=daylo.local.json
