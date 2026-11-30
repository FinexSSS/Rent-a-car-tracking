# RoadLedger: Rent-a-Car Tracking

An offline-first mobile app for a small rent-a-car business. It tracks each car's daily trips,
earnings and expenses, plus month-end maintenance, and shows the net profit per day and per month.

**Try it:** https://finexsss.github.io/Rent-a-car-tracking/ (the web build; data stays in your
browser)

## What it does

- **Cars**: add, edit and archive cars (name, type, number plate); archived cars keep their
  records and can be restored
- **Daily entries**: one per car per day, with the route and itemised earnings and expenses;
  the day's net updates as you type, and an entry can be edited or deleted
- **Any month**: step back through previous months for every car
- **Monthly summary**: earnings, trip expenses, month-end maintenance and **net profit**
  (maintenance is included), with a day-by-day list
- **Maintenance**: month-end costs per car (service, oil, tyres, battery, brakes…)
- **Business overview**: all cars in one month, ranked by profit, and the month copied as CSV for
  a spreadsheet
- **Backup and restore**: everything stays on the phone with no account or server, so the whole
  ledger can be copied out as text and restored on a new phone
- Money in the business's currency (৳ BDT by default, also $ and €); light and dark themes

## How it's built

| Part | Used |
| --- | --- |
| Language / UI | Dart, Flutter (Material 3) |
| Storage | Hive: local, offline, no server or database setup |
| Data model | `Profile`, `Car`, `DailyLog` + `LineItem`, `Maintenance` + `MaintenanceItem` (Hive type adapters) |
| Money | Stored as integer minor units (paisa/cents) to avoid floating-point errors; formatted with `intl` |
| Other packages | `path_provider`, `uuid`, `collection` |

```
lib/
  main.dart                     Hive setup, theme, first-run gate (profile setup or car list)
  models/                       Hive data classes and money formatting
  screens/
    profile_setup_screen.dart   first-run business profile
    car_list_screen.dart        list / add / edit / archive cars
    car_screen.dart             a car's daily logs, summary and maintenance tabs
    daily_log_editor.dart       add or edit a day's route, expenses and earnings
    monthly_summary_screen.dart month totals and daily nets
    maintenance_screen.dart     month-end maintenance items
```

## Run it

Needs Flutter (stable).

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generates the Hive adapters
flutter run                                                # Android or Chrome
flutter test
flutter build apk --release
```

CI analyzes and tests every push, including a widget test that sets up a business, adds a car
and logs a day on a 360×760 phone screen (Flutter fails the test on any layout overflow). Pushes
to `main` deploy the web build to GitHub Pages and build a release APK as a workflow artifact.
