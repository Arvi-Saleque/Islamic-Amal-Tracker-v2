# Running Islamic Amal Tracker v2

This guide outlines the perfect way to configure, build, and run the **Islamic Amal Tracker v2** application on a local development machine and deploy it to a connected physical mobile device.

---

## 📋 Prerequisites

Before running the application, ensure the following are installed and configured:

1. **Flutter SDK**: Recommended version matching the project requirements (verify with `flutter --version`).
2. **Android SDK & Build Tools**: Properly configured for Android development.
3. **USB Debugging**: Enabled on your physical Android device.
4. **Device Connection**: Connect your phone to your PC via a USB cable. Ensure you allow USB debugging when prompted on the screen.

---

## 🛠️ Step-by-Step Execution Guide

Follow these steps in sequence to run the app perfectly:

### Step 1: Verify Connected Devices
Check that your mobile phone is properly connected and detected by Flutter:
```bash
flutter devices
```
*Expected Output:* You should see your device listed, for example:
> `RMX3834 (mobile) • 0N04326X50000C35 • android-arm64 • Android 13 (API 33)`

### Step 2: Install Dependencies
Run this command from the root of the project to download all the necessary package dependencies:
```bash
flutter pub get
```

### Step 3: Run Code Generation
The app uses **Drift/SQLite** for its offline-first local database. Run the following command to generate the database and model bindings (`app_database.g.dart`):
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Step 4: Generate Localization Files
Generate the English and Bangla translation bindings:
```bash
flutter gen-l10n
```

### Step 5: Verify via Test Suite (Optional)
Run the extensive unit and widget test suite to ensure the codebase is stable and correct:
```bash
flutter test
```

### Step 6: Run the App on the Connected Mobile
You can deploy and run the app directly on your connected mobile device.

#### Option A: Running in Local-Only (Offline-First) Mode
If you do not have Supabase credentials configured, the app will gracefully run in offline-first mode using Drift SQLite:
```bash
flutter run -d 0N04326X50000C35
```
*(You can also use `-d RMX3834` or simply `-d android` if it's the only connected Android device.)*

#### Option B: Running with Supabase Sync Enabled
To test remote synchronization features, supply your Supabase URL and Anonymous API Key at build time:
```bash
flutter run -d 0N04326X50000C35 --dart-define=SUPABASE_URL="https://your-project.supabase.co" --dart-define=SUPABASE_ANON_KEY="your-anon-key"
```

---

## 🔄 Running the App After Pulling Latest Changes

Whenever you pull new commits from the Git repository, there may be updates to dependencies, localizations, or Drift database schemas. To make sure you run the app safely with all the latest changes, run this update loop:

1. **Pull the latest updates:**
   ```bash
   git pull
   ```
2. **Fetch any new dependencies:**
   ```bash
   flutter pub get
   ```
3. **Clean the build cache (Recommended to prevent stale build conflicts):**
   ```bash
   flutter clean
   ```
4. **Regenerate database code and model schemas:**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
5. **Regenerate localization resources:**
   ```bash
   flutter gen-l10n
   ```
6. **Launch the application on your device:**
   ```bash
   flutter run -d 0N04326X50000C35
   ```

---

## ⚡ Hot Reload (`r`) vs. Hot Restart (`R`) vs. Full Rebuild

When developing and making changes, you do not always need to stop the app and run it again. Flutter provides powerful mechanisms to view updates instantly:

### 1. Press `r` (Hot Reload)
* **What it does:** Loads the code changes into the running VM and rebuilds the widget tree in under a second. It **preserves the current app state** (e.g., if you are on a specific page with entered text, it remains there).
* **When to use:** UI tweaks, layout fixes, styling adjustments, or minor logic edits inside build methods.

### 2. Press `shift + r` / `R` (Hot Restart)
* **What it does:** Recompiles the code and restarts the application from the start page, **losing the current app state**.
* **When to use:** 
  * After running `flutter gen-l10n` to update translation strings.
  * When changing initial state variables, constructors, or global provider/Riverpod declarations.
  * When changes to the code do not reflect during a standard hot reload.

### 3. When you MUST Stop and Run again (`q` followed by `flutter run`):
* **Drift DB Schema Changes:** If you edit tables/fields in the database code, you must stop the app, run `dart run build_runner build --delete-conflicting-outputs` to generate the new schema bindings, and then run the app again.
* **Native Android Changes:** If you change files in the `android/` directory (like `AndroidManifest.xml`, Gradle config files, or permissions).
* **Asset Additions:** If you add new images, fonts, or assets in the `assets/` folder and registered them in `pubspec.yaml`.
* **Adding Plugins:** If you add a package to `pubspec.yaml` that contains native code (e.g., a new hardware sensor or database plugin).

---



## 💡 Troubleshooting & Tips

* **Kotlin Gradle Plugin Warning:**
  You might notice warnings regarding the Kotlin Gradle Plugin (KGP). These warnings do not affect the current build and will be addressed in future plugin upgrades.
* **USB Debugging Disconnects:**
  If the device disappears, re-plug the USB cable and verify that USB debugging is active.
* **Obsolete Source Warnings:**
  Warnings like `source value 8 is obsolete` are related to external plugins target Java versions. These are safe to ignore.
