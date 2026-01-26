class Attendance {
  final int id;
  final int userId;
  final DateTime date;
  final String? checkInTime;
  final String? checkOutTime;
  final String status;
  final String? checkInNote;
  final String? checkOutNote;

  Attendance({
    required this.id,
    required this.userId,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.checkInNote,
    this.checkOutNote,
  });

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      id: json['id'],
      userId: json['user_id'],
      date: DateTime.parse(json['date']),
      checkInTime: json['check_in_time'],
      checkOutTime: json['check_out_time'],
      status: json['status'],
      checkInNote: json['check_in_note'],
      checkOutNote: json['check_out_note'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'date': date.toIso8601String(),
      'check_in_time': checkInTime,
      'check_out_time': checkOutTime,
      'status': status,
      'check_in_note': checkInNote,
      'check_out_note': checkOutNote,
    };
  }
}
