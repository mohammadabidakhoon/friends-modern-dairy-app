name: Build Friends Modern Dairy APK

on:
  workflow_dispatch:
  push:
    branches: [ main, master ]

jobs:
  build-apk:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '17'

      - name: Set up Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.24.0'
          channel: 'stable'

      - name: Create Android project files
        run: flutter create . --platforms=android --project-name friends_modern_dairy_app

      - name: Update Kotlin plugin version for modern dependencies
        run: |
          python3 - <<'EOF'
          import re, glob

          for path in glob.glob("android/**/settings.gradle*", recursive=True) + glob.glob("android/**/build.gradle*", recursive=True):
              with open(path, "r") as f:
                  text = f.read()
              updated = re.sub(
                  r'(id\s+["\']org\.jetbrains\.kotlin\.android["\']\s+version\s+["\'])[^"\']+(["\'])',
                  r'\g<1>1.9.24\2',
                  text,
              )
              updated = re.sub(
                  r'(ext\.kotlin_version\s*=\s*["\'])[^"\']+(["\'])',
                  r'\g<1>1.9.24\2',
                  updated,
              )
              with open(path, "w") as f:
                  f.write(updated)
          EOF

      - name: Enable camera and notification permissions in AndroidManifest.xml
        run: |
          python3 - <<'EOF'
          manifest_path = "android/app/src/main/AndroidManifest.xml"
          with open(manifest_path, "r") as f:
              content = f.read()

          perms = [
              '<uses-permission android:name="android.permission.CAMERA" />',
              '<uses-feature android:name="android.hardware.camera" android:required="false" />',
              '<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />',
              '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />',
              '<uses-permission android:name="android.permission.WAKE_LOCK" />',
          ]
          for p in perms:
              if p not in content:
                  content = content.replace("<application", p + "\n\n    <application", 1)

          with open(manifest_path, "w") as f:
              f.write(content)
          EOF

      - name: Install dependencies
        run: flutter pub get

      - name: Build release APK
        run: flutter build apk --release

      - name: Upload APK artifact
        uses: actions/upload-artifact@v4
        with:
          name: Friends-Modern-Dairy-APK
          path: build/app/outputs/flutter-apk/app-release.apk
