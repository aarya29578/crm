# API Configuration & `--dart-define` Onboarding Guide

This guide explains how the Silgate CRM Flutter app configures its API base URL across **Local LAN (Debug)**, **Staging**, and **Production** builds using compile-time `--dart-define` flags, `AppConfig`, and `.vscode/launch.json`.

---

## 1. What This Setup Is (Architecture Overview)

### Compile-Time Configuration (`AppConfig`)
The single source of truth for environment and network configuration is **`lib/core/config/app_config.dart`**:

```dart
static const String baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.silgatecrm.com/api/v1',
);
```

- `String.fromEnvironment('API_BASE_URL', ...)` is evaluated at **compile time** (when Flutter compiles your Dart code into the app binary).
- If you pass `--dart-define=API_BASE_URL=...`, Flutter bakes that URL into `AppConfig.baseUrl`.
- If you omit `--dart-define`, it safely falls back to the Production HTTPS URL: **`https://api.silgatecrm.com/api/v1`**.

### Single Source of Truth Flow
Every HTTP call in the app—both new Clean Architecture features and legacy CRM endpoints—reads from `AppConfig.baseUrl`:

```text
--dart-define=API_BASE_URL=... (optional; defaults to https://api.silgatecrm.com/api/v1)
        │
        ▼
AppConfig.baseUrl  (lib/core/config/app_config.dart:9-12)
        ├──► DioClient BaseOptions.baseUrl  (lib/core/network/dio_client.dart:35)
        │      └─ Used by all new Clean Architecture data sources (e.g., AuthRemoteDataSource)
        └──► String get link => AppConfig.baseUrl  (lib/constants.dart:9)
               └─ Bridges all legacy DioApi endpoints without breaking existing callers
```

### Other Constants in `AppConfig`
In **`lib/core/config/app_config.dart`**, you will also find:
- **Standard Dio Timeouts (`L15–17`):**
  - `connectTimeout = Duration(seconds: 15)`
  - `receiveTimeout = Duration(seconds: 20)`
  - `sendTimeout = Duration(seconds: 15)`
- **Mobile Sign-Up Feature Flag (`L21`):**
  - `static const bool enableMobileSignUp = true;` — Controls visibility of the Sign-Up link on `LoginPage` (`lib/features/auth/presentation/pages/login_page.dart:191`). **Always verify whether `enableMobileSignUp` should be flipped to `false` before cutting a production release.**

### Two-Layer Transport Security Guard
To prevent cleartext HTTP (`http://`) from ever shipping to production users, transport security is enforced at **two independent layers**:

1. **Dart Runtime Guard (`lib/main.dart:21` → `lib/core/config/app_config.dart:24-30`):**
   - `AppConfig.validateConfig()` runs at app startup right after `WidgetsFlutterBinding.ensureInitialized()`.
   - In **Debug/Profile** builds (`kReleaseMode == false`), `http://` LAN URLs are permitted for local office testing.
   - In **Release** builds (`kReleaseMode == true`), any `baseUrl` that does not start with `https://` immediately throws a `StateError`:
     > `'Release builds must use an HTTPS API_BASE_URL. Found: $baseUrl'`
2. **Android OS Manifest Guard:**
   - **`android/app/src/debug/AndroidManifest.xml:8`** sets `<application android:usesCleartextTraffic="true" />`, enabling local `http://` traffic **strictly in debug builds**.
   - **`android/app/src/main/AndroidManifest.xml`** intentionally omits `android:usesCleartextTraffic`, so Android 9+ (API 28+) defaults to **`false`** and blocks cleartext HTTP at the OS level in all release builds.

---

## 2. Why We Use `--dart-define` Instead of Hardcoding URLs

- **Zero hardcoded LAN IPs in `lib/`:** Eliminates the risk of accidentally committing a developer's `192.168.x.x` IP or shipping a broken release APK pointing to an unreachable local server.
- **Zero code edits to switch environments:** Switch between Local LAN HTTP, Staging HTTPS, and Production HTTPS purely via launch configuration or CLI flags—no dirty Git diffs in `constants.dart`.
- **Compile-time safety & guaranteed HTTPS in release:** `AppConfig.baseUrl` is a `static const String` backed by both `validateConfig()` and Android's release manifest default.

---

## 3. How to Use It (Complete Practical Guide)

### A. VS Code One-Click Launch (Recommended for Daily Dev)
1. Open the **Run and Debug** panel in VS Code (`Ctrl + Shift + D`).
2. Select a configuration from the dropdown (backed by **`.vscode/launch.json`**):
   - **`CRM (Local LAN HTTP)`** — Runs `lib/main.dart` with:
     ```text
     --dart-define API_BASE_URL=http://192.168.200.55:8010/api/v1
     ```
     Use this when testing against the local office LAN backend.
   - **`CRM (Production HTTPS)`** — Runs `lib/main.dart` with **no** `--dart-define`, so `AppConfig.baseUrl` automatically falls back to:
     ```text
     https://api.silgatecrm.com/api/v1
     ```
