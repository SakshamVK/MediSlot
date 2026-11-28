enum AppointmentStatus { upcoming, completed, cancelled }

class Appointment {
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

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'],
      doctorId: json['doctorId'],
      date: DateTime.parse(json['date']),
      timeSlot: json['timeSlot'],
      patientName: json['patientName'],
      phone: json['phone'],
      reason: json['reason'],
      status: AppointmentStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AppointmentStatus.upcoming,
      ),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
