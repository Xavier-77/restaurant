import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:restaurant_mobile/services/restaurant_api_service.dart';

class AppConfigProvider with ChangeNotifier {
  Locale _locale = const Locale('fr');
  bool _isDarkMode = false;
  bool _useSpringBackend = false;
  
  // Restaurant Config
  String _restaurantName = 'X_Resto';
  String? _logoUrl;
  bool _isRestaurantOpen = true;
  bool _isActive = true;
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
    _useSpringBackend = prefs.getBool('use_spring_backend') ?? false;
    notifyListeners();
  }

  // Allow switching restaurant context
  void loadRestaurant(String restaurantId) {
    _init(restaurantId);
  }

  Future<void> _init(String restaurantId) async {
    debugPrint('AppConfigProvider: Fetching details for restaurant $restaurantId from API');
    try {
      final restaurant = await RestaurantApiService.getRestaurant(restaurantId);
      _restaurantName = restaurant['name'] ?? 'X_Resto';
      _logoUrl = restaurant['logoUrl'];
      _isRestaurantOpen = restaurant['isOpen'] ?? true;
      _isActive = restaurant['isActive'] ?? true;
      _prepTime = (restaurant['prepTime'] as num?)?.toDouble() ?? 25.0;
      _address = restaurant['address'] ?? 'Adresse inconnue';
      _latitude = (restaurant['latitude'] as num?)?.toDouble() ?? 12.3714;
      _longitude = (restaurant['longitude'] as num?)?.toDouble() ?? -1.5197;
      notifyListeners();
    } catch (e) {
      debugPrint('AppConfigProvider: Error fetching restaurant details: $e');
    }
  }

  Locale get locale => _locale;
  bool get isDarkMode => _isDarkMode;
  bool get useSpringBackend => _useSpringBackend;
  String get restaurantName => _restaurantName;
  String? get logoUrl => _logoUrl;
  bool get isRestaurantOpen => _isRestaurantOpen;
  bool get isActive => _isActive;
  double get prepTime => _prepTime;
  double get dailyRevenueGoal => _dailyRevenueGoal;
  String get address => _address;
  double get latitude => _latitude;
  double get longitude => _longitude;

  void setLocale(Locale locale) {
    _locale = locale;
    notifyListeners();
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  Future<void> setUseSpringBackend(bool value) async {
    _useSpringBackend = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_spring_backend', value);
    notifyListeners();
  }

  final Map<String, Map<String, String>> _translations = {
    'fr': {
      'welcome': 'Bienvenue chez X_Resto',
      'order_now': 'Commandez maintenant',
      'categories': 'Catégories',
      'recent_orders': 'Commandes récentes',
      'profile': 'Profil',
      'cart': 'Panier',
      'total': 'Total',
      'pay': 'Payer',
      'delivery': 'Livraison',
      'pickup': 'À emporter',
      'order_placed': 'Passée le :',
      'order_id': 'Commande #',
      'payment_method': 'Mode de paiement',
      'payment_number': 'Numéro de paiement',
      'location': 'Localisation',
      'confirm_location': 'Confirmer la localisation',
      'success': 'Succès !',
      'error': 'Erreur',
      'empty_cart': 'Votre panier est vide',
      'add_to_cart': 'Ajouter au panier',
      'login': 'Se connecter',
      'signup': 'S\'inscrire',
      'email': 'Email',
      'password': 'Mot de passe',
      'continue_guest': 'Continuer en tant qu\'invité',
      'welcome_back': 'Bon Retour',
      'create_account': 'Créer un Compte',
      'no_account': 'Vous n\'avez pas de compte ?',
      'has_account': 'Vous avez déjà un compte ?',
      'received': 'Reçue',
      'preparing': 'Préparation',
      'ready': 'Prête',
      'completed': 'Terminée',
      'local_activity': 'Tickets',
      'currency': 'FCFA',
    },
    'en': {
      'welcome': 'Welcome to X_Resto',
      'order_now': 'Order Now',
      'categories': 'Categories',
      'recent_orders': 'Recent Orders',
      'profile': 'Profile',
      'cart': 'Cart',
      'total': 'Total',
      'pay': 'Pay',
      'delivery': 'Delivery',
      'pickup': 'Pickup',
      'order_placed': 'Placed on:',
      'order_id': 'Order #',
      'payment_method': 'Payment Method',
      'payment_number': 'Payment Number',
      'location': 'Location',
      'confirm_location': 'Confirm Location',
      'success': 'Success!',
      'error': 'Error',
      'empty_cart': 'Your cart is empty',
      'add_to_cart': 'Add to Cart',
      'login': 'Login',
      'signup': 'Sign Up',
      'email': 'Email',
      'password': 'Password',
      'continue_guest': 'Continue as Guest',
      'welcome_back': 'Welcome Back',
      'create_account': 'Create Account',
      'no_account': 'Don\'t have an account?',
      'has_account': 'Already have an account?',
      'received': 'Received',
      'preparing': 'Preparing',
      'ready': 'Ready',
      'completed': 'Completed',
      'local_activity': 'Tickets',
      'currency': 'CFA',
    }
  };

  String translate(String key) {
    return _translations[_locale.languageCode]?[key] ?? key;
  }
}
