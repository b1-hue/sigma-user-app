import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_calendar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/wallet/controllers/wallet_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/wallet/widgets/wallet_filter_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class _TestLabels extends AppLocalization {
  _TestLabels(super.locale)
      : _values = jsonDecode(
            File('assets/language/${locale.languageCode}.json').readAsStringSync())
            as Map<String, dynamic>;
  final Map<String, dynamic> _values;
  @override
  String? translate(String? key) => _values[key]?.toString() ?? key;
}

class _TestLabelsDelegate extends LocalizationsDelegate<AppLocalization> {
  const _TestLabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture(_TestLabels(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) => false;
}

class _FakeTheme extends Fake with ChangeNotifier implements ThemeController {
  @override
  bool get darkTheme => false;
}

class _FilterCall {
  _FilterCall(this.offset, this.filterBy, this.startDate, this.endDate, this.transactionTypes);
  final int offset;
  final String? filterBy;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String>? transactionTypes;
}

class _FakeWalletController extends Fake
    with ChangeNotifier
    implements WalletController {
  _FakeWalletController(this.model);
  final WalletTransactionModel? model;
  int initCalls = 0;
  String? selectedFilterByValue;
  Set<String>? earnBy;
  DateTime? startDateValue;
  DateTime? endDateValue;
  final List<_FilterCall> filterCalls = [];

  @override
  WalletTransactionModel? get walletTransactionModel => model;

  @override
  String? get selectedFilterBy => selectedFilterByValue;

  @override
  Set<String>? get selectedEarnByList => earnBy;

  @override
  DateTime? get startDate => startDateValue;

  @override
  DateTime? get endDate => endDateValue;

  @override
  void initFilterData() {
    initCalls++;
    selectedFilterByValue = model?.filterBy;
    earnBy = model?.transactionTypes?.toSet();
    startDateValue = model?.startDate;
    endDateValue = model?.endDate;
  }

  @override
  void setSelectedProductType({String? type, bool isUpdate = true}) {
    selectedFilterByValue = type;
    if (isUpdate) notifyListeners();
  }

  @override
  Future<void> setSelectedDate({required DateTime? startDate, required DateTime? endDate}) async {
    startDateValue = startDate;
    endDateValue = endDate;
    notifyListeners();
  }

  @override
  void onUpdateEarnBy(String value, {bool isUpdate = true}) {
    earnBy ??= <String>{};
    if (earnBy!.contains(value)) {
      earnBy!.remove(value);
    } else {
      earnBy!.add(value);
    }
    if (isUpdate) notifyListeners();
  }

  @override
  Future<void> getTransactionList(
    int offset, {
    bool reload = false,
    bool isUpdate = true,
    String? filterBy,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? transactionTypes,
  }) async {
    filterCalls.add(_FilterCall(offset, filterBy, startDate, endDate, transactionTypes));
  }
}

Widget _wrap(_FakeWalletController controller, {Widget? home}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<WalletController>.value(value: controller),
      ChangeNotifierProvider<ThemeController>.value(value: _FakeTheme()),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _TestLabelsDelegate(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: home ?? const Scaffold(body: WalletFilterBottomSheetWidget()),
    ),
  );
}

Widget _hostWithOpenButton(_FakeWalletController controller) {
  return _wrap(
    controller,
    home: Builder(
      builder: (context) => Scaffold(
        body: ElevatedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: WalletFilterBottomSheetWidget()),
          )),
          child: const Text('OPEN'),
        ),
      ),
    ),
  );
}

Future<void> _openSheet(WidgetTester tester, _FakeWalletController controller) async {
  await tester.pumpWidget(_hostWithOpenButton(controller));
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
  expect(find.byType(WalletFilterBottomSheetWidget), findsOneWidget);
}

CustomButton _button(WidgetTester tester, String text) {
  return tester.widget<CustomButton>(find.byWidgetPredicate(
      (widget) => widget is CustomButton && widget.buttonText == text));
}

void _testWidgets(String description, WidgetTesterCallback callback) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await callback(tester);
  });
}

