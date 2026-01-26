import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart'; // Import the User model
import '../models/attendance.dart'; // Import the Attendance model
import '../models/leave_application.dart'; // Import the LeaveApplication model

class ApiService {
  static const String _baseUrl = 'http://127.0.0.1:8000/api'; // Replace with your Laravel API URL
  static String? _token;
  static User? currentUser; // To hold the authenticated user's data

  static Future<bool> login(String email, String password) async {
    final url = Uri.parse('$_baseUrl/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _token = data['access_token'];
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', _token!);
        
        currentUser = User.fromJson(data['user']); // Set current user
        return true;
      } else {
        print('Login failed: ${response.statusCode} ${response.body}');
        return false;
      }
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  static Future<String?> getToken() async {
    if (_token != null) {
      return _token;
    }
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    return _token;
  }

  static Future<void> logout() async {
    _token = null;
    currentUser = null; // Clear current user on logout
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  static void setToken(String token) {
    _token = token;
  }

  // Generic GET request with authentication
  static Future<http.Response> _get(String endpoint) async {
    final token = await getToken();
    if (token == null) {
      throw Exception('Authentication token not found.');
    }

    final url = Uri.parse('$_baseUrl/$endpoint');
    return await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  static Future<User?> getUserProfile() async {
    try {
      final response = await _get('user');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        currentUser = User.fromJson(data); // Update current user
        return currentUser;
      } else {
        print('Failed to load user profile: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error loading user profile: $e');
      return null;
    }
  }

  static Future<List<Attendance>?> getAttendance() async {
    try {
      final response = await _get('attendance');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Attendance.fromJson(json)).toList();
      } else {
        print('Failed to load attendance: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error loading attendance: $e');
      return null;
    }
  }

  static Future<List<LeaveApplication>?> getLeaveApplications() async {
    try {
      final response = await _get('leaves');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => LeaveApplication.fromJson(json)).toList();
      } else {
        print('Failed to load leave applications: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error loading leave applications: $e');
      return null;
    }
  }
}
