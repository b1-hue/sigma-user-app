import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/domain/services/checkout_service_interface.dart';

class _Service implements CheckoutServiceInterface {
  int requests = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    requests++;
    throw StateError('interrupted');
  }
}

class _Checkout extends CheckoutController {
  _Checkout(_Service service) : super(checkoutServiceInterface: service);

  final eligibility = Completer<bool>();
  int checks = 0;

  @override
  Future<bool> validatePurchaseEligibility() {
    checks++;
    return eligibility.future;
  }
}

void main() {
  for (final method in ['wallet', 'transfer', 'digital']) {
    test('$method locks before eligibility and unlocks on failure', () async {
      final service = _Service();
      final checkout = _Checkout(service);
      addTearDown(checkout.dispose);
      Future<void> submit() async {
        switch (method) {
          case 'wallet':
            await checkout.payWithPurchaseWallet('1', '', () {});
          case 'transfer':
            await checkout.placeOrder(callback: () {});
          case 'digital':
            await checkout.digitalPaymentPlaceOrder();
        }
      }

      final first = submit();
      final second = submit();
      expect(checkout.checks, 1);
      expect(checkout.isLoading, isTrue);
      checkout.eligibility.complete(true);
      await expectLater(first, throwsStateError);
      await second;
      expect(service.requests, 1);
      expect(checkout.isLoading, isFalse);
      await expectLater(submit(), throwsStateError);
      expect(service.requests, 2);
    });
  }

  test('rejected eligibility releases the lock without payment', () async {
    final service = _Service();
    final checkout = _Checkout(service);
    addTearDown(checkout.dispose);
    checkout.eligibility.complete(false);
    await checkout.placeOrder(callback: () {});
    expect(checkout.isLoading, isFalse);
    expect(service.requests, 0);
  });
}
