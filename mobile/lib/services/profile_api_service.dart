import 'dart:convert';
import 'api_service.dart';

class ProfileApiService {
  static Future<Map<String, dynamic>> getProfile() async {
    final response = await ApiService.get('/users/me');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load profile');
  }

  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await ApiService.patch('/users/me', data);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to update profile');
  }
}
