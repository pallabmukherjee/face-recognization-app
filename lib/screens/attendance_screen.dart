import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/attendance.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<Attendance>? _attendances;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchAttendance();
  }

  Future<void> _fetchAttendance() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final attendances = await ApiService.getAttendance();
      setState(() {
        _attendances = attendances;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load attendance records: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Records'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _attendances == null || _attendances!.isEmpty
                  ? const Center(child: Text('No attendance records found.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(8.0),
                      itemCount: _attendances!.length,
                      itemBuilder: (context, index) {
                        final attendance = _attendances![index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4.0),
                          child: ListTile(
                            title: Text('Date: ${attendance.date.toLocal().toIso8601String().split('T')[0]}'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Status: ${attendance.status}'),
                                if (attendance.checkInTime != null)
                                  Text('Check In: ${attendance.checkInTime}'),
                                if (attendance.checkOutTime != null)
                                  Text('Check Out: ${attendance.checkOutTime}'),
                                if (attendance.checkInNote != null)
                                  Text('Note (In): ${attendance.checkInNote}'),
                                if (attendance.checkOutNote != null)
                                  Text('Note (Out): ${attendance.checkOutNote}'),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