void main() {
  _testWidgets('renders filter sections, loading state and earn-by items', (tester) async {
    final controller = _FakeWalletController(null);
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(controller));

    expect(controller.initCalls, 1);
    expect(find.text('Filter Data'), findsOneWidget);
    expect(find.text('Filter By'), findsOneWidget);
    expect(find.text('Date Range'), findsOneWidget);
    expect(find.text('Earn by'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Debit'), findsOneWidget);
    expect(find.text('Credit'), findsOneWidget);
    expect(find.text('dd-mm-yyyy'), findsNWidgets(2));
    expect(_button(tester, 'Filter').isLoading, isTrue);
    expect(_button(tester, 'Clear Filter').isLoading, isFalse);
    expect(find.byIcon(Icons.check_box_outline_blank_rounded), findsNWidgets(7));
    expect(find.byIcon(Icons.check_box_outlined), findsNothing);
    expect(find.text('Add Fund by Admin'), findsOneWidget);
    expect(find.text('Order Transactions'), findsOneWidget);
  });

  _testWidgets('selecting type and earn-by values sends filter payload and pops',
      (tester) async {
    final model = WalletTransactionModel.fromJson({
      'filter_by': null,
      'transaction_types': <String>[],
    });
    final controller = _FakeWalletController(model);
    addTearDown(controller.dispose);
    await _openSheet(tester, controller);

    expect(_button(tester, 'Filter').onTap, isNull);

    await tester.tap(find.text('Debit'));
    await tester.pump();
    expect(controller.selectedFilterBy, 'debit');
    expect(_button(tester, 'Filter').onTap, isNotNull);

    await tester.tap(find.text('Order Transactions'));
    await tester.pump();
    expect(controller.earnBy, {'order_place'});
    expect(find.byIcon(Icons.check_box_outlined), findsOneWidget);
    expect(find.byIcon(Icons.check_box_outline_blank_rounded), findsNWidgets(6));

    await tester.tap(find.text('Order Transactions'));
    await tester.pump();
    expect(controller.earnBy, isEmpty);
    expect(find.byIcon(Icons.check_box_outlined), findsNothing);

    await tester.tap(find.text('Order Transactions'));
    await tester.pump();
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    expect(controller.filterCalls, hasLength(1));
    final call = controller.filterCalls.single;
    expect(call.offset, 1);
    expect(call.filterBy, 'debit');
    expect(call.transactionTypes, ['order_place']);
    expect(call.startDate, isNull);
    expect(call.endDate, isNull);
    expect(find.byType(WalletFilterBottomSheetWidget), findsNothing);
  });

  _testWidgets('date range dialog forwards the selected range and allows filtering',
      (tester) async {
    final model = WalletTransactionModel.fromJson({
      'filter_by': null,
      'transaction_types': <String>[],
    });
    final controller = _FakeWalletController(model);
    addTearDown(controller.dispose);
    await _openSheet(tester, controller);

    await tester.tap(find.text('dd-mm-yyyy').first);
    await tester.pumpAndSettle();
    expect(find.byType(CustomCalendarWidget), findsOneWidget);

    final start = DateTime(2026, 1, 1);
    final end = DateTime(2026, 1, 31);
    tester.widget<CustomCalendarWidget>(find.byType(CustomCalendarWidget))
        .onSubmit(PickerDateRange(start, end));
    await tester.pump();
    expect(controller.startDate, start);
    expect(controller.endDate, end);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomCalendarWidget), findsNothing);
    expect(controller.endDate, end);
    expect(_button(tester, 'Filter').onTap, isNotNull);
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    final call = controller.filterCalls.single;
    expect(call.startDate, start);
    expect(call.endDate, end);
    expect(find.byType(WalletFilterBottomSheetWidget), findsNothing);
  });

  _testWidgets('clear filter pops and reloads only when a filter was applied',
      (tester) async {
    final withFilters = _FakeWalletController(WalletTransactionModel.fromJson({
      'filter_by': 'debit',
      'transaction_types': ['order_place'],
    }));
    addTearDown(withFilters.dispose);
    await _openSheet(tester, withFilters);
    expect(_button(tester, 'Filter').onTap, isNull);

    await tester.tap(find.text('Clear Filter'));
    await tester.pumpAndSettle();
    expect(withFilters.filterCalls, hasLength(1));
    expect(withFilters.filterCalls.single.offset, 1);
    expect(withFilters.filterCalls.single.filterBy, isNull);
    expect(withFilters.filterCalls.single.transactionTypes, isNull);
    expect(withFilters.filterCalls.single.startDate, isNull);
    expect(withFilters.filterCalls.single.endDate, isNull);
    expect(find.byType(WalletFilterBottomSheetWidget), findsNothing);

    final noFilters = _FakeWalletController(WalletTransactionModel.fromJson({
      'filter_by': null,
      'transaction_types': <String>[],
    }));
    addTearDown(noFilters.dispose);
    await _openSheet(tester, noFilters);
    await tester.tap(find.text('Clear Filter'));
    await tester.pumpAndSettle();
    expect(noFilters.filterCalls, isEmpty);
    expect(find.byType(WalletFilterBottomSheetWidget), findsNothing);
  });

  _testWidgets('close icon pops the sheet', (tester) async {
    final controller = _FakeWalletController(WalletTransactionModel.fromJson({
      'filter_by': null,
      'transaction_types': <String>[],
    }));
    addTearDown(controller.dispose);
    await _openSheet(tester, controller);

    final close = find.byWidgetPredicate((widget) =>
        widget is CustomAssetImageWidget && widget.image == Images.crossIcon);
    expect(close, findsOneWidget);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byType(WalletFilterBottomSheetWidget), findsNothing);
  });
}
