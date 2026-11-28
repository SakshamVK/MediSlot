# MediSlot

A clinic appointment booking app built with Flutter. Browse doctors, pick a
date and time, and manage your bookings, with a reminder notification two
hours before each appointment. Everything works offline; bookings are stored
on the device.


## Screenshots

<table>
  <tr>
    <th>Home</th>
    <th>Doctor Profile</th>
    <th>Booking</th>
    <th>Confirmation</th>
    <th>My Appointments</th>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/home.jpeg" width="140" alt="Home Screen" />
    </td>
    <td align="center">
      <img src="docs/screenshots/doctor.jpeg" width="140" alt="Doctor Profile" />
    </td>
    <td align="center">
      <img src="docs/screenshots/booking.jpeg" width="140" alt="Booking Screen" />
    </td>
    <td align="center">
      <img src="docs/screenshots/confirmation.jpeg" width="140" alt="Confirmation Screen" />
    </td>
    <td align="center">
      <img src="docs/screenshots/appointments.jpeg" width="140" alt="My Appointments Screen" />
    </td>
  </tr>
</table>

## Features

- **Find a doctor**: live search (name, specialty, clinic) and specialty filter
  chips built from the data, plus a top-rated doctor highlight.
- **Doctor profile**: bio, qualifications, experience, rating, clinic and fee.
- **Book a slot**: 7-day date strip and a time-slot grid. Slots that are
  already booked or whose time has passed are disabled.
- **Validated form**: name, 10-digit Indian mobile number and reason, with
  inline error messages. A missing time slot is flagged inline too.
- **Confirmation**: summary with a short booking reference and a note on
  whether the reminder was scheduled.
- **My appointments**: Upcoming and Past tabs, cancel (with confirmation),
  reschedule from a bottom sheet, and empty states for both tabs.
- **Reminders**: a local notification 2 hours before each appointment.
  Cancelling removes it, rescheduling moves it, and tapping it opens
  My Appointments.
- **Persistence**: appointments survive app restarts. Unreadable stored data
  is backed up rather than overwritten.
- **Haptics**: selection feedback for specialty chips and time slots,
  stronger feedback on a successful booking.

## Tech stack

| Concern | Choice |
| --- | --- |
| Framework | Flutter (Dart 3.8+) |
| State management | Riverpod |
| Navigation | go_router |
| Local storage | shared_preferences (JSON) |
| Reminders | flutter_local_notifications + timezone |
| Formatting / ids | intl, uuid |

## Getting started

Requires Flutter 3.32 or newer (Dart 3.8.1+).

```bash
git clone https://github.com/SakshamVK/MediSlot.git
cd MediSlot
flutter pub get
flutter run
```

Generate the launcher icons (only needed if you change `assets/icon/`):

```bash
dart run flutter_launcher_icons
```

Run the tests:

```bash
flutter test
```

Build an installable Android APK (signed with the debug key, which is fine for
demos but not for the Play Store):

```bash
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

On Android 13+ the app asks for notification permission the first time you
book. Reminders use an inexact alarm, so they can arrive a few minutes late
while the device is idle.

## Architecture

```
lib/
├── main.dart                 App entry: notification setup + ProviderScope
├── core/
│   ├── errors/               BookingException (user-facing messages)
│   ├── router/               go_router routes
│   ├── theme/                Colours and Material 3 theme
│   └── utils/                Slot label -> DateTime helpers
├── data/                     Mock doctors and time slots
├── models/                   Doctor, Appointment (JSON + derived status)
├── providers/                Riverpod state (doctors, filters, appointments)
├── services/                 StorageService, NotificationService
├── screens/                  Home, DoctorDetail, Booking, Confirmation,
│                             Appointments
└── widgets/                  DoctorCard, DoctorImage, SpecialtyChip,
                              TimeSlot, AppointmentCard
```

Data flow:

```
Screens ──watch──▶ Riverpod providers ──▶ StorageService (shared_preferences)
   │                      │
   └── user actions ──▶ AppointmentNotifier ──▶ NotificationService (reminders)
```

`AppointmentNotifier` is the single place where bookings change. It enforces
the rules (no double-booking, no past times), persists the list, and keeps
reminders in sync, so screens only display state and call its methods.

## Key decisions

- **Riverpod + a single notifier** keeps business rules out of widgets and
  makes them unit-testable without a UI (see `test/`).
- **go_router with path parameters** (`/doctor/:id`, `/booking/:id`) keeps
  screens decoupled; they receive ids, not objects.
- **shared_preferences for storage**: the data is a small list, so a JSON
  blob is enough. Loading is per-record tolerant, so one bad entry cannot
  wipe the rest.
- **Derived status**: an upcoming appointment whose time has passed is shown
  as Completed, computed from the date and time rather than stored.
- **Mock data, no backend**: doctors and time slots are local constants so the
  app runs anywhere with no setup.

## Testing

`flutter test` runs:

- **Slot time helpers**: 12-hour parsing, midnight/noon edge cases, past checks.
- **Booking rules**: conflicts, past times, cancel frees the slot, reschedule.
- **Persistence**: restart round-trip, corrupt data backup, bad-record skipping.
- **TimeSlot widget**: a tap reaches `onTap`; unavailable slots ignore taps.

A manual pass/fail checklist for a fresh install is in
[`docs/QA_CHECKLIST.md`](docs/QA_CHECKLIST.md).

## Known limitations

- Doctors, availability and bookings are local to the device; there is no
  backend, login or sync. Slot availability only reflects bookings made on
  this device.
- Doctor photos load from the network (placeholders are shown while loading or
  offline). Bundle them as assets for fully offline use.
- Reminders are verified on Android. iOS is configured but has not been tested
  on a device.
- Only one clinic location (Navi Mumbai) is mocked.

## Possible next steps

- Backend API with real availability, auth and push notifications.
- Move storage to SQLite/Drift if the data grows.
- Calendar export and a patient profile screen.
