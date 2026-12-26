import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('address form disposes every controller and focus node it owns', () {
    final source = File(
            'lib/features/address/screens/add_new_address_screen.dart')
        .readAsStringSync();
    final dispose = source.substring(source.indexOf('void dispose()'),
        source.indexOf('Widget build(BuildContext context)'));
    for (final owned in [
      '_contactPersonNameController.dispose()',
      '_contactPersonEmailController.dispose()',
      '_contactPersonNumberController.dispose()',
      '_cityController.dispose()',
      '_zipCodeController.dispose()',
      '_countryCodeController.dispose()',
      '_districtController.dispose()',
      '_streetController.dispose()',
      '_landmarkController.dispose()',
      '_areaController.dispose()',
      '_addressNode.dispose()',
      '_nameNode.dispose()',
      '_emailNode.dispose()',
      '_numberNode.dispose()',
      '_zipNode.dispose()',
    ]) {
      expect(dispose, contains(owned));
    }
  });
}
