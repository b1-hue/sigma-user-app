import 'dart:typed_data';

import 'package:flutter_sixvalley_ecommerce/helper/payment_proof.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test('an in-memory receipt retains its filename and bytes without opening a disk file', () async {
    final bytes = Uint8List.fromList([137, 80, 78, 71]);
    final proof = XFile.fromData(bytes, name: 'proof.PNG', path: 'proof.PNG');
    final part = await paymentProofPart(proof);
    expect(part.filename, 'proof.PNG');
    expect(await part.finalize().expand((chunk) => chunk).toList(), bytes);
    expect(hasPaymentProofExtension(proof.name), isTrue);
    expect(hasPaymentProofExtension('receipt.png.exe'), isFalse);
  });

  test('empty and oversized receipts never reach multipart encoding', () async {
    for (final size in [0, maxPaymentProofBytes + 1]) {
      final file = XFile.fromData(Uint8List(size), name: 'receipt.jpg');
      await expectLater(paymentProofPart(file), size == 0 ? throwsStateError : throwsFormatException);
    }
  });

  test('the Laravel five MiB boundary is inclusive', () async {
    final file = XFile.fromData(Uint8List(maxPaymentProofBytes), name: 'receipt.webp');
    expect((await paymentProofPart(file)).length, maxPaymentProofBytes);
  });
}
