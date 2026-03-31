import 'package:flutter/material.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mentions Légales'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Mentions'),
              Tab(text: 'Confidentialité'),
              Tab(text: 'CGU'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildLegalContent(
              'Mentions Légales',
              '''
Éditeur de l'application :
Restaurant App SAS naissant
Siège social : Avenue Mohammar Kaddafi, Ouagadougou, Burkina Faso

Responsable de la publication :
Xavier BADO

Hébergeur :
Cloud Services Inc.
456 Server Road, Tech Valley
            ''',
            ),
            _buildLegalContent(
              'Politique de Confidentialité',
              '''
Protection des données personnelles :

Nous accordons une grande importance à la protection de vos données personnelles. Les informations collectées via cette application sont utilisées uniquement pour le traitement de vos commandes et l'amélioration de nos services.

Conformément à la réglementation (RGPD), vous disposez d'un droit d'accès, de rectification et de suppression de vos données. Pour exercer ce droit, contactez-nous à xavier.bado.unv@gmail.com.

Nous ne partageons pas vos données avec des tiers sans votre consentement explicite.
            ''',
            ),
            _buildLegalContent(
              'Conditions Générales d\'Utilisation',
              '''
1. Acceptation des conditions
En téléchargeant et en utilisant cette application, vous acceptez sans réserve les présentes conditions générales d'utilisation.

2. Services proposés
L'application permet de consulter le menu, passer des commandes et réserver des tables dans notre restaurant.

3. Responsabilité
Nous nous efforçons d'assurer l'exactitude des informations (prix, horaires), mais des erreurs peuvent survenir. Nous nous réservons le droit de corriger ces erreurs à tout moment.

4. Propriété intellectuelle
Tous les contenus (textes, images, logos) sont la propriété exclusive de Restaurant App SAS.
            ''',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalContent(String title, String content) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            content,
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
