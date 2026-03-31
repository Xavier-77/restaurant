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
        await prefs.setString('jwt_token', data['token'] as String);
        await prefs.setString('user_id', data['userId'] as String);
        await prefs.setString('email', data['email'] as String);
        await prefs.setString('display_name', data['name'] as String);
        await prefs.setString('role', data['role'] as String);
        if (data['referralCode'] != null) {
          await prefs.setString('referral_code', data['referralCode'] as String);
        }
        await prefs.setDouble('reward_credits', (data['rewardCredits'] as num).toDouble());
        if (data['restaurantId'] != null) {
          await prefs.setString('restaurant_id', data['restaurantId'] as String);
        }
        return data;
      }
    } catch (e) {
      print('AuthApiService Login Error: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>?> register(String email, String password, String name, {String? referralCode}) async {
    try {
      final response = await ApiService.post('/auth/register', {
        'email': email,
        'password': password,
        'name': name,
        if (referralCode != null && referralCode.isNotEmpty) 'referralCode': referralCode,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', data['token'] as String);
        await prefs.setString('user_id', data['userId'] as String);
        await prefs.setString('email', data['email'] as String);
        await prefs.setString('display_name', data['name'] as String);
        await prefs.setString('role', data['role'] as String);
        if (data['referralCode'] != null) {
          await prefs.setString('referral_code', data['referralCode'] as String);
        }
        await prefs.setDouble('reward_credits', (data['rewardCredits'] as num).toDouble());
        return data;
      }
    } catch (e) {
      print('AuthApiService Register Error: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>?> guestLogin() async {
    try {
      final response = await ApiService.post('/auth/guest', {});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', data['token'] as String);
        await prefs.setString('user_id', data['userId'] as String);
        await prefs.setString('display_name', 'Invité');
        await prefs.setString('role', 'guest');
        await prefs.setDouble('reward_credits', 0.0);
        return data;
      }
    } catch (e) {
      print('AuthApiService Guest Login Error: $e');
    }
    return null;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
    await prefs.remove('restaurant_id');
    await prefs.remove('email');
    await prefs.remove('display_name');
    await prefs.remove('role');
    await prefs.remove('referral_code');
    await prefs.remove('reward_credits');
  }
}
