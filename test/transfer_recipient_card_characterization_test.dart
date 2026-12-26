import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/widgets/transfer_recipient_card.dart';
import 'package:flutter_sixvalley_ecommerce/localization/app_localization.dart';
import 'package:flutter_test/flutter_test.dart';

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

Widget _app({required String channel, required List<TransferRecipientDetail> details}) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: ThemeData.light(),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      _LabelsDelegate(),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(
      body: SingleChildScrollView(
        child: TransferRecipientCard(channel: channel, details: details),
      ),
    ),
  );
}

void main() {
  testWidgets('hides name/owner details and empty values, localizes labels and shows copy only for numbers',
      (tester) async {
    await tester.pumpWidget(_app(
      channel: 'wallet',
      details: const [
        TransferRecipientDetail('Recipient Name', 'Ahmed Ali'),
        TransferRecipientDetail('owner', 'owner-value'),
        TransferRecipientDetail('holder_name', 'holder-value'),
        TransferRecipientDetail('wallet_number', '01012345678'),
        TransferRecipientDetail('phone', '   '),
        TransferRecipientDetail('account_number', 'C0001'),
        TransferRecipientDetail('branch', 'Main'),
        TransferRecipientDetail('address', 'Cairo'),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Electronic wallet'), findsOneWidget);
    expect(find.text('Complete the transfer and attach a screenshot of the receipt.'),
        findsOneWidget);
    expect(find.textContaining('Ahmed'), findsNothing);
    expect(find.text('owner-value'), findsNothing);
    expect(find.text('holder-value'), findsNothing);
    expect(find.text('01012345678'), findsOneWidget);
    expect(find.text('C0001'), findsOneWidget);
    expect(find.text('branch'), findsOneWidget);
    expect(find.text('Cairo'), findsOneWidget);
    // Wallet labels for number/account details resolve to the wallet number.
    expect(find.text('رقم المحفظة'), findsNWidgets(2));
    expect(find.text('رقم التحويل البنكي'), findsNothing);
    expect(find.text('address'), findsOneWidget);
    // Copy icon is shown only for copyable values (wallet_number, account_number, phone empty hidden, address).
    expect(find.byIcon(Icons.copy_rounded), findsNWidgets(3));
  });

  testWidgets('instapay channel uses the bank transfer number label and copies values',
      (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_app(
      channel: 'instapay',
      details: const [
        TransferRecipientDetail('instapay_account', 'user@instapay'),
        TransferRecipientDetail('custom_field', 'some-value'),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('InstaPay'), findsOneWidget);
    expect(find.text('رقم التحويل البنكي'), findsOneWidget);
    expect(find.text('custom field'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.copy_rounded));
    await tester.pump();
    final clip = calls.where((c) => c.method == 'Clipboard.setData').toList();
    expect(clip, hasLength(1));
    expect((clip.single.arguments as Map)['text'], 'user@instapay');
    expect(find.text('تم نسخ الرقم'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('unknown labels fall back to spaces and works in Arabic', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        _LabelsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Scaffold(
        body: TransferRecipientCard(
          channel: 'wallet',
          details: [TransferRecipientDetail('extra_info', 'value')],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('الدفع بمحفظة إلكترونية'), findsOneWidget);
    expect(find.text('extra info'), findsOneWidget);
    expect(find.text('قم بالتحويل وأرفق صورة لإثبات الدفع.'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsNothing);
  });
}
