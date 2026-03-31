import 'package:flutter/material.dart';
import 'package:restaurant_mobile/services/notification_service.dart';
import 'package:restaurant_mobile/services/auth_api_service.dart';
import 'package:restaurant_mobile/services/profile_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class AuthProvider extends ChangeNotifier {
  String? _restaurantId;
  String? _role;
  bool _isGuest = false;
  bool _onboardingCompleted = false;
  DateTime? _birthDate;
  String? _displayName;
  String? _email;
  String? _userId;
  String? _referralCode;
  double _rewardCredits = 0.0;

  AuthProvider() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Ensure every user (even legacy/guest) has a persistent ID for SSE
    String? persistentId = prefs.getString('persistent_userId');
    if (persistentId == null) {
      persistentId = 'guest_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString('persistent_userId', persistentId);
    }
    _userId = persistentId;

    _onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

    final token = prefs.getString('jwt_token');
    if (token != null) {
      _userId = prefs.getString('user_id') ?? persistentId;
      _email = prefs.getString('email'); 
      _displayName = prefs.getString('display_name');
      _role = prefs.getString('role');
      _restaurantId = prefs.getString('restaurant_id');
      _referralCode = prefs.getString('referral_code');
      _rewardCredits = prefs.getDouble('reward_credits') ?? 0.0;
      await _fetchProfileFromApi();
    }
    
    // Always start listening with whatever ID we have (persistent guest ID or real User ID)
    NotificationService.startListening(_userId!);
  }

  bool get isGuest => _isGuest;
  bool get isAuthenticated => _email != null || _isGuest;
  bool get onboardingCompleted => _onboardingCompleted;
  String? get restaurantId => _restaurantId;
  String? get role => _role;
  DateTime? get birthDate => _birthDate;
  String? get displayName => _displayName;
  String? get email => _email;
  String? get userId => _userId ?? _email; // For compatibility
  String? get userEmail => _email; // For compatibility
  String? get referralCode => _referralCode;
  double get rewardCredits => _rewardCredits;
  
  // Minimal User-like object for compatibility with Firebase-dependent screens
  Map<String, dynamic>? get user => _email != null ? {'uid': _email, 'email': _email} : null;

  // Method to set the current active restaurant for the session
  void setRestaurantId(String id) {
    _restaurantId = id;
    notifyListeners();
  }

  Future<void> _fetchProfileFromApi() async {
    try {
      final data = await ProfileApiService.getProfile();
      _displayName = data['name'];
      _email = data['email'];
      _role = data['role'];
      _referralCode = data['referralCode'];
      _rewardCredits = (data['rewardCredits'] as num?)?.toDouble() ?? 0.0;
      if (data['birthDate'] != null) {
        _birthDate = DateTime.parse(data['birthDate'] as String);
      }
      notifyListeners();
    } catch (e) {
      print('❌ Error fetching user profile from API: $e');
    }
  }

  Future<void> updateBirthDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('jwt_token') != null) {
      try {
        final dateStr = DateFormat('yyyy-MM-dd').format(date);
        await ProfileApiService.updateProfile({'birthDate': dateStr});
        _birthDate = date;
        notifyListeners();
        print('✅ Birth date updated to: $date (via API)');
      } catch (e) {
        print('❌ Error updating birth date via API: $e');
        rethrow;
      }
    }
  }

  void completeOnboarding() {
    _onboardingCompleted = true;
    notifyListeners();
  }

  Future<void> signInAnonymously() async {
    _isGuest = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final data = await AuthApiService.login(email, password);
    if (data != null) {
      _role = data['role'];
      _userId = data['userId'];
      _restaurantId = data['restaurantId'];
      _displayName = data['name'];
      _email = data['email'];
      _referralCode = data['referralCode'];
      _rewardCredits = (data['rewardCredits'] as num?)?.toDouble() ?? 0.0;
      _isGuest = false;
      // Restart listening with the real User ID
      NotificationService.startListening(_userId!);
      notifyListeners();
    } else {
      throw Exception('Login failed');
    }
  }

  Future<void> signup(String email, String password, {String? referralCode}) async {
    final data = await AuthApiService.register(email, password, 'Utilisateur', referralCode: referralCode);
    if (data != null) {
      _role = 'client';
      _displayName = data['name'];
      _email = data['email'];
      _referralCode = data['referralCode'];
      _rewardCredits = (data['rewardCredits'] as num?)?.toDouble() ?? 0.0;
      _isGuest = false;
      notifyListeners();
    } else {
      throw Exception('Signup failed');
    }
  }

  Future<void> logout() async {
    try {
      NotificationService.stopListening();
      await AuthApiService.logout();
      _isGuest = false;
      _restaurantId = null;
      _role = null;
      _displayName = null;
      _email = null;
      _birthDate = null;
      _referralCode = null;
      _rewardCredits = 0.0;
      
      // Revert to persistent guest ID for notifications
      final prefs = await SharedPreferences.getInstance();
      final guestId = prefs.getString('persistent_userId');
      if (guestId != null) {
        _userId = guestId;
        NotificationService.startListening(guestId);
      } else {
        NotificationService.stopListening();
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error logging out: $e");
      rethrow;
    }
  }
}