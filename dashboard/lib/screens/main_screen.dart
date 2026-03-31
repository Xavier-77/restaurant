import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/screens/menu/menu_management_screen.dart';
import 'package:restaurant_dashboard/screens/orders/orders_dashboard_screen.dart';
import 'package:restaurant_dashboard/screens/orders/orders_list_screen.dart';
import 'package:restaurant_dashboard/screens/tickets/tickets_management_screen.dart';
import 'package:restaurant_dashboard/screens/clients/clients_management_screen.dart';
import 'package:restaurant_dashboard/screens/analytics/analytics_screen.dart';
import 'package:restaurant_dashboard/screens/settings/settings_screen.dart';
import 'package:restaurant_dashboard/screens/reviews/reviews_screen.dart';
import 'package:restaurant_dashboard/screens/notifications/notifications_screen.dart';
import 'package:restaurant_dashboard/screens/promotions/promotions_screen.dart';
import 'package:restaurant_dashboard/screens/stock/stock_management_screen.dart';
import 'package:restaurant_dashboard/screens/cash/cash_management_screen.dart';
import 'package:restaurant_dashboard/screens/admin/super_admin_screen.dart';
import 'package:restaurant_dashboard/services/notification_service.dart';
import 'package:restaurant_dashboard/services/api_service.dart';
import 'package:restaurant_dashboard/providers/app_config_provider.dart';
import 'package:restaurant_dashboard/theme.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _isSidebarCollapsed = false;

  @override
  void initState() {
    super.initState();
    // Check for delayed orders once at startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
          final auth = context.read<AuthProvider>();
          final config = context.read<AppConfigProvider>();
          if (auth.restaurantId != null) {
            config.updateRestaurantId(auth.restaurantId!);
            // Note: checkForPendingOrders removed as it is not implemented in NotificationService
          }
      }
    });
  }

  List<Widget> _getScreens(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    return [
      OrdersDashboardScreen(onViewAll: () => setState(() => _selectedIndex = 3)),
      const MenuManagementScreen(),
      const TicketsManagementScreen(),
      const OrdersListScreen(),
      const ReviewsScreen(),
      const AnalyticsScreen(),
      const ClientsManagementScreen(),
      const SettingsScreen(),
      const NotificationsScreen(),
      const PromotionsScreen(), // Index 9
      const StockManagementScreen(), // Index 10
      const CashManagementScreen(), // Index 11
      if (context.watch<AuthProvider>().isSuperAdmin) const SuperAdminScreen(), // Index 12
    ];
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final config = context.watch<AppConfigProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (auth.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!auth.isRestaurantActive && !auth.isSuperAdmin) {
       return Scaffold(
         body: Center(
           child: Column(
             mainAxisAlignment: MainAxisAlignment.center,
             children: [
               const Icon(Icons.block, size: 80, color: Colors.red),
               const SizedBox(height: 24),
               const Text(
                 'Compte Désactivé',
                 style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
               ),
               const SizedBox(height: 16),
               const Text('L\'accès à ce restaurant a été suspendu.'),
               const SizedBox(height: 16),
               const Text('Veuillez contacter l\'administrateur :', style: TextStyle(fontWeight: FontWeight.bold)),
               const SizedBox(height: 12),
               const SelectableText(
                 'WhatsApp: +226 68226905 / 65308072',
                 style: TextStyle(fontSize: 15, fontFamily: 'monospace'),
                 textAlign: TextAlign.center,
               ),
               const SizedBox(height: 4),
               const SelectableText(
                 'Email: xavier.bado.unv@gmail.com',
                 style: TextStyle(fontSize: 15, fontFamily: 'monospace'),
                 textAlign: TextAlign.center,
               ),
               const SizedBox(height: 32),
               ElevatedButton(
                 onPressed: () => context.read<AuthProvider>().logout(),
                 child: const Text('Déconnexion'),
               ),
             ],
           ),
         ),
       );
    }
    
    if (!auth.hasRestaurantId && !auth.isSuperAdmin) {
       return Scaffold(
         body: Center(
           child: Column(
             mainAxisAlignment: MainAxisAlignment.center,
             children: [
               const Icon(Icons.error_outline, size: 60, color: Colors.blue),
               const SizedBox(height: 16),
               const Text('Profil incomplet ou accès refusé.', style: TextStyle(fontSize: 18)),
               const SizedBox(height: 8),
               const Text('Impossible de récupérer votre Restaurant ID.', style: TextStyle(color: Colors.grey)),
               if (auth.debugMessage != null) ...[
                 const SizedBox(height: 16),
                 Container(
                   padding: const EdgeInsets.all(8),
                   color: Colors.grey.shade200,
                   child: Text(auth.debugMessage!, style: const TextStyle(color: Colors.red, fontSize: 12, fontFamily: 'monospace')),
                 ),
               ],
               const SizedBox(height: 24),
               ElevatedButton(
                 onPressed: () => auth.logout(),
                 child: const Text('Se déconnecter'),
               )
             ],
           ),
         ),
       );
    }
    
    // Safety check for index out of bounds (e.g. when role changes from Super Admin to Admin)
    final screens = _getScreens(context);
    if (_selectedIndex >= screens.length) {
      _selectedIndex = 0;
    }
    
    return Scaffold(
      body: Row(
        children: [
          // --- Sidebar ---
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: _isSidebarCollapsed ? 80 : 260,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(right: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLogo(),
                const SizedBox(height: 10),
                Center(
                  child: IconButton(
                    onPressed: () => setState(() => _isSidebarCollapsed = !_isSidebarCollapsed),
                    icon: Icon(_isSidebarCollapsed ? Icons.menu_open_rounded : Icons.menu_rounded),
                    color: AppTheme.primaryColor,
                    tooltip: _isSidebarCollapsed ? 'Développer' : 'Réduire',
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!_isSidebarCollapsed) _buildSectionHeader(config.translate('main_menu')),
                        _SidebarItem(
                          icon: Icons.grid_view_rounded,
                          label: config.translate('dashboard'),
                          isSelected: _selectedIndex == 0,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 0),
                        ),
                        _SidebarItem(
                          icon: Icons.restaurant_menu_rounded,
                          label: config.translate('menu'),
                          isSelected: _selectedIndex == 1,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 1),
                        ),
                        _SidebarItem(
                          icon: Icons.confirmation_number_outlined,
                          label: config.translate('tickets'),
                          isSelected: _selectedIndex == 2,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 2),
                        ),
                        _SidebarItem(
                          icon: Icons.shopping_bag_outlined,
                          label: config.translate('orders'),
                          isSelected: _selectedIndex == 3,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 3),
                        ),
                        _SidebarItem(
                          icon: Icons.star_outline_rounded,
                          label: 'Avis',
                          isSelected: _selectedIndex == 4,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 4),
                        ),
                        _SidebarItem(
                          icon: Icons.analytics_outlined,
                          label: 'Analytiques',
                          isSelected: _selectedIndex == 5,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 5),
                        ),
                        _SidebarItem(
                          icon: Icons.people_outline_rounded,
                          label: config.translate('customers'),
                          isSelected: _selectedIndex == 6,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 6),
                        ),
                        const SizedBox(height: 20),
                        if (!_isSidebarCollapsed) _buildSectionHeader('PARAMÈTRES'),
                        _SidebarItem(
                          icon: Icons.settings_outlined,
                          label: 'Paramètres',
                          isSelected: _selectedIndex == 7,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 7),
                        ),
                        _SidebarItem(
                          icon: Icons.notifications_none_rounded,
                          label: 'Notifications',
                          isSelected: _selectedIndex == 8,
                          isCollapsed: _isSidebarCollapsed,
                          hasBadge: true,
                          onTap: () => setState(() => _selectedIndex = 8),
                        ),
                        _SidebarItem(
                          icon: Icons.local_offer,
                          label: 'Promotions',
                          isSelected: _selectedIndex == 9,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 9),
                          color: Colors.pink,
                        ),
                        _SidebarItem(
                          icon: Icons.inventory_2_outlined,
                          label: 'Stock Matières',
                          isSelected: _selectedIndex == 10,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 10),
                          color: Colors.orange,
                        ),
                        _SidebarItem(
                          icon: Icons.payments_outlined,
                          label: 'Suivi Caisse',
                          isSelected: _selectedIndex == 11,
                          isCollapsed: _isSidebarCollapsed,
                          onTap: () => setState(() => _selectedIndex = 11),
                          color: Colors.teal,
                        ),
                        if (context.watch<AuthProvider>().isSuperAdmin) ...[
                          const Divider(indent: 16, endIndent: 16),
                          _SidebarItem(
                            icon: Icons.admin_panel_settings,
                            label: 'Super Admin',
                            isSelected: _selectedIndex == 12,
                            isCollapsed: _isSidebarCollapsed,
                            onTap: () => setState(() => _selectedIndex = 12),
                            color: Colors.purple,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(color: AppTheme.borderColor, indent: 20, endIndent: 20),
                _SidebarItem(
                  icon: Icons.logout_rounded,
                  label: config.translate('sign_out'),
                  isSelected: false,
                  isCollapsed: _isSidebarCollapsed,
                  color: AppTheme.error,
                  onTap: () => context.read<AuthProvider>().logout(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          
          // --- Main Content Area ---
          Expanded(
            child: Column(
              children: [
                _buildTopbar(context),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: _getScreens(context)[_selectedIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    final config = context.watch<AppConfigProvider>();
    
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: _isSidebarCollapsed ? 20.0 : 32.0,
        horizontal: _isSidebarCollapsed ? 0.0 : 32.0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: config.logoBytes != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(config.logoBytes!, fit: BoxFit.cover),
                )
              : (config.logoUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(ApiService.buildImageUrl(config.logoUrl!), fit: BoxFit.cover),
                    )
                  : const Icon(Icons.restaurant_rounded, color: AppTheme.primaryColor, size: 24)),
          ),
          if (!_isSidebarCollapsed) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                config.restaurantName,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildTopbar(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final auth = context.watch<AuthProvider>();
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              height: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: config.translate('search_here'),
                  hintStyle: const TextStyle(color: AppTheme.secondaryTextColor),
                  prefixIcon: const Icon(Icons.search, color: AppTheme.secondaryTextColor, size: 18),
                  suffixIcon: Container(
                    margin: const EdgeInsets.all(6),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: const Text('⌘ F', style: TextStyle(fontSize: 9, color: AppTheme.secondaryTextColor)),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),
          // Action Buttons
          _TopbarAction(
            icon: Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, 
            onTap: () => config.toggleTheme(),
          ),
          _TopbarAction(
            icon: Icons.translate_rounded, 
            onTap: () => _showLanguageDialog(context),
          ),
          _TopbarAction(
            icon: Icons.notifications_none_rounded, 
            isBadge: true, 
            onTap: () => setState(() => _selectedIndex = 8),
          ),
          const SizedBox(width: 8),
          // Profile
          _AdminProfile(
            name: auth.displayName ?? 'Admin',
            email: auth.email ?? '',
            isCollapsed: _isSidebarCollapsed,
            onTap: () => setState(() => _selectedIndex = 7),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final config = context.read<AppConfigProvider>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer la langue / Change Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Français'),
              leading: const Text('🇫🇷'),
              onTap: () {
                config.setLocale(const Locale('fr'));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(config.translate('language_changed'))),
                );
              },
            ),
            ListTile(
              title: const Text('English'),
              leading: const Text('🇺🇸'),
              onTap: () {
                config.setLocale(const Locale('en'));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(config.translate('language_changed'))),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? color;
  final bool hasBadge;
  final bool isCollapsed;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.color,
    this.hasBadge = false,
    this.isCollapsed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 12 : 16, vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 8 : 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
            mainAxisSize: isCollapsed ? MainAxisSize.max : MainAxisSize.max,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    color: isSelected 
                        ? AppTheme.primaryColor 
                        : (color ?? Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)),
                    size: 24,
                  ),
                  if (hasBadge && isCollapsed)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: StreamBuilder<int>(
                        stream: NotificationService(
                          restaurantId: context.watch<AuthProvider>().restaurantId ?? 'default',
                        ).getUnreadCount(),
                        builder: (context, snapshot) {
                          final count = snapshot.data ?? 0;
                          if (count == 0) return const SizedBox.shrink();
                          return Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Theme.of(context).cardColor, width: 2),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
              if (!isCollapsed) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: isSelected 
                          ? AppTheme.primaryColor 
                          : (color ?? Theme.of(context).textTheme.bodyMedium?.color),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (hasBadge)
                  StreamBuilder<int>(
                    stream: NotificationService(
                      restaurantId: context.watch<AuthProvider>().restaurantId ?? 'default',
                    ).getUnreadCount(),
                    builder: (context, snapshot) {
                      final count = snapshot.data ?? 0;
                      if (count == 0) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TopbarAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isBadge;

  const _TopbarAction({required this.icon, required this.onTap, this.isBadge = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 12),
      child: Stack(
        children: [
          IconButton(
            onPressed: onTap,
            icon: Icon(icon, color: AppTheme.secondaryTextColor, size: 24),
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          if (isBadge)
            Positioned(
              right: 10,
              top: 10,
              child: StreamBuilder<int>(
                stream: NotificationService(
                  restaurantId: context.watch<AuthProvider>().restaurantId ?? 'default',
                ).getUnreadCount(),
                builder: (context, snapshot) {
                  final count = snapshot.data ?? 0;
                  if (count == 0) return const SizedBox.shrink();
                  return Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
class _AdminProfile extends StatelessWidget {
  final String name;
  final String email;
  final VoidCallback onTap;
  final bool isCollapsed;
  const _AdminProfile({
    required this.name,
    required this.email,
    required this.onTap,
    this.isCollapsed = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isCollapsed) {
      return Container(
        width: 80, // Match sidebar width
        alignment: Alignment.center,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_outline, color: AppTheme.primaryColor, size: 24),
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9, color: AppTheme.secondaryTextColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                'https://ui-avatars.com/api/?name=${Uri.encodeComponent(name)}&background=FF5722&color=fff',
                width: 28,
                height: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
