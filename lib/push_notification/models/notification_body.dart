

class NotificationBody {
  int? orderId;
  String? type;
  String? status;
  String? messageKey;
  String? title;
  String? productId;
  String? slug;
  String? image;


  NotificationBody({
    this.orderId,
    this.type,
    this.status,
    this.messageKey,
    this.title,
    this.productId,
    this.slug,
    this.image
  });

  NotificationBody.fromJson(Map<String, dynamic> json) {
    orderId = int.tryParse('${json['order_id'] ?? ''}');
    type = json['type'] is String ? json['type'] : null;
    if ((orderId ?? 0) <= 0) {
      orderId = null;
      if (type?.toLowerCase() == 'order') type = 'notification';
    }
    messageKey = json['message_key'] is String ? json['message_key'] : null;
    title = json['title'] is String ? json['title'] : null;
    productId = int.tryParse('${json['product_id']}')?.toString();
    slug = json['slug'] is String ? json['slug'] : null;
    image = json['image'] is String ? json['image'] : null;
    status = json['status'] is String ? json['status'] : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['order_id'] = orderId;
    data['type'] = type;
    data['message_key'] = messageKey;
    data['title'] = title;
    data['product_id'] = productId;
    data['slug'] = slug;
    data['image'] = image;
    data['status'] = status;
    return data;
  }


}
