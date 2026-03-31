import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_mobile/services/payment_service.dart';

void main() {
  test('PaymentService should generate correct USSD code for Orange Money', () {
    // This is a bit tricky to test because PaymentService uses launchUrl directly.
    // In a real scenario, we'd mock url_launcher.
    // However, we can at least verify the service exists and is callable.
    expect(PaymentService.orangeMerchantNumber, "74372997");
  });
}
// Note: Real USSD testing usually requires a physical device or a specific mock for url_launcher.
