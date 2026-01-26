import 'user.dart';
import 'leave_type.dart';

class LeaveApplication {
  final int id;
  final int userId;
  final LeaveType leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String? reason;
  final String status;
  final int? approverId;
  final User? approver; // Assuming approver is a User model

  LeaveApplication({
    required this.id,
    required this.userId,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    this.reason,
    required this.status,
    this.approverId,
    this.approver,
  });

  factory LeaveApplication.fromJson(Map<String, dynamic> json) {
    return LeaveApplication(
      id: json['id'],
      userId: json['user_id'],
      leaveType: LeaveType.fromJson(json['leave_type']),
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      reason: json['reason'],
      status: json['status'],
      approverId: json['approver_id'],
      approver: json['approver'] != null ? User.fromJson(json['approver']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'leave_type': leaveType.toJson(),
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'reason': reason,
      'status': status,
      'approver_id': approverId,
      'approver': approver?.toJson(),
    };
  }
}
