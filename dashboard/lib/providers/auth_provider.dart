import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:restaurant_dashboard/services/auth_api_service.dart';

class AuthProvider extends ChangeNotifier {
  String? _role;
  String? _restaurantId;
  bool _isRestaurantActive = true;
  bool _isLoading = true;
  String? _debugMessage;
  String? _displayName;
  String? _email;
  String? _token;

  bool get isAuthenticated => _token != null;
  bool get isLoading => _isLoading;
  String? get debugMessage => _debugMessage;
  
  // Getters for role and restaurantId
  String get restaurantId => _restaurantId ?? '';
  bool get hasRestaurantId => _restaurantId != null && _restaurantId!.isNotEmpty;
  String? get role => _role;
  bool get isSuperAdmin => _role == 'super_admin';
  bool get isRestaurantActive => _isRestaurantActive;
  String? get displayName => _displayName;
  String? get email => _email;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    // Check Spring session
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('jwt_token');
    if (_token != null) {
      _role = prefs.getString('role');
      _restaurantId = prefs.getString('restaurant_id');
      _email = prefs.getString('email');
      _displayName = prefs.getString('display_name');
      _isRestaurantActive = prefs.getBool('is_restaurant_active') ?? true;
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await AuthApiService.login(email, password);
      if (data != null) {
        _token = data['token'];
        _role = data['role'];
        _restaurantId = data['restaurantId'];
        _email = data['email'];
        _displayName = data['name'];
        _isRestaurantActive = data['isRestaurantActive'] ?? true;
        _isLoading = false;
        notifyListeners();
      } else {
         _isLoading = false;
         notifyListeners();
         throw Exception('Login failed');
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    await AuthApiService.logout();
    _token = null;
    _role = null;
    _restaurantId = null;
    _email = null;
    _displayName = null;
    notifyListeners();
  }
}
