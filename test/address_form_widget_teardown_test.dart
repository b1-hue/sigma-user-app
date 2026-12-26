import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/services/address_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/screens/add_new_address_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/services/auth_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/location/controllers/location_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/location/domain/services/location_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';

class _AddressService extends Fake implements AddressServiceInterface {}

class _Address extends AddressController {
  _Address() : super(addressServiceInterface: _AddressService());
  @override
  Future<void> getShippingGovernorates() async {}
  @override
  Future<void> getRestrictedDeliveryCountryList() async {}
  @override
  Future<void> getRestrictedDeliveryZipList() async {}
}

class _AuthService extends Fake implements AuthServiceInterface {}

class _Auth extends AuthController {
  _Auth() : super(authServiceInterface: _AuthService());
  @override
  bool isLoggedIn() => true;
  @override
  void setCountryCode(String countryCode, {bool notify = true}) {}
}

class _LocationService extends Fake implements LocationServiceInterface {}

void main() {
  testWidgets('real address form disposes all rendered controllers on teardown',
      (tester) async {
    final auth = _Auth();
    final address = _Address();
    final location = LocationController(locationServiceInterface: _LocationService());
    final profile = ProfileController(profileServiceInterface: null);
    addTearDown(auth.dispose);
    addTearDown(address.dispose);
    addTearDown(location.dispose);
    addTearDown(profile.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<AddressController>.value(value: address),
        ChangeNotifierProvider<LocationController>.value(value: location),
        ChangeNotifierProvider<ProfileController>.value(value: profile),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        home: const AddNewAddressScreen(),
      ),
    ));
    await tester.pump();
    expect(find.byType(AddNewAddressScreen), findsOneWidget);
    final controllers = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller)
        .whereType<TextEditingController>()
        .toSet();
    expect(controllers, isNotEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    for (final controller in controllers) {
      if (identical(controller, location.locationController)) continue;
      expect(() => controller.addListener(() {}), throwsFlutterError);
    }
  });
}
