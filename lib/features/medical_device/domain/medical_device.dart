import 'package:dio/dio.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/di_container.dart' as di;

int? _parsePositiveInt(dynamic raw) {
  if (raw is int) return raw > 0 ? raw : null;
  if (raw is double) {
    if (!raw.isFinite || raw != raw.truncateToDouble()) return null;
    final parsed = raw.toInt();
    return parsed > 0 ? parsed : null;
  }
  if (raw is String) {
    final trimmed = raw.trim();
    if (!RegExp(r'^[1-9]\d*$').hasMatch(trimmed)) return null;
    return int.tryParse(trimmed);
  }
  return null;
}

/// A company medical device as `/api/v1/medical-devices` sends it.
class MedicalDevice {
  final int id;
  final String name;
  final String? description;
  final List<String> specifications;
  final double? price;
  final double reportPrice;
  final String? condition;
  final String? origin;
  final String imageUrl;
  final List<String> images;

  const MedicalDevice({
    required this.id,
    required this.name,
    this.description,
    this.specifications = const [],
    this.price,
    this.reportPrice = 0,
    this.condition,
    this.origin,
    this.imageUrl = '',
    this.images = const [],
  });

  bool get isNew => condition == 'new';

  factory MedicalDevice.fromJson(Map<String, dynamic> json) {
    final parsedId = _parsePositiveInt(json['id']);
    if (parsedId == null) {
      throw const FormatException('Invalid medical device id');
    }
    return MedicalDevice(
      id: parsedId,
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      specifications: [
        for (final line in (json['specifications'] as List? ?? const []))
          line.toString()
      ],
      price: (json['price'] as num?)?.toDouble(),
      reportPrice: (json['report_price'] as num?)?.toDouble() ?? 0,
      condition: json['condition']?.toString(),
      origin: json['origin']?.toString(),
      imageUrl: json['image_url']?.toString() ?? '',
      images: [
        for (final url in (json['images'] as List? ?? const [])) url.toString()
      ],
    );
  }
}

/// The customer's inspection request: the website's four steps and where it stands.
class MedicalDeviceRequest {
  final int step;
  final bool viaCart;
  final List<String> steps;
  final int? conversationId;
  const MedicalDeviceRequest(
      {required this.step,
      required this.viaCart,
      required this.steps,
      this.conversationId});

  factory MedicalDeviceRequest.fromJson(Map<String, dynamic> json) =>
      MedicalDeviceRequest(
        step: (json['step'] as num?)?.toInt() ?? 1,
        viaCart: json['via_cart'] == true,
        steps: [for (final s in (json['steps'] as List? ?? const [])) '$s'],
        conversationId: (json['conversation_id'] as num?)?.toInt(),
      );
}

class MedicalDevicePage {
  final MedicalDevice device;
  final bool signedIn;
  final double? walletBalance;
  final MedicalDeviceRequest? request;

  /// unavailable, no_price, available, in_cart, ordered or sold_out.
  final String cartState;
  final String purchaseMessage;

  const MedicalDevicePage({
    required this.device,
    required this.signedIn,
    this.walletBalance,
    this.request,
    this.cartState = 'unavailable',
    this.purchaseMessage = '',
  });

  factory MedicalDevicePage.fromJson(Map<String, dynamic> json) =>
      MedicalDevicePage(
        device: MedicalDevice.fromJson(Map<String, dynamic>.from(json['device'])),
        signedIn: json['signed_in'] == true,
        walletBalance: (json['wallet_balance'] as num?)?.toDouble(),
        request: json['request'] is Map
            ? MedicalDeviceRequest.fromJson(
                Map<String, dynamic>.from(json['request']))
            : null,
        cartState: json['cart_state']?.toString() ?? 'unavailable',
        purchaseMessage: json['purchase_message']?.toString() ?? '',
      );
}

/// Calls to the device endpoints. Errors come back as the server's own Arabic message.
class MedicalDeviceApi {
  static DioClient get _dio => di.sl<DioClient>();

  static Future<({List<MedicalDevice> devices, bool hasMore})> list(
      int page) async {
    final response =
        await _dio.get('/api/v1/medical-devices', queryParameters: {'page': page});
    if (response.data is! Map) {
      throw const FormatException('Invalid medical device list payload');
    }
    final data = Map<String, dynamic>.from(response.data);
    final devices = [
      for (final item in (data['data'] as List? ?? const []))
        if (item is Map)
          MedicalDevice.fromJson(Map<String, dynamic>.from(item))
    ];
    final current = (data['current_page'] as num?)?.toInt() ?? page;
    final last = (data['last_page'] as num?)?.toInt() ?? page;
    return (devices: devices, hasMore: current < last);
  }

  static Future<MedicalDevicePage> show(int id) async {
    final response = await _dio.get('/api/v1/medical-devices/$id');
    if (response.data is! Map || response.data['device'] is! Map) {
      throw const FormatException('Invalid medical device detail payload');
    }
    return MedicalDevicePage.fromJson(Map<String, dynamic>.from(response.data));
  }

  static Future<String> payReport(int id, double reportPrice) =>
      _message(_dio.post('/api/v1/medical-devices/$id/report-payment',
          data: {'report_price': reportPrice}));

  static Future<String> addToCart(int id) =>
      _message(_dio.post('/api/v1/medical-devices/$id/add-to-cart'));

  static Future<String> requestPurchase(int id) =>
      _message(_dio.post('/api/v1/medical-devices/$id/purchase-request'));

  static Future<String> _message(Future<Response> call) async {
    final response = await call;
    return (response.data is Map ? response.data['message'] : null)
            ?.toString() ??
        '';
  }

  /// The message Laravel sent with a refusal (validation or 403), or a general one.
  static String errorText(Object error) {
    if (error is DioException && error.response?.data is Map) {
      final data = Map<String, dynamic>.from(error.response!.data);
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return '${first.first}';
      }
      if (errors is List && errors.isNotEmpty && errors.first is Map) {
        final message = (errors.first as Map)['message'];
        if (message != null) return '$message';
      }
      if (data['message'] is String && '${data['message']}'.isNotEmpty) {
        return '${data['message']}';
      }
    }
    return 'حصلت مشكلة. حاول تاني.';
  }
}
