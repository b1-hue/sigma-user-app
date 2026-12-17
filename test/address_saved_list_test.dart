import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/no_internet_screen_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/screens/saved_address_list_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/widgets/address_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/widgets/address_type_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/controllers/shipping_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart' show navigatorKey;
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
          File('assets/language/${locale.languageCode}.json').readAsStringSync(),
        ) as Map<String, dynamic>;

  final Map<String, dynamic> _values;

  @override
  String? translate(String? key) => _values[key]?.toString() ?? '$key';
}

class _SyncLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _SyncLabelsDelegate(this.labels);
  final AppLocalization labels;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(labels);

  @override
  bool shouldReload(covariant _SyncLabelsDelegate old) => old.labels != labels;
}

class _FakeSplash extends Fake with ChangeNotifier implements SplashController {
  @override
  ConfigModel get configModel => ConfigModel(
        currencyModel: 'single_currency',
        currencySymbolPosition: 'left',
        decimalPointSettings: 2,
      );

  @override
  CurrencyList get myCurrency =>
      CurrencyList(symbol: 'EGP', exchangeRate: 1.0, code: 'EGP');

  @override
  CurrencyList get usdCurrency =>
      CurrencyList(symbol: 'USD', exchangeRate: 1.0, code: 'USD');
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FakeAddress extends Fake
    with ChangeNotifier
    implements AddressController {
  _FakeAddress(this.addressList);

  @override
  final List<AddressModel>? addressList;
  int getAddressListCalls = 0;

  @override
  Future<List<AddressModel>?> getAddressList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async {
    getAddressListCalls++;
    return addressList;
  }
}

class _FakeShipping extends Fake
    with ChangeNotifier
    implements ShippingController {
  bool loading = false;
  List<Map<String, dynamic>> options = [];
  bool quoteResult = true;
  bool selectResult = true;
  final quoteCalls = <int>[];
  final selectCalls = <(int, String)>[];

  @override
  bool get isLoading => loading;

  @override
  List<Map<String, dynamic>> get quotedOptions => options;

  @override
  Future<bool> quoteForAddress(BuildContext context, int addressId) async {
    quoteCalls.add(addressId);
    return quoteResult;
  }

  @override
  Future<bool> selectQuoteForAddress(
      BuildContext context, int addressId, String option) async {
    selectCalls.add((addressId, option));
    return selectResult;
  }
}

class _FakeCheckout extends Fake
    with ChangeNotifier
    implements CheckoutController {
  int? currentAddressIndex;
  final setAddressCalls = <(int, int?)>[];

  @override
  int? get addressIndex => currentAddressIndex;

  @override
  void setAddressIndex(int index, {int? addressId}) {
    currentAddressIndex = index;
    setAddressCalls.add((index, addressId));
    notifyListeners();
  }
}

class _ScreenHost extends StatelessWidget {
  const _ScreenHost({this.fromGuest = false, this.fromCheckout = false});
  final bool fromGuest;
  final bool fromCheckout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => SavedAddressListScreen(
                fromGuest: fromGuest, fromCheckout: fromCheckout),
          )),
          child: const Text('open-screen'),
        ),
      ),
    );
  }
}

AddressModel _address(int? id, String text, {String type = 'home'}) =>
    AddressModel(id: id, address: text, addressType: type);

Future<void> _pumpScreen(
  WidgetTester tester, {
  required _FakeAddress address,
  required _FakeShipping shipping,
  required _FakeCheckout checkout,
  bool fromGuest = false,
  bool fromCheckout = false,
  bool push = false,
  bool settle = true,
}) async {
  final splash = _FakeSplash();
  final theme = _FakeTheme();
  addTearDown(splash.dispose);
  addTearDown(theme.dispose);
  final labels = _TestLabels(const Locale('en'));
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<AddressController>.value(value: address),
      ChangeNotifierProvider<ShippingController>.value(value: shipping),
      ChangeNotifierProvider<CheckoutController>.value(value: checkout),
      ChangeNotifierProvider<SplashController>.value(value: splash),
      ChangeNotifierProvider<ThemeController>.value(value: theme),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: [
        _SyncLabelsDelegate(labels),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: push
          ? _ScreenHost(fromGuest: fromGuest, fromCheckout: fromCheckout)
          : SavedAddressListScreen(
              fromGuest: fromGuest, fromCheckout: fromCheckout),
    ),
  ));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  if (push) {
    await tester.tap(find.text('open-screen'));
    await tester.pumpAndSettle();
  }
}

