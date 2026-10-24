# RoadLedger: Rent-a-Car Tracking

An offline-first mobile app for a small rent-a-car business. It tracks each car's daily trips,
earnings and expenses, plus month-end maintenance, and shows the net profit per day and per month.

The Flutter source is in `RoadLedger_MVP_Flutter.zip`.

## What it does

- **Business profile**: business name, owner and currency (BDT by default, shown as ৳)
- **Cars**: add, edit and archive cars with name, type and number plate
- **Daily log**: one entry per car per day, with route (from → to), expense lines (gas, toll,
  driver, parking…) and earning lines; totals and net update live
- **Monthly summary**: days logged, total earnings, total expenses and net, with a daily net list
  in green or red
- **Maintenance**: month-end costs per car (tyres, suspension, oil, battery, service…)
- Light and dark Material 3 themes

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

Needs Flutter 3.22+.

```bash
# unzip RoadLedger_MVP_Flutter.zip, then inside RoadLedger/
flutter pub get
flutter create .        # adds android/ios folders if missing
dart run build_runner build   # generates the Hive adapters
flutter run
flutter build apk --release   # Android APK
```
