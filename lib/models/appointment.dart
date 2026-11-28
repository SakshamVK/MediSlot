import '../core/utils/slot_time.dart';

enum AppointmentStatus { upcoming, completed, cancelled }

class Appointment {
  /// How long after the start time an appointment still counts as current.
  static const Duration _grace = Duration(minutes: 30);

  final String id;
  final String doctorId;
  final DateTime date;
  final String timeSlot;
  final String patientName;
  final String phone;
  final String reason;
  final AppointmentStatus status;
  final DateTime createdAt;

  const Appointment({
    required this.id,
    required this.doctorId,
    required this.date,
    required this.timeSlot,
    required this.patientName,
    required this.phone,
    required this.reason,
    this.status = AppointmentStatus.upcoming,
    required this.createdAt,
  });

  /// Exact start of the appointment (date + time slot).
  DateTime get startsAt => slotDateTime(date, timeSlot);

  /// True once the appointment time has passed.
  bool get hasEnded => !startsAt.add(_grace).isAfter(DateTime.now());

  /// Status as the user should see it: an upcoming appointment whose time
  /// has passed is shown as completed; cancelled stays cancelled.
  AppointmentStatus get effectiveStatus {
    if (status == AppointmentStatus.cancelled) {
      return AppointmentStatus.cancelled;
    }

    if (status == AppointmentStatus.upcoming && hasEnded) {
      return AppointmentStatus.completed;
    }

    return status;
  }

  /// Short, readable booking reference, e.g. `MS-3F9A2C`.
  String get shortId {
    final compact = id.replaceAll('-', '').toUpperCase();
    final end = compact.length < 6 ? compact.length : 6;
    return 'MS-${compact.substring(0, end)}';
  }

  Appointment copyWith({
    DateTime? date,
    String? timeSlot,
    AppointmentStatus? status,
  }) {
    return Appointment(
      id: id,
      doctorId: doctorId,
      date: date ?? this.date,
      timeSlot: timeSlot ?? this.timeSlot,
      patientName: patientName,
      phone: phone,
      reason: reason,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'doctorId': doctorId,
    'date': date.toIso8601String(),
    'timeSlot': timeSlot,
    'patientName': patientName,
    'phone': phone,
    'reason': reason,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  /// Throws if any field is missing or malformed, so callers can skip
  /// a single bad record instead of losing the whole list.
  factory Appointment.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['date'] as String);
    final timeSlot = json['timeSlot'] as String;

    // Validate the slot label now rather than crashing later in the UI.
    slotDateTime(date, timeSlot);

    return Appointment(
      id: json['id'] as String,
      doctorId: json['doctorId'] as String,
      date: date,
      timeSlot: timeSlot,
      patientName: json['patientName'] as String,
      phone: json['phone'] as String,
      reason: json['reason'] as String,
      status: AppointmentStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AppointmentStatus.upcoming,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
