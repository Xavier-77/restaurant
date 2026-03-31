import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:restaurant_mobile/providers/auth_provider.dart';
import 'package:restaurant_mobile/providers/cart_provider.dart';
import 'package:restaurant_mobile/providers/app_config_provider.dart';

import 'package:restaurant_mobile/screens/home_screen.dart';
import 'package:restaurant_mobile/screens/auth_screen.dart';
import 'package:restaurant_mobile/screens/onboarding_screen.dart';
import 'package:restaurant_mobile/screens/restaurant_list_screen.dart';

import 'package:restaurant_mobile/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr', null);
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => AppConfigProvider()),
      ],
      child: const RestaurantApp(),
    ),
  );
}

class RestaurantApp extends StatelessWidget {
  const RestaurantApp({super.key});

  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    return MaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      title: 'X_Resto',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: config.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      locale: config.locale,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('fr'),
      ],
      debugShowCheckedModeBanner: false,
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (auth.isAuthenticated) {
            if (auth.restaurantId != null) {
               return const HomeScreen();
            }
            return const RestaurantListScreen();
          }
          if (auth.onboardingCompleted) {
            return const AuthScreen();
          }
          return const OnboardingScreen();
        },
      ),
    );
  }
}
