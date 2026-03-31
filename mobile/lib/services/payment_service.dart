import 'package:url_launcher/url_launcher.dart';

class PaymentService {
  static const String orangeMerchantNumber = "74372997";
  static const String moovMerchantNumber = "XXXXXX"; // Placeholder

  static Future<bool> launchUssdPayment(String method, double amount) async {
    String ussdCode = "";
    
    if (method == 'orange_money') {
      ussdCode = "*144*10*$orangeMerchantNumber*${amount.toInt()}#";
    } else if (method == 'moov_money') {
      ussdCode = "*155*4*1*$moovMerchantNumber*${amount.toInt()}#";
    }

    final Uri url = Uri(
      scheme: 'tel',
      path: ussdCode,
    );
    
    // For simulation on physical devices, we open the dialer but consider success
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      }
    } catch (e) {
      print('Dialer launch error: $e');
    }

    print('💰 SIMULATION PAIEMENT: $amount FCFA via $method (USSD: $ussdCode)');
    
    // Give some time to background the app
    await Future.delayed(const Duration(seconds: 1));
    
    return true;
  }
}
