import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:restaurant_dashboard/providers/auth_provider.dart';
import 'package:restaurant_dashboard/services/cash_api_service.dart';
import 'package:restaurant_dashboard/theme.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../services/sse_service.dart';

class CashManagementScreen extends StatefulWidget {
  const CashManagementScreen({super.key});

  @override
  State<CashManagementScreen> createState() => _CashManagementScreenState();
}

class _CashManagementScreenState extends State<CashManagementScreen> {
  Map<String, dynamic>? _currentRegister;
  bool _isLoading = true;
  final currencyFormat = NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);
  final _openingBalanceController = TextEditingController(text: '0');
  StreamSubscription? _sseSubscription;

  @override
  void initState() {
    super.initState();
    _loadStatus();
    _setupSse();
  }

  void _setupSse() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.restaurantId != null) {
        SseService().startListening(auth.restaurantId!);
        _sseSubscription = SseService().eventStream.listen((event) {
          _loadStatus();
        });
      }
    });
  }

  @override
  void dispose() {
    _sseSubscription?.cancel();
    _openingBalanceController.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final restaurantId = authProvider.restaurantId;
      if (restaurantId != null) {
        final data = await CashApiService.getStatus(restaurantId);
        if (mounted) {
          setState(() => _currentRegister = data);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Suivi de la Caisse', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadStatus),
          IconButton(icon: const Icon(Icons.history), onPressed: _showHistory),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _currentRegister == null
              ? _buildClosedRegisterView()
              : _buildOpenRegisterView(),
    );
  }

  Widget _buildClosedRegisterView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 80, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text('La caisse est actuellement fermée', style: GoogleFonts.outfit(fontSize: 18, color: Colors.grey)),
          const SizedBox(height: 32),
          SizedBox(
            width: 300,
            child: TextField(
              controller: _openingBalanceController,
              decoration: const InputDecoration(
                labelText: 'Fonds de caisse initial (FCFA)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              try {
                final restaurantId = context.read<AuthProvider>().restaurantId;
                await CashApiService.openRegister(restaurantId!, double.parse(_openingBalanceController.text));
                _loadStatus();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
              }
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('Ouvrir la caisse'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenRegisterView() {
    final totalSales = (_currentRegister!['totalSales'] as num).toDouble();
    final totalExpenses = (_currentRegister!['totalExpenses'] as num).toDouble();
    final openingBalance = (_currentRegister!['openingBalance'] as num).toDouble();
    final currentBalance = openingBalance + totalSales - totalExpenses;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStatCard('Ouvert depuis', _currentRegister!['openingDate'].toString().substring(11, 16), Icons.timer_outlined, Colors.blue),
              _buildStatCard('Fonds Initial', currencyFormat.format(openingBalance), Icons.account_balance_wallet_outlined, Colors.grey),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildStatCard('Ventes Réalisées', currencyFormat.format(totalSales), Icons.trending_up, Colors.green),
              _buildStatCard('Dépenses', currencyFormat.format(totalExpenses), Icons.trending_down, Colors.red),
              _buildStatCard('Solde Actuel', currencyFormat.format(currentBalance), Icons.payments_outlined, AppTheme.primaryColor),
            ],
          ),
          const SizedBox(height: 40),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _showExpenseDialog,
                icon: const Icon(Icons.remove_circle_outline),
                label: const Text('Enregistrer une dépense'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: _showCloseRegisterDialog,
                icon: const Icon(Icons.lock),
                label: const Text('Fermer la caisse'),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text('Dernières transactions', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildTransactionsList(),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.only(right: 16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionsList() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: CashApiService.getTransactions(_currentRegister!['id']),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Text('Aucune transaction');
        
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final t = snapshot.data![index];
            final type = t['type'];
            final isIncome = type == 'INCOME';
            final isReversal = type == 'REVERSAL';
            
            return ListTile(
              leading: Icon(
                isIncome ? Icons.add_circle : (isReversal ? Icons.history_rounded : Icons.remove_circle), 
                color: isIncome ? Colors.green : (isReversal ? Colors.orange : Colors.red)
              ),
              title: Text(t['description'] ?? 'Sans description'),
              subtitle: Text(t['category'] ?? ''),
              trailing: Text(
                '${isIncome ? '+' : '-'}${currencyFormat.format(t['amount'])}',
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  color: isIncome ? Colors.green : (isReversal ? Colors.orange : Colors.red)
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showExpenseDialog() {
    final amountController = TextEditingController();
    final descController = TextEditingController();
    final categoryController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enregistrer une Dépense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              decoration: const InputDecoration(
                labelText: 'Montant (FCFA)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: categoryController,
              decoration: const InputDecoration(
                labelText: 'Catégorie (ex: Achats Matières)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              try {
                final restaurantId = context.read<AuthProvider>().restaurantId;
                await CashApiService.recordTransaction(
                  restaurantId!,
                  double.parse(amountController.text),
                  'EXPENSE',
                  descController.text,
                  categoryController.text,
                );
                Navigator.pop(context);
                _loadStatus();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _showCloseRegisterDialog() {
    final balanceController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fermer la Caisse'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Veuillez compter l\'argent physiquement en caisse et saisir le montant final.'),
            const SizedBox(height: 16),
            TextField(
              controller: balanceController,
              decoration: const InputDecoration(labelText: 'Montant Final (FCFA)'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              try {
                final restaurantId = context.read<AuthProvider>().restaurantId;
                await CashApiService.closeRegister(restaurantId!, double.parse(balanceController.text));
                Navigator.pop(context);
                _loadStatus();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
              }
            },
            child: const Text('Confirmer la fermeture'),
          ),
        ],
      ),
    );
  }

  void _showHistory() {
    // Implement history view in a simple dialog for now
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Historique des Caisses'),
        content: SizedBox(
          width: 500,
          height: 400,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: CashApiService.getHistory(context.read<AuthProvider>().restaurantId!),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.isEmpty) return const Text('Aucun historique');
              
              return ListView.builder(
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final h = snapshot.data![index];
                  final isClosed = h['status'] == 'CLOSED';
                  return ListTile(
                    leading: Icon(isClosed ? Icons.lock : Icons.lock_open, color: isClosed ? Colors.grey : Colors.green),
                    title: Text(h['openingDate'].toString().substring(0, 10)),
                    subtitle: Text('Ouverture: ${h['openingBalance']} FCFA'),
                    trailing: isClosed ? Text('Final: ${h['closingBalance']} FCFA', style: const TextStyle(fontWeight: FontWeight.bold)) : const Text('Ouverte', style: TextStyle(color: Colors.green)),
                  );
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
      ),
    );
  }
}
