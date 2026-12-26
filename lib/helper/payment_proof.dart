import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

const maxPaymentProofBytes = 5 * 1024 * 1024;

bool hasPaymentProofExtension(String name) =>
    const {'jpg', 'jpeg', 'png', 'webp'}.contains(name.split('.').last.toLowerCase()) &&
    name.contains('.');

Future<Uint8List> readPaymentProof(XFile file) async {
  final length = await file.length();
  if (length <= 0) throw StateError('Empty payment proof');
  if (length > maxPaymentProofBytes) {
    throw const FormatException('Invalid payment proof size');
  }
  final bytes = await file.readAsBytes();
  if (bytes.length != length) {
    throw StateError('Payment proof changed while reading');
  }
  return bytes;
}

Future<MultipartFile> paymentProofPart(XFile file, {String? filename}) async {
  final bytes = await readPaymentProof(file);
  return MultipartFile.fromBytes(bytes, filename: filename ?? file.name);
}