3. Press **`F5`** to launch.

> **Git Note:** `.vscode/launch.json` is tracked in Git. If your local backend runs on a different IP or port than `192.168.200.55:8010`, prefer passing `--dart-define` in the terminal (or avoid committing your personal LAN IP).

---

### B. Running From Terminal (`flutter run`)

- **Default (Production HTTPS fallback):**
  ```bash
  flutter run
  ```
- **Local Office LAN Backend (HTTP):**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://192.168.200.55:8010/api/v1
  ```
- **Custom Local or Staging Backend:**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://<YOUR_IP>:<PORT>/api/v1
  ```

---

### C. Building Release APKs & Play Store Bundles (`flutter build`)

- **Standard Production Release APK** *(uses default `https://api.silgatecrm.com/api/v1` automatically)*:
  ```bash
  flutter build apk --release
  ```
- **Split-per-ABI Production APK** *(smaller per-architecture download size)*:
  ```bash
  flutter build apk --release --split-per-abi
  ```
- **Play Store App Bundle (AAB):**
  ```bash
  flutter build appbundle --release
  ```
- **Custom HTTPS Staging / Production Release APK:**
  ```bash
  flutter build apk --release --dart-define=API_BASE_URL=https://your-staging-domain.com/api/v1
  ```

> **Warning — HTTP Release Builds Are Intentionally Blocked:**
> Running `flutter build apk --release --dart-define=API_BASE_URL=http://...` will **crash immediately on startup** with `StateError` inside `AppConfig.validateConfig()`, and cleartext HTTP traffic is also blocked by Android's release manifest. Never pass an `http://` URL to a `--release` build.

---

## 4. Build & Run Behavior Matrix (Quick Reference)

| Scenario | Resolved `AppConfig.baseUrl` | `validateConfig()` | Android Cleartext Allowed? |
| :--- | :--- | :---: | :---: |
| **1. Plain `flutter run`** *(no `--dart-define`)* | `https://api.silgatecrm.com/api/v1` | **PASS** | Yes *(debug manifest)* |
| **2. VS Code `CRM (Local LAN HTTP)`** | `http://192.168.200.55:8010/api/v1` | **PASS** *(`kReleaseMode == false`)* | Yes *(debug manifest)* |
| **3. VS Code `CRM (Production HTTPS)`** | `https://api.silgatecrm.com/api/v1` | **PASS** | Yes *(debug manifest)* |
| **4. `flutter build apk --release`** *(no `--dart-define`)* | `https://api.silgatecrm.com/api/v1` | **PASS** | No *(blocked by OS default)* |
| **5. `flutter build apk --release --dart-define=API_BASE_URL=https://...`** | Custom `https://...` URL | **PASS** | No *(blocked by OS default)* |
| **6. `flutter build apk --release --dart-define=API_BASE_URL=http://...`** | Custom `http://...` URL | **THROWS `StateError`** | No *(blocked by OS default)* |

---

## 5. Common Gotchas & FAQ for New Joiners

### 1. *"I ran plain `flutter run` — why is it hitting Production instead of my local backend?"*
Because `AppConfig.baseUrl` defaults to the Production HTTPS fallback (`https://api.silgatecrm.com/api/v1`) whenever `API_BASE_URL` is not passed. To hit your local LAN backend, select **`CRM (Local LAN HTTP)`** in VS Code (`Ctrl + Shift + D` → `F5`) or pass `--dart-define=API_BASE_URL=http://<YOUR_IP>:8010/api/v1` in the terminal.

### 2. *"I changed `API_BASE_URL` and pressed Hot Reload (`r`) — why didn't it update?"*
`String.fromEnvironment('API_BASE_URL')` is a **compile-time** constant. Hot Reload (`r`) and Hot Restart (`R`) do not re-read `--dart-define` flags. You must **stop the app completely and re-run** it with the new flag.

### 3. *"Why did my release APK crash immediately on launch with `StateError`?"*
A non-HTTPS `API_BASE_URL` (e.g., `http://192.168.x.x:...`) was passed to a `--release` build. `AppConfig.validateConfig()` (`lib/core/config/app_config.dart:24-30`) intentionally blocks release builds from using cleartext HTTP. Rebuild without `--dart-define` (for default Production HTTPS) or pass a valid `https://` URL.

### 4. *"How do I verify which URL my running app actually booted with?"*
In debug builds, check the very first `[AUTH-TRACE][BOOT]` line in your VS Code Debug Console (logged from `lib/main.dart:26-30`):
```text
[AUTH-TRACE][BOOT] config_and_prefs_ready | baseUrl=http://192.168.200.55:8010/api/v1, prefsReady=true
```
You will also see the resolved full request URL in Dio's debug `LogInterceptor` output on the first API call.
