# Akesis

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

Sign in or create an account with email confirmation. The app uses the connected Akesis Supabase project by default. Only the publishable client key is bundled. Row-level security restricts planner reads and writes to the owner. Each save checks the previous revision. If a second session has edited the planner, refresh from cloud before retrying the change.

On the original project the first load adapts active goals and habits, completed habit logs, tasks, journal entries, logged metrics and daily check-ins. The first save stores a separate planner snapshot. The source tables remain unchanged. Goals use their progress percentage, all habits are tracked daily, urgent tasks become high priority, mood is scaled from ten to five and undated tasks use creation dates. Detailed objective records and scheduling rules remain in the original tables.

Choose Continue on this device for a separate guest planner. Local entries stay in the browser profile or app storage. They are unencrypted, have no automatic backup and are cleared when you clear site or app data.

To host a separate backend, run planners.sql once on the new Supabase project and configure email confirmation. Set --dart-define=SUPABASE_URL=... and --dart-define=SUPABASE_ANON_KEY=... together when building. Use the public publishable key only.

## Insights

The chart shows 7, 28 or 90 days ending at the selected date. Select a bar to open a day. The comparison uses equal-length preceding periods. Each recorded day has equal weight. Numeric metrics accept a number followed by an optional unit. Names and units must match. Pearson correlation uses at least five paired days and requires both measures to vary. Sample entries are excluded. Associations are descriptive and do not establish causation.

## Native packages

The Akesis builds workflow produces separate artifacts per platform on master. Android uses a development signing key for testing. iOS is unsigned and requires a signing identity for physical devices. macOS is not notarized. Desktop bundles must be kept intact. Store publication requires the owner's signing credentials. The bundled DM Sans and DM Serif Display fonts use the licenses in assets.
