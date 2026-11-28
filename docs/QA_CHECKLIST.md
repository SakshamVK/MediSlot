# Manual QA checklist

Run on a **fresh install** (uninstall first, or clear app data). Tick each
item and note the device and Android version.

Device: ________  Android: ____  Build: debug / release

## 1. First launch
- [ ] App opens to Home with no crash; name shows as "MediSlot"
- [ ] Launcher icon is the MediSlot icon
- [ ] Greeting matches the time of day
- [ ] All specialty chips work, including General Physician
- [ ] Search filters the list; the X clears the text **and** the filter
- [ ] A search with no match shows the empty state; "Clear filters" resets it
- [ ] Photos show a spinner, then the image (or a person icon if offline)

## 2. Booking
- [ ] Tapping a time slot selects it and gives a light haptic tick
- [ ] Past times today are struck out and cannot be selected
- [ ] "Confirm Appointment" with an empty form shows inline errors
- [ ] Valid form but no slot shows "Please select a time slot"
- [ ] Phone field accepts digits only (max 10, starts with 6-9)
- [ ] Confirm shows a spinner; double-tapping does not book twice
- [ ] Notification permission prompt appears (Android 13+)
- [ ] Confirmation shows a short ID (MS-XXXXXX) and a reminder note
- [ ] Android Back on Confirmation goes Home, not back to the form

## 3. My appointments
- [ ] New booking is under Upcoming
- [ ] Booking the same doctor, date and slot again is blocked (slot struck out)
- [ ] Cancel asks for confirmation; Keep it does nothing
- [ ] After cancelling, it moves to Past as Cancelled and the slot is free again
- [ ] Reschedule moves it to the new date/slot (old slot becomes free)
- [ ] Reschedule offers no past times for today
- [ ] Empty states appear for both tabs when there is nothing to show

## 4. Persistence
- [ ] Force-close the app and reopen: all appointments are still there
- [ ] Cancelled and rescheduled changes are still there
- [ ] Restart the phone: appointments still load

## 5. Reminders
Tip: to test quickly, temporarily change `Duration(hours: 2)` in
`notification_service.dart` to `Duration(minutes: 1)`, book a slot more than a
minute away, and lock the phone.
- [ ] Reminder arrives with the MediSlot status-bar icon (white cross)
- [ ] Tapping it opens My Appointments
- [ ] Cancelling an appointment stops its reminder
- [ ] With notifications turned off, Confirmation says they are off

## 6. Release build
- [ ] `flutter build apk --release` installs and all of the above still works
- [ ] Reminder icon still shows in the release build (not a blank square)
