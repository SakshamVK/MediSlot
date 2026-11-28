import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medislot/core/errors/booking_exception.dart';
import 'package:medislot/models/appointment.dart';
import 'package:medislot/providers/appointment_provider.dart';
import 'package:medislot/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _doctorId = 'doc_001';
const _otherDoctorId = 'doc_002';

DateTime _inDays(int days) => DateTime.now().add(Duration(days: days));

Future<ProviderContainer> _newContainer() async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await container.read(appointmentProvider.notifier).initialized;
  return container;
}

Future<String> _book(
  ProviderContainer container, {
  String doctorId = _doctorId,
  required DateTime date,
  String slot = '10:00 AM',
}) {
  return container
      .read(appointmentProvider.notifier)
      .bookAppointment(
        doctorId: doctorId,
        date: date,
        timeSlot: slot,
        patientName: 'Test Patient',
        phone: '9876543210',
        reason: 'Routine check-up',
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('booking', () {
    test('stores the appointment and marks the slot as booked', () async {
      final container = await _newContainer();
      final date = _inDays(2);

      final id = await _book(container, date: date);

      final appointments = container.read(appointmentProvider);
      expect(appointments, hasLength(1));
      expect(appointments.single.id, id);
      expect(appointments.single.status, AppointmentStatus.upcoming);

      final notifier = container.read(appointmentProvider.notifier);
      expect(notifier.getBookedSlots(_doctorId, date), ['10:00 AM']);
    });

    test(
      'rejects a second booking for the same doctor, date and slot',
      () async {
        final container = await _newContainer();
        final date = _inDays(2);

        await _book(container, date: date);

        await expectLater(
          () => _book(container, date: date),
          throwsA(isA<BookingException>()),
        );
      },
    );

    test('allows the same slot with a different doctor', () async {
      final container = await _newContainer();
      final date = _inDays(2);

      await _book(container, date: date);
      await _book(container, doctorId: _otherDoctorId, date: date);

      expect(container.read(appointmentProvider), hasLength(2));
    });

    test('rejects a time that has already passed', () async {
      final container = await _newContainer();

      await expectLater(
        () => _book(container, date: _inDays(-1)),
        throwsA(isA<BookingException>()),
      );
    });

    test('BookingException prints without an "Exception:" prefix', () {
      expect(const BookingException('Slot taken').toString(), 'Slot taken');
    });
  });

  group('cancelling', () {
    test('marks the appointment cancelled and frees the slot', () async {
      final container = await _newContainer();
      final notifier = container.read(appointmentProvider.notifier);
      final date = _inDays(2);

      final id = await _book(container, date: date);
      await notifier.cancelAppointment(id);

      final appointment = container.read(appointmentProvider).single;
      expect(appointment.status, AppointmentStatus.cancelled);
      expect(appointment.effectiveStatus, AppointmentStatus.cancelled);
      expect(notifier.getBookedSlots(_doctorId, date), isEmpty);

      // The freed slot can be booked again.
      await _book(container, date: date);
      expect(container.read(appointmentProvider), hasLength(2));
    });
  });

  group('rescheduling', () {
    test('moves the appointment to the new date and slot', () async {
      final container = await _newContainer();
      final notifier = container.read(appointmentProvider.notifier);

      final id = await _book(container, date: _inDays(2));
      final newDate = _inDays(3);

      await notifier.rescheduleAppointment(id, newDate, '03:00 PM');

      final appointment = container.read(appointmentProvider).single;
      expect(appointment.timeSlot, '03:00 PM');
      expect(appointment.date.day, newDate.day);
      expect(notifier.getBookedSlots(_doctorId, _inDays(2)), isEmpty);
    });

    test('rejects a slot that is already booked', () async {
      final container = await _newContainer();
      final notifier = container.read(appointmentProvider.notifier);
      final date = _inDays(2);

      await _book(container, date: date, slot: '11:00 AM');
      final id = await _book(container, date: date, slot: '10:00 AM');

      await expectLater(
        () => notifier.rescheduleAppointment(id, date, '11:00 AM'),
        throwsA(isA<BookingException>()),
      );
    });

    test('rejects cancelled appointments', () async {
      final container = await _newContainer();
      final notifier = container.read(appointmentProvider.notifier);

      final id = await _book(container, date: _inDays(2));
      await notifier.cancelAppointment(id);

      await expectLater(
        () => notifier.rescheduleAppointment(id, _inDays(3), '09:00 AM'),
        throwsA(isA<BookingException>()),
      );
    });
  });

  group('persistence', () {
    test('appointments survive a fresh container (app restart)', () async {
      final first = await _newContainer();
      final id = await _book(first, date: _inDays(2));

      final second = await _newContainer();

      final restored = second.read(appointmentProvider);
      expect(restored, hasLength(1));
      expect(restored.single.id, id);
      expect(restored.single.patientName, 'Test Patient');
    });

    test('unreadable data is backed up instead of being overwritten', () async {
      SharedPreferences.setMockInitialValues({'appointments': 'not json'});

      final container = await _newContainer();
      expect(container.read(appointmentProvider), isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageService.backupKey), 'not json');
    });

    test('one bad record does not discard the valid ones', () async {
      final good = Appointment(
        id: 'good-id-0001',
        doctorId: _doctorId,
        date: DateTime(2030, 1, 15),
        timeSlot: '10:00 AM',
        patientName: 'Valid Patient',
        phone: '9876543210',
        reason: 'Check-up',
        createdAt: DateTime(2026, 11, 28),
      );

      SharedPreferences.setMockInitialValues({
        'appointments': jsonEncode([
          good.toJson(),
          {'id': 'broken'},
        ]),
      });

      final container = await _newContainer();
      final restored = container.read(appointmentProvider);

      expect(restored, hasLength(1));
      expect(restored.single.id, 'good-id-0001');
    });
  });

  group('appointment status', () {
    Appointment at(DateTime date, String slot) => Appointment(
      id: 'abc-123',
      doctorId: _doctorId,
      date: date,
      timeSlot: slot,
      patientName: 'P',
      phone: '9876543210',
      reason: 'R',
      createdAt: DateTime.now(),
    );

    test('a future appointment is upcoming', () {
      expect(
        at(_inDays(2), '10:00 AM').effectiveStatus,
        AppointmentStatus.upcoming,
      );
    });

    test('a past appointment is shown as completed', () {
      expect(
        at(_inDays(-2), '10:00 AM').effectiveStatus,
        AppointmentStatus.completed,
      );
    });

    test('short id is a readable reference', () {
      expect(at(_inDays(1), '10:00 AM').shortId, 'MS-ABC123');
    });
  });
}
