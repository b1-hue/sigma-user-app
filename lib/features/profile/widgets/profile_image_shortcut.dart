import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/features/profile/controllers/profile_contrroller.dart';

Future<void> changeCustomerProfileImage(BuildContext context) async {
  try {
    final image = await _pickProfileImage();
    if (image == null || !context.mounted) return;
    await _uploadPickedProfileImage(context, image);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'تعذر تحديث الصورة. اختر صورة JPG أو PNG أو WebP أقل من 5 ميجابايت وأعد المحاولة.')));
    }
  }
}

Future<XFile?> _pickProfileImage() {
  return ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85);
}

Future<void> _uploadPickedProfileImage(
    BuildContext context, XFile image) async {
  if (await image.length() > 5 * 1024 * 1024) {
    throw StateError('اختر صورة أقل من 5 ميجابايت.');
  }
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final progress = ValueNotifier<double?>(null);
  if (!context.mounted) {
    progress.dispose();
    return;
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  final dialog = _uploadProgressDialog(context, progress);
  navigator.push(dialog);
  try {
    await _sendProfileImageUpload(image, progress);
    if (context.mounted) {
      await Provider.of<ProfileController>(context, listen: false)
          .getUserInfo(context);
    }
    if (!messenger.mounted) return;
    messenger.showSnackBar(
        const SnackBar(content: Text('تم تحديث صورة الملف الشخصي.')));
  } finally {
    if (dialog.isActive) navigator.removeRoute(dialog);
    progress.dispose();
  }
}

DialogRoute<void> _uploadProgressDialog(
    BuildContext context, ValueNotifier<double?> progress) {
  return DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
              title: const Text('رفع صورة الملف الشخصي'),
              content: ValueListenableBuilder<double?>(
                  valueListenable: progress,
                  builder: (ctx, value, child) =>
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        LinearProgressIndicator(value: value),
                        const SizedBox(height: 16),
                        Text(value == null
                            ? 'جاري الرفع'
                            : '${(value * 100).round()}%')
                      ])))));
}

Future<void> _sendProfileImageUpload(
    XFile image, ValueNotifier<double?> progress) async {
  await di.sl<DioClient>().post('/api/v1/customer/profile-image',
      data: FormData.fromMap({
        // Bytes work on every platform (a file path does not exist on web).
        'image': MultipartFile.fromBytes(await image.readAsBytes(),
            filename: image.name)
      }), onSendProgress: (sent, total) {
    progress.value = total > 0 ? sent / total : null;
  });
}
