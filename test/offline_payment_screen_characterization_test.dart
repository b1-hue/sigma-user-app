import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/screens/offline_payment_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/widgets/transfer_recipient_card.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/theme/light_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Labels extends AppLocalization {
  _Labels(super.locale)
      : values = jsonDecode(
            File('assets/language/${locale.languageCode}.json')
                .readAsStringSync()) as Map<String, dynamic>;
  final Map<String, dynamic> values;
  @override
  String? translate(String? key) => values[key]?.toString() ?? key;
}

class _LabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_Labels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _FakeCheckout extends Fake with ChangeNotifier implements CheckoutController {
  _FakeCheckout({
    this.selectedTransferChannel = 'wallet',
    List<String>? keys,
    List<String>? values,
  }) {
    keyList = keys ?? ['sender_name', 'sender_identifier'];
    inputFieldControllerList = [
      for (final value in values ?? const ['Ahmed', '01012345678'])
        TextEditingController(text: value)
    ];
  }

  @override
  OfflinePaymentModel? offlinePaymentModel;
  @override
  int offlineMethodSelectedIndex = 0;
  @override
  bool isLoading = false;
  @override
  int? addressIndex = 0;
  @override
  String selectedTransferChannel;
  @override
  List<String?> keyList = [];
  @override
  List<TextEditingController> inputFieldControllerList = [];
  @override
  TextEditingController orderNoteController = TextEditingController();

  int placeOrderCalls = 0;
  Map<String, dynamic>? lastOrder;

  void disposeControllers() {
    for (final c in inputFieldControllerList) {
      c.dispose();
    }
    orderNoteController.dispose();
  }

  @override
  Future<void> placeOrder({
    required Function callback,
    String? addressID,
    String? couponCode,
    String? couponAmount,
    String? billingAddressId,
    String? orderNote,
    String? transactionId,
    String? paymentNote,
    String? senderName,
    String? senderIdentifier,
    String? paymentProofPath,
    int? id,
    String? name,
    bool isfOffline = false,
    bool wallet = false,
  }) async {
    placeOrderCalls++;
    lastOrder = {
      'callback': callback,
      'addressID': addressID,
      'billingAddressId': billingAddressId,
      'orderNote': orderNote,
      'paymentNote': paymentNote,
      'senderName': senderName,
      'senderIdentifier': senderIdentifier,
      'paymentProofPath': paymentProofPath,
      'isfOffline': isfOffline,
    };
  }
}

class _FakeAddress extends Fake with ChangeNotifier implements AddressController {
  @override
  List<AddressModel>? addressList;
}

class _FakeProfile extends Fake with ChangeNotifier implements ProfileController {}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencyModel: 'single_currency',
        currencySymbolPosition: 'right',
        decimalPointSettings: 2,
      );
  @override
  CurrencyList get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');
  @override
  CurrencyList get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

OfflineMethods _method({
  List<MethodFields> fields = const [],
  List<MethodInformations> infos = const [],
}) =>
    OfflineMethods(
        id: 1,
        methodName: 'Wallet',
        methodFields: fields,
        methodInformations: infos);

Widget _app(Widget home, _FakeCheckout checkout, _FakeAddress address) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckoutController>.value(value: checkout),
      ChangeNotifierProvider<AddressController>.value(value: address),
      ChangeNotifierProvider<ProfileController>.value(value: _FakeProfile()),
      ChangeNotifierProvider<SplashController>.value(value: _FakeSplash()),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      theme: light(),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: home,
    ),
  );
}

