import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:async';
import 'package:restaurant_dashboard/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfigProvider with ChangeNotifier {
  StreamSubscription? _configSubscription;
  String? _currentRestaurantId;
  
  ThemeMode _themeMode = ThemeMode.light;
  Locale _locale = const Locale('fr');
  bool _useApi = false;

  // Restaurant Config
  String _restaurantName = 'Mealz';
  String? _logoUrl;
  Uint8List? _logoBytes;
  bool _isRestaurantOpen = true;
  double _prepTime = 25.0;
  double _dailyRevenueGoal = 100000.0;
  String _address = 'Ouagadougou, Burkina Faso';
  double _latitude = 12.3714;
  double _longitude = -1.5197;

  AppConfigProvider() {
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _useApi = prefs.getBool('use_api') ?? false;
    notifyListeners();
  }
  
  void updateRestaurantId(String restaurantId, {bool force = false}) {
    if (_currentRestaurantId == restaurantId && !force) return;
    
    _currentRestaurantId = restaurantId;
    _configSubscription?.cancel();
    
    final db = DatabaseService(restaurantId: restaurantId);
    _configSubscription = db.getRestaurantConfig().listen((event) {
      Map<String, dynamic>? data;
      if (event is Map<String, dynamic>) {
        data = event;
      }

      if (data != null) {
        _restaurantName = data['name'] ?? 'Mealz';
        _logoUrl = data['logoUrl'];
        _isRestaurantOpen = data['isOpen'] ?? true;
        _prepTime = (data['prepTime'] ?? 25.0).toDouble();
        _dailyRevenueGoal = (data['dailyRevenueGoal'] ?? 100000.0).toDouble();
        _address = data['address'] ?? 'Ouagadougou, Burkina Faso';
        _latitude = (data['latitude'] ?? 12.3714).toDouble();
        _longitude = (data['longitude'] ?? -1.5197).toDouble();
        notifyListeners();
      }
    }); 
  }

  @override
  void dispose() {
    _configSubscription?.cancel();
    super.dispose();
  }

  /*
  void _init() {
    _db.getRestaurantConfig().listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        _restaurantName = data['name'] ?? 'Mealz';
        _logoUrl = data['logoUrl'];
        _isRestaurantOpen = data['isOpen'] ?? true;
        _prepTime = (data['prepTime'] ?? 25.0).toDouble();
        _dailyRevenueGoal = (data['dailyRevenueGoal'] ?? 100000.0).toDouble();
        _address = data['address'] ?? 'Ouagadougou, Burkina Faso';
        _latitude = (data['latitude'] ?? 12.3714).toDouble();
        _longitude = (data['longitude'] ?? -1.5197).toDouble();
        notifyListeners();
      }
    });
  }
  */

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get useApi => _useApi;
  String get restaurantName => _restaurantName;
  String? get logoUrl => _logoUrl;
  Uint8List? get logoBytes => _logoBytes;
  bool get isRestaurantOpen => _isRestaurantOpen;
  double get prepTime => _prepTime;
  double get dailyRevenueGoal => _dailyRevenueGoal;
  String get address => _address;
  double get latitude => _latitude;
  double get longitude => _longitude;

  DatabaseService get _db => DatabaseService(
    restaurantId: _currentRestaurantId ?? 'default',
  );

  void updateTheme(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setLocale(Locale newLocale) {
    if (_locale != newLocale) {
      _locale = newLocale;
      notifyListeners();
    }
  }

  Future<void> setUseApi(bool value) async {
    _useApi = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_api', value);
    notifyListeners();
    
    // Refresh connection if ID exists
    if (_currentRestaurantId != null) {
      updateRestaurantId(_currentRestaurantId!, force: true);
    }
  }

  Future<void> updateLogo(Uint8List? newLogo) async {
    _logoBytes = newLogo;
    notifyListeners();
    
    if (newLogo != null && _currentRestaurantId != null) {
      try {
        final url = await _db.uploadLogo(newLogo);
        // The URL is the same for Spring (it's handled by backend or storage)
        await _db.updateRestaurantConfig({'logoUrl': url});
      } catch (e) {
        debugPrint('Error uploading logo: $e');
      }
    }
  }

  Future<void> updateRestaurantName(String newName) async {
    _restaurantName = newName;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'name': newName});
  }

  Future<void> updateRestaurantStatus(bool isOpen) async {
    _isRestaurantOpen = isOpen;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'isOpen': isOpen});
  }

  Future<void> updatePrepTime(double minutes) async {
    _prepTime = minutes;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'prepTime': minutes});
  }

  Future<void> updateDailyRevenueGoal(double goal) async {
    _dailyRevenueGoal = goal;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'dailyRevenueGoal': goal});
  }

  Future<void> updateAddress(String address) async {
    _address = address;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'address': address});
  }

  Future<void> updateLatitude(double lat) async {
    _latitude = lat;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'latitude': lat});
  }

  Future<void> updateLongitude(double lng) async {
    _longitude = lng;
    notifyListeners();
    if (_currentRestaurantId != null) await _db.updateRestaurantConfig({'longitude': lng});
  }

  // Translation Map
  static final Map<String, Map<String, String>> _translations = {
    'fr': {
      'dashboard': 'Tableau de bord',
      'orders': 'Commandes',
      'menu': 'Menu',
      'tickets': 'Tickets',
      'customers': 'Clients',
      'settings': 'Paramètres',
      'search_here': 'Rechercher ici',
      'hello': 'Bonjour',
      'admin': 'Admin',
      'language_changed': 'Langue changée en Français',
      'theme_changed': 'Thème changé',
      'sign_out': 'Déconnexion',
      'main_menu': 'MENU PRINCIPAL',
      'recent_orders': 'Commandes récentes',
      'total_sales': 'Ventes totales',
      'new_customers': 'Nouveaux clients',
      'view_all': 'Voir tout',
      'status': 'Statut',
      'price': 'Prix',
    },
    'en': {
      'dashboard': 'Dashboard',
      'orders': 'Orders',
      'menu': 'Menu',
      'tickets': 'Tickets',
      'customers': 'Customers',
      'settings': 'Settings',
      'search_here': 'Search here',
      'hello': 'Hello',
      'admin': 'Admin',
      'language_changed': 'Language changed to English',
      'theme_changed': 'Theme changed',
      'sign_out': 'Sign out',
      'main_menu': 'MAIN MENU',
      'recent_orders': 'Recent Orders',
      'total_sales': 'Total Sales',
      'new_customers': 'New Customers',
      'view_all': 'View All',
      'status': 'Status',
      'price': 'Price',
    },
  };

  String translate(String key) {
    return _translations[_locale.languageCode]?[key] ?? key;
  }
}
