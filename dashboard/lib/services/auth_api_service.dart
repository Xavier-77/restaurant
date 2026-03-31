import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthApiService {
  static Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final response = await ApiService.post('/auth/login', {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        
        if (data['token'] != null) await prefs.setString('jwt_token', data['token'] as String);
        if (data['userId'] != null) await prefs.setString('user_id', data['userId'] as String);
        if (data['role'] != null) await prefs.setString('role', data['role'] as String);
        if (data['email'] != null) await prefs.setString('email', data['email'] as String);
        if (data['name'] != null) await prefs.setString('display_name', data['name'] as String);
        
        if (data['restaurantId'] != null) {
          await prefs.setString('restaurant_id', data['restaurantId'] as String);
          await prefs.setBool('is_restaurant_active', data['isRestaurantActive'] == true);
        } else {
          await prefs.remove('restaurant_id');
          await prefs.remove('is_restaurant_active');
        }
        
        return data;
      }
    } catch (e) {
      print('AuthApiService Login Error: $e');
    }
    return null;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    await prefs.remove('restaurant_id');
    await prefs.remove('is_restaurant_active');
  }

  static Future<bool> isLoggedIn() async {
    final token = await ApiService.getToken();
    return token != null;
  }
}