void main() {
  const pngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

  testWidgets('resolves sender labels, hints, recipient details and fallback fields',
      (tester) async {
    final checkout = _FakeCheckout(
      selectedTransferChannel: 'instapay',
      keys: [],
      values: ['', '', ''],
    );
    checkout.offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
      _method(
        fields: [
          MethodFields(inputName: 'instapay_account', inputData: 'acc@instapay'),
          MethodFields(inputName: 'Recipient Name', inputData: 'Ahmed'),
        ],
        infos: [
          MethodInformations(
              customerInput: 'sender_name',
              customerPlaceholder: 'Sender name',
              isRequired: 0),
          MethodInformations(
              customerInput: 'sender_identifier',
              customerPlaceholder: '010',
              isRequired: 1),
          MethodInformations(
              customerInput: 'custom_field',
              customerPlaceholder: 'Custom Placeholder',
              isRequired: 1),
        ],
      )
    ]);
    final address = _FakeAddress()..addressList = [AddressModel(id: 7)];
    addTearDown(checkout.disposeControllers);

    await tester.pumpWidget(_app(
        OfflinePaymentScreen(payableAmount: 325, callback: () {}),
        checkout,
        address));
    await tester.pumpAndSettle();

    final card =
        tester.widget<TransferRecipientCard>(find.byType(TransferRecipientCard));
    expect(card.channel, 'instapay');
    expect(card.details.map((d) => '${d.label}=${d.value}'),
        ['instapay_account=acc@instapay', 'Recipient Name=Ahmed']);
    expect(find.text('acc@instapay'), findsOneWidget);
    expect(find.text('Ahmed'), findsNothing);
    expect(find.text('رقم التحويل البنكي'), findsOneWidget);

    expect(find.text('Amount : \u2066325.00\u00A0EGP\u2069'), findsOneWidget);
    expect(find.text('Payment Info'), findsOneWidget);
    List<String> fields() => [
          for (final w in tester
              .widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget)))
            '${w.labelText}|${w.hintText}|${w.required}'
        ];
    expect(
        fields(),
        containsAll([
          'اسم الحساب الخاص بك|Enter the full name used for the transfer|true',
          'الرقم الذي حولت منه|Enter a phone number or InstaPay ID|true',
          'Custom placeholder|Custom placeholder|true',
          "Sender's full name (اختياري)|Enter the full name used for the transfer|false",
          'Phone number or InstaPay ID|Enter a phone number or InstaPay ID|true',
          'Note|Note|false',
        ]));

    // Wallet channel switches sender labels and hints.
    checkout.selectedTransferChannel = 'wallet';
    checkout.offlineMethodSelectedIndex = 0;
    checkout.notifyListeners();
    await tester.pump();
    expect(
        fields(),
        containsAll([
          'اسم المحفظة الخاصة بك|Enter the full name used for the transfer|true',
          'الرقم الذي حولت منه|Enter the wallet or phone number used|true',
        ]));
  });

  testWidgets('proof is required, picks an image and submits the exact offline order payload',
      (tester) async {
    final dir = Directory.systemTemp.createTempSync('c09_offline_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final proof = File('${dir.path}/proof.png')
      ..writeAsBytesSync(base64Decode(pngBase64));

    const pickerChannel = MethodChannel('plugins.flutter.io/image_picker');
    final pickerCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        pickerChannel, (call) async {
      pickerCalls.add(call);
      if (call.method == 'pickImage') return proof.path;
      if (call.method == 'pickMultiImage') return <String>[];
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(pickerChannel, null));

    final checkout = _FakeCheckout(
      keys: ['transfer_proof', 'sender_name', 'sender_identifier'],
      values: ['', 'Ahmed', '01012345678'],
    );
    checkout.orderNoteController.text = 'طلب عادي';
    checkout.offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
      _method(
        fields: [
          MethodFields(inputName: 'wallet_number', inputData: '01000000000')
        ],
        infos: [
          MethodInformations(
              customerInput: 'transfer_proof',
              customerPlaceholder: 'Proof',
              isRequired: 1,
              inputType: 'image'),
        ],
      )
    ]);
    final address = _FakeAddress()..addressList = [AddressModel(id: 7)];
    addTearDown(checkout.disposeControllers);
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(_app(
        OfflinePaymentScreen(payableAmount: 325, callback: () {}),
        checkout,
        address));
    await tester.pumpAndSettle();

    expect(find.text('01000000000'), findsOneWidget);
    final proceed = find.text('Confirm Order');

    // Without a proof the form blocks submission.
    await tester.tap(proceed);
    await tester.pump();
    expect(checkout.placeOrderCalls, 0);
    expect(find.text('Upload the receipt first'), findsOneWidget);

    // Pick a proof image (real file IO needs runAsync).
    final uploadButton = find.text('Upload receipt (up to 5 MB)');
    expect(uploadButton, findsWidgets);
    await tester.ensureVisible(uploadButton.first);
    await tester.runAsync(() async {
      await tester.tap(uploadButton.first);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(pickerCalls.where((c) => c.method == 'pickImage'), hasLength(1));
    expect((pickerCalls.last.arguments as Map)['imageQuality'], 75);
    expect(find.byType(Image), findsWidgets);

    // Note field text is sent as the payment note.
    final noteField = find.byType(TextFormField).last;
    await tester.ensureVisible(noteField);
    await tester.enterText(noteField, 'ملاحظة الدفع');
    await tester.pump();

    await tester.tap(proceed);
    await tester.pumpAndSettle();
    expect(checkout.placeOrderCalls, 1);
    final order = checkout.lastOrder!;
    expect(order['addressID'], '7');
    expect(order['billingAddressId'], '');
    expect(order['orderNote'], 'طلب عادي');
    expect(order['paymentNote'], 'ملاحظة الدفع');
    expect(order['senderName'], 'Ahmed');
    expect(order['senderIdentifier'], '01012345678');
    expect(order['paymentProofPath'], proof.path);
    expect(order['isfOffline'], isTrue);
    expect(order['callback'], isA<Function>());
  });

  testWidgets('invalid sender phone shows the sender details snackbar and does not place the order',
      (tester) async {
    final checkout = _FakeCheckout(
      keys: ['sender_name', 'sender_identifier'],
      values: ['Ahmed', '123'],
    );
    checkout.offlinePaymentModel = OfflinePaymentModel(offlineMethods: [
      _method(infos: const []),
    ]);
    final address = _FakeAddress()..addressList = [AddressModel(id: 7)];
    addTearDown(checkout.disposeControllers);

    await tester.pumpWidget(_app(
        OfflinePaymentScreen(payableAmount: 325, callback: () {}),
        checkout,
        address));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Order'));
    await tester.pump();
    expect(checkout.placeOrderCalls, 0);
    expect(
        find.text(
            "Enter the sender's name and transfer number or ID."),
        findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
