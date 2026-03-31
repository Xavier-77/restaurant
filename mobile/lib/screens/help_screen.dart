import 'package:flutter/material.dart';
import 'package:restaurant_mobile/theme.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Aide & FAQ'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              color: Colors.white,
              child: Column(
                children: [
                  const Text(
                    'Comment pouvons-nous vous aider ?',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                  onPressed: () async {
                      final Uri emailLaunchUri = Uri(
                        scheme: 'mailto',
                        path: 'xavier.bado.unv@gmail.com',
                        queryParameters: {
                          'subject': 'Support Restaurant App',
                        },
                      );
                      try {
                        await launchUrl(emailLaunchUri);
                      } catch (e) {
                         if (context.mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                             SnackBar(content: Text('Impossible d\'ouvrir l\'application mail: $e')),
                           );
                         }
                      }
                    },
                    icon: const Icon(Icons.email_outlined),
                    label: const Text('Contacter le support'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Questions Fréquentes',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildFAQItem(
              'Comment passer une commande ?',
              'Pour passer une commande, naviguez vers le menu, sélectionnez vos plats préférés, ajoutez-les au panier et procédez au paiement.',
            ),
            _buildFAQItem(
              'Puis-je annuler ma commande ?',
              'Vous pouvez annuler votre commande tant qu\'elle n\'a pas encore été préparée par le restaurant. Vérifiez le statut dans "Historique des commandes".',
            ),
            _buildFAQItem(
              'Quels sont les moyens de paiement acceptés ?',
              'Nous acceptons le paiement par mobile money, le paiement en espèces à la livraison (selon disponibilité).',
            ),
            _buildFAQItem(
              'Comment utiliser un code promo ?',
              'Vous pouvez saisir votre code promo lors de la validation de votre panier dans le champ "Code Promo" avant le paiement.',
            ),
            _buildFAQItem(
              'Comment suivre ma commande ?',
              'Une fois votre commande validée, vous pouvez suivre son avancement en temps réel depuis la section "Mes Commandes".',
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: ExpansionTile(
          title: Text(
            question,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                answer,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
