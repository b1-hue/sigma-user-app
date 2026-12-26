import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/no_internet_screen_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/widgets/payment_method_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/widgets/transfer_recipient_card.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeAuthService implements AuthServiceInterface {
  bool loggedIn;
  _FakeAuthService(this.loggedIn);

  @override
  bool isLoggedIn() => loggedIn;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCheckoutService implements CheckoutServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplashController extends SplashController {
  final ConfigModel? _overrideConfig;

  _FakeSplashController(this._overrideConfig)
      : super(splashServiceInterface: null);

  @override
  ConfigModel? get configModel => _overrideConfig;
}

OfflineMethods _makeMethod({
  required int id,
  required String name,
  required String channel,
  required String recipientValue,
}) {
  return OfflineMethods(
    id: id,
    methodName: name,
    paymentChannel: channel,
    methodFields: [
      MethodFields(inputName: 'Account', inputData: recipientValue),
    ],
    methodInformations: [
      MethodInformations(
        customerInput: 'sender_ref',
        customerPlaceholder: 'Reference',
        isRequired: 1,
        inputType: 'text',
      ),
    ],
  );
}

class _SyncAppLocalizationDelegate
    extends LocalizationsDelegate<AppLocalization> {
  final AppLocalization localization;
  const _SyncAppLocalizationDelegate(this.localization);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(localization);

  @override
  bool shouldReload(covariant _SyncAppLocalizationDelegate old) =>
      old.localization != localization;
}

Future<bool?> _pumpSheet(
  WidgetTester tester, {
  required ConfigModel? config,
  required bool loggedIn,
  required CheckoutController checkoutController,
  required bool onlyDigital,
  Locale locale = const Locale('en'),
}) async {
  final splash = _FakeSplashController(config);
  final auth = AuthController(authServiceInterface: _FakeAuthService(loggedIn));
  addTearDown(splash.dispose);
  addTearDown(auth.dispose);

  final localization = AppLocalization(locale);
  await tester.runAsync(localization.load);

  bool? poppedResult;
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SplashController>.value(value: splash),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<CheckoutController>.value(
            value: checkoutController),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: [
          _SyncAppLocalizationDelegate(localization),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                poppedResult = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) =>
                      PaymentMethodBottomSheetWidget(onlyDigital: onlyDigital),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return poppedResult;
}

void main() {
  group('isPrepaidMethodAvailable', () {
    final wallet = _makeMethod(
        id: 1, name: 'Vodafone Cash', channel: 'wallet', recipientValue: '010');
    final insta = _makeMethod(
        id: 2, name: 'InstaPay', channel: 'instapay', recipientValue: 'acc@ip');
    final other = _makeMethod(
        id: 3, name: 'Bank', channel: 'bank', recipientValue: 'IBAN');

    test('returns true only when offline payment is configured with wallet or instapay and not digital-only',
        () {
      final config = ConfigModel(offlinePayment: OfflinePayment(name: 'off'));
      expect(isPrepaidMethodAvailable(config, [wallet], false), isTrue);
      expect(isPrepaidMethodAvailable(config, [insta], false), isTrue);
      expect(isPrepaidMethodAvailable(config, [wallet], true), isFalse);
      expect(isPrepaidMethodAvailable(ConfigModel(), [wallet], false), isFalse);
      expect(isPrepaidMethodAvailable(config, [other], false), isFalse);
      expect(isPrepaidMethodAvailable(config, const [], false), isFalse);
      expect(isPrepaidMethodAvailable(config, null, false), isFalse);
    });
  });

  group('PaymentMethodBottomSheetWidget', () {
    testWidgets(
        'shows empty state and disabled continue button when no payment methods are available',
        (tester) async {
      final checkout =
          CheckoutController(checkoutServiceInterface: _FakeCheckoutService());
      addTearDown(checkout.dispose);

      await _pumpSheet(
        tester,
        config: ConfigModel(walletStatus: 0, offlinePayment: null),
        loggedIn: false,
        checkoutController: checkout,
        onlyDigital: false,
      );

      expect(find.byType(NoInternetOrDataScreenWidget), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.text('Complete payment'), findsOneWidget);
    });

    testWidgets(
        'renders wallet, e-wallet, and instapay options and updates selection and recipient card',
        (tester) async {
      final checkout =
          CheckoutController(checkoutServiceInterface: _FakeCheckoutService())
            ..offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
              _makeMethod(
                id: 11,
                name: 'Mobile Wallet',
                channel: 'wallet',
                recipientValue: '01099999999',
              ),
              _makeMethod(
                id: 22,
                name: 'InstaPay',
                channel: 'instapay',
                recipientValue: 'sigma@instapay',
              ),
            ]);
      addTearDown(checkout.dispose);

      final splash = _FakeSplashController(ConfigModel(
        walletStatus: 1,
        offlinePayment: OfflinePayment(name: 'offline'),
      ));
      final auth =
          AuthController(authServiceInterface: _FakeAuthService(true));
      addTearDown(splash.dispose);
      addTearDown(auth.dispose);

      final localization = AppLocalization(const Locale('en'));
      await tester.runAsync(localization.load);

      bool? result;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SplashController>.value(value: splash),
            ChangeNotifierProvider<AuthController>.value(value: auth),
            ChangeNotifierProvider<CheckoutController>.value(value: checkout),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: [
              _SyncAppLocalizationDelegate(localization),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const PaymentMethodBottomSheetWidget(
                        onlyDigital: false,
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Initially nothing selected, continue button disabled.
      expect(find.byIcon(Icons.account_balance_wallet_outlined), findsOneWidget);
      expect(find.byIcon(Icons.phone_android_rounded), findsOneWidget);
      expect(find.byIcon(Icons.account_balance_rounded), findsOneWidget);
      expect(find.byType(TransferRecipientCard), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      // Select e-wallet transfer channel -> shows wallet recipient card.
      await tester.tap(find.byIcon(Icons.phone_android_rounded));
      await tester.pumpAndSettle();
      expect(checkout.isOfflineChecked, isTrue);
      expect(checkout.selectedTransferChannel, 'wallet');
      expect(checkout.offlineMethodSelectedId, 11);
      expect(find.byType(TransferRecipientCard), findsOneWidget);
      expect(find.text('01099999999'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );

      // Switch to InstaPay channel -> updates recipient card.
      await tester.tap(find.byIcon(Icons.account_balance_rounded));
      await tester.pumpAndSettle();
      expect(checkout.selectedTransferChannel, 'instapay');
      expect(checkout.offlineMethodSelectedId, 22);
      expect(find.text('sigma@instapay'), findsOneWidget);

      // Switch to purchase wallet -> hides TransferRecipientCard and keeps button enabled.
      await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
      await tester.pumpAndSettle();
      expect(checkout.isWalletChecked, isTrue);
      expect(checkout.isOfflineChecked, isFalse);
      expect(find.byType(TransferRecipientCard), findsNothing);

      // Tap Complete payment -> pops with true.
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets(
        'hides offline methods when onlyDigital is true and renders Arabic label in RTL',
        (tester) async {
      final checkout =
          CheckoutController(checkoutServiceInterface: _FakeCheckoutService())
            ..offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
              _makeMethod(
                id: 11,
                name: 'Mobile Wallet',
                channel: 'wallet',
                recipientValue: '01099999999',
              ),
            ]);
      addTearDown(checkout.dispose);

      await _pumpSheet(
        tester,
        config: ConfigModel(
          walletStatus: 1,
          offlinePayment: OfflinePayment(name: 'offline'),
        ),
        loggedIn: true,
        checkoutController: checkout,
        onlyDigital: true,
        locale: const Locale('ar'),
      );

      expect(find.byIcon(Icons.account_balance_wallet_outlined), findsOneWidget);
      expect(find.byIcon(Icons.phone_android_rounded), findsNothing);
      expect(find.byIcon(Icons.account_balance_rounded), findsNothing);
      expect(find.text('إكمال الدفع'), findsOneWidget);
    });
  });
}