List<Map<String, dynamic>> _options() => [
      {
        'key': 'sigma',
        'shipping_cost': '120',
        'minimum_business_days': 2,
        'maximum_business_days': 4,
      },
      {
        'key': 'normal',
        'shipping_cost': 75.5,
        'minimum_business_days': 3,
        'maximum_business_days': 6,
      },
    ];

void main() {
  testWidgets('renders saved addresses, app bar title and add button',
      (tester) async {
    final address = _FakeAddress([
      _address(10, 'Home 1', type: 'home'),
      _address(11, 'Office 2', type: 'office'),
      _address(12, 'Other 3', type: 'other'),
    ]);
    await _pumpScreen(
      tester,
      address: address,
      shipping: _FakeShipping(),
      checkout: _FakeCheckout(),
    );

    expect(address.getAddressListCalls, 1);
    expect(find.text('Shipping Address List'), findsOneWidget);
    expect(find.text('Home 1'), findsOneWidget);
    expect(find.text('Office 2'), findsOneWidget);
    expect(find.text('Other 3'), findsOneWidget);
    expect(find.byType(AddressTypeWidget), findsNWidgets(3));
    expect(find.text('Add New Address'), findsOneWidget);
    expect(find.byIcon(Icons.add_location_alt_outlined), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
  });

  testWidgets('guest mode uses the generic address list title',
      (tester) async {
    await _pumpScreen(
      tester,
      address: _FakeAddress([_address(10, 'Home 1')]),
      shipping: _FakeShipping(),
      checkout: _FakeCheckout(),
      fromGuest: true,
    );

    expect(find.text('Address List'), findsOneWidget);
    expect(find.text('Shipping Address List'), findsNothing);
  });

  testWidgets('empty address list shows the no-address state',
      (tester) async {
    await _pumpScreen(
      tester,
      address: _FakeAddress(<AddressModel>[]),
      shipping: _FakeShipping(),
      checkout: _FakeCheckout(),
    );

    final noData = tester.widget<NoInternetOrDataScreenWidget>(
        find.byType(NoInternetOrDataScreenWidget));
    expect(noData.message, 'no_address_found');
    expect(noData.isNoInternet, isFalse);
    expect(find.byType(AddressTypeWidget), findsNothing);
    expect(find.byType(AddressShimmerWidget), findsNothing);
  });

  testWidgets('regression: null address list shimmer renders without layout crash',
      (tester) async {
    await _pumpScreen(
      tester,
      address: _FakeAddress(null),
      shipping: _FakeShipping(),
      checkout: _FakeCheckout(),
      settle: false,
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(AddressShimmerWidget), findsOneWidget);
    expect(find.byType(AddressTypeWidget), findsNothing);
  });

  testWidgets('tapping an address without id or failed quote stops early',
      (tester) async {
    final shipping = _FakeShipping();
    final checkout = _FakeCheckout();
    await _pumpScreen(
      tester,
      address: _FakeAddress([
        _address(null, 'Missing Id'),
        _address(21, 'Quote Fails'),
      ]),
      shipping: shipping,
      checkout: checkout,
    );

    await tester.tap(find.text('Missing Id'));
    await tester.pumpAndSettle();
    expect(shipping.quoteCalls, isEmpty);
    expect(find.text('Choose Shipping Method'), findsNothing);

    shipping.quoteResult = false;
    await tester.tap(find.text('Quote Fails'));
    await tester.pumpAndSettle();
    expect(shipping.quoteCalls, [21]);
    expect(shipping.selectCalls, isEmpty);
    expect(checkout.setAddressCalls, isEmpty);
    expect(find.text('Choose Shipping Method'), findsNothing);
  });

  testWidgets('quote sheet lists shipping methods with prices and badges',
      (tester) async {
    final shipping = _FakeShipping()..options = _options();
    final checkout = _FakeCheckout();
    await _pumpScreen(
      tester,
      address: _FakeAddress([_address(10, 'Home 1')]),
      shipping: shipping,
      checkout: checkout,
      push: true,
    );

    await tester.tap(find.text('Home 1'));
    await tester.pumpAndSettle();

    expect(shipping.quoteCalls, [10]);
    expect(find.text('Choose Shipping Method'), findsOneWidget);
    expect(
        find.text(
            'Shipping price is calculated from your governorate and address.'),
        findsOneWidget);
    expect(find.text('Sigma shipping'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Arrives in 2\u20134 business days'), findsOneWidget);
    expect(find.textContaining('120.00'), findsOneWidget);
    expect(find.text('Normal shipping'), findsOneWidget);
    expect(find.text('Arrives in 3\u20136 business days'), findsOneWidget);
    expect(find.textContaining('75.50'), findsOneWidget);
    final buttons = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    expect(buttons, hasLength(2));
    expect(buttons.every((button) => button.onPressed != null), isTrue);
  });

  testWidgets('quote options are disabled while shipping is loading',
      (tester) async {
    final shipping = _FakeShipping()
      ..options = _options()
      ..loading = true;
    await _pumpScreen(
      tester,
      address: _FakeAddress([_address(10, 'Home 1')]),
      shipping: shipping,
      checkout: _FakeCheckout(),
      push: true,
    );

    await tester.tap(find.text('Home 1'));
    await tester.pumpAndSettle();

    final buttons = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    expect(buttons, hasLength(2));
    expect(buttons.every((button) => button.onPressed == null), isTrue);
  });

  testWidgets('selecting a quote sets the address index and pops the screen',
      (tester) async {
    final shipping = _FakeShipping()..options = _options();
    final checkout = _FakeCheckout();
    await _pumpScreen(
      tester,
      address: _FakeAddress([
        _address(10, 'Home 1'),
        _address(11, 'Home 2'),
      ]),
      shipping: shipping,
      checkout: checkout,
      push: true,
    );

    await tester.tap(find.text('Home 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Normal shipping'));
    await tester.pumpAndSettle();

    expect(shipping.quoteCalls, [11]);
    expect(shipping.selectCalls, [(11, 'normal')]);
    expect(checkout.setAddressCalls, [(1, 11)]);
    expect(find.text('Choose Shipping Method'), findsNothing);
    expect(find.text('Shipping Address List'), findsNothing);
    expect(find.text('open-screen'), findsOneWidget);
  });

  testWidgets('failed quote selection keeps the sheet open',
      (tester) async {
    final shipping = _FakeShipping()
      ..options = _options()
      ..selectResult = false;
    final checkout = _FakeCheckout();
    await _pumpScreen(
      tester,
      address: _FakeAddress([_address(10, 'Home 1')]),
      shipping: shipping,
      checkout: checkout,
      push: true,
    );

    await tester.tap(find.text('Home 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sigma shipping'));
    await tester.pumpAndSettle();

    expect(shipping.selectCalls, [(10, 'sigma')]);
    expect(checkout.setAddressCalls, isEmpty);
    expect(find.text('Choose Shipping Method'), findsOneWidget);
    expect(find.text('Shipping Address List'), findsOneWidget);
  });

  testWidgets('dismissing the quote sheet leaves selection unchanged',
      (tester) async {
    final shipping = _FakeShipping()..options = _options();
    final checkout = _FakeCheckout();
    await _pumpScreen(
      tester,
      address: _FakeAddress([_address(10, 'Home 1')]),
      shipping: shipping,
      checkout: checkout,
      push: true,
    );

    await tester.tap(find.text('Home 1'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Choose Shipping Method'))).pop();
    await tester.pumpAndSettle();

    expect(shipping.selectCalls, isEmpty);
    expect(checkout.setAddressCalls, isEmpty);
    expect(find.text('Choose Shipping Method'), findsNothing);
    expect(find.text('Shipping Address List'), findsOneWidget);
  });
}
