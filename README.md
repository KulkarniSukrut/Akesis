# Akesis

[Open the web app](https://kulkarnisukrut.github.io/Akesis/) · [Download the latest signed Android release](https://github.com/KulkarniSukrut/Akesis/releases/latest) · [Build status](https://github.com/KulkarniSukrut/Akesis/actions)


A Flutter daily planner with a calendar, tasks, recurring daily habits, long-term goals, journal entries, measurements and one mood check-in per day.

## Try the web build

With Node.js installed, run `node preview.cjs` from this directory and open http://127.0.0.1:51843. If the prebuilt build/web folder is absent, build first. For hosting, serve the contents of build/web from the site root over HTTPS.

Choose **Add sample entries** for a guided starting point. Remove the examples from the overview when finished. Saving a sample through its editor keeps it as your own entry. On wide screens each mark beside the date opens a day. Hover to see the date and entry count. Use the calendar for longer jumps. Click a habit square to toggle a day or the name to edit. Deleting a habit deletes its history. Goals span all dates.

## Build from source

Tested with Flutter 3.50.4 and Dart 3.14.4 on Windows. Use an external Flutter installation. Old SDK copies in the upstream repository are unrelated to the app. On Windows enable Git long paths for checkout or use a sparse checkout of the application folders.

```
flutter pub get
flutter test
dart analyze lib test
flutter build web --release --no-web-resources-cdn
```


## Accounts and data

Sign in or create an account with email confirmation. The app uses the connected Akesis Supabase project by default. Only the publishable client key is bundled. Row-level security restricts planner reads and writes to the owner. Each save checks the previous revision. Active cloud planners refresh every ten seconds and on returning to the app. Edits pause incoming refreshes. A conflicting save is rejected and the app requests the latest version before you retry. Guest data stays on one device.

On the original project the first load adapts active goals and habits, completed habit logs, tasks, journal entries, logged metrics and daily check-ins. The first save stores a separate planner snapshot. The source tables remain unchanged. Goals use their progress percentage, all habits are tracked daily, urgent tasks become high priority, mood is scaled from ten to five and undated tasks use creation dates. Detailed objective records and scheduling rules remain in the original tables.

Choose Continue on this device for a separate guest planner. Local entries stay in the browser profile or app storage. They are unencrypted, have no automatic backup and are cleared when you clear site or app data.

To host a separate backend, run planners.sql once on the new Supabase project and configure email confirmation. Set --dart-define=SUPABASE_URL=... and --dart-define=SUPABASE_ANON_KEY=... together when building. Use the public publishable key only.

## Insights

The chart shows 7, 28 or 90 days ending at the selected date. Select a bar to open a day. The comparison uses equal-length preceding periods. Each recorded day has equal weight. Numeric metrics accept a number followed by an optional unit. Names and units must match. Pearson correlation uses at least five paired days and requires both measures to vary. Sample entries are excluded. Associations are descriptive and do not establish causation.

## Native packages

The Akesis builds workflow produces separate artifacts per platform on master. Android CI produces an unsigned artifact. For a local signed release, use the Windows script below. iOS is unsigned and requires a signing identity for physical devices. macOS is not notarized. Desktop bundles must be kept intact. Store publication requires the owner's signing credentials. The bundled DM Sans and DM Serif Display fonts use the licenses in assets.

## Production

The live planner is hosted at https://kulkarnisukrut.github.io/Akesis/ and runs the Supabase client directly in the browser. Use your Akesis email and password. Guest data is specific to the current origin and never uploaded automatically. The Pages workflow tests and publishes web changes from master.

Android updates must use the same release key and a higher version code. Run ./android/release.ps1 on the signing PC with Flutter and Android SDK installed. It expects a private PKCS12 keystore with the akesis alias and a Windows DPAPI-protected password under the current local app data directory. Never commit those files. The release certificate SHA-256 fingerprint is 35:E2:F9:BE:7F:1B:D6:7A:79:1F:5C:A4:10:C2:49:23:6B:1A:82:F9:2B:3F:56:3F:CB:2F:7E:59:8C:7E:E3:CB.

## Authentication and testing

Use the app account created under Supabase Authentication. Dashboard credentials are separate. For confirmation and password reset, set the Supabase site URL to the hosted URL above. Open reset links in the browser where you requested them. Public email delivery needs a verified custom SMTP sender. A successful auth request does not guarantee receipt. Android sessions use system-backed storage. Web sessions use the browser profile.

The Browser and Android sync workflow uses a disposable local Supabase instance and Mailpit, with synthetic credentials that are only valid on that runner. It checks email confirmation, a write in Chrome, sign-in and completion on Android, and a fresh read and stale-write rejection in Chrome. Never point those tests at production.
