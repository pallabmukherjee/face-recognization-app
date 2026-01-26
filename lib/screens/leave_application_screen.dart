import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/leave_application.dart';

class LeaveApplicationScreen extends StatefulWidget {
  const LeaveApplicationScreen({super.key});

  @override
  State<LeaveApplicationScreen> createState() => _LeaveApplicationScreenState();
}

class _LeaveApplicationScreenState extends State<LeaveApplicationScreen> {
  List<LeaveApplication>? _leaveApplications;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchLeaveApplications();
  }

  Future<void> _fetchLeaveApplications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final leaveApplications = await ApiService.getLeaveApplications();
      setState(() {
        _leaveApplications = leaveApplications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load leave applications: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Applications'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _leaveApplications == null || _leaveApplications!.isEmpty
                  ? const Center(child: Text('No leave applications found.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(8.0),
                      itemCount: _leaveApplications!.length,
                      itemBuilder: (context, index) {
                        final leaveApplication = _leaveApplications![index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4.0),
                          child: ListTile(
                            title: Text('Leave Type: ${leaveApplication.leaveType.name}'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('From: ${leaveApplication.startDate.toLocal().toIso8601String().split('T')[0]} To: ${leaveApplication.endDate.toLocal().toIso8601String().split('T')[0]}'),
                                Text('Status: ${leaveApplication.status}'),
                                if (leaveApplication.reason != null)
                                  Text('Reason: ${leaveApplication.reason}'),
                                if (leaveApplication.approver != null)
                                  Text('Approver: ${leaveApplication.approver!.name}'),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
