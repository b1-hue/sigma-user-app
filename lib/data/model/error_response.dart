class ErrorResponse {
  List<Errors>? errors;

  ErrorResponse({this.errors});

  ErrorResponse.fromJson(Map<String, dynamic> json) {
    final items = <Errors>[];
    void add(Object? code, Object? message) {
      if (message is String && message.trim().isNotEmpty) {
        items.add(Errors(code: code?.toString(), message: message));
      }
    }

    final errorsData = json['errors'];
    if (errorsData is List) {
      for (final item in errorsData) {
        if (item is Map) {
          add(item['code'], item['message']);
        } else {
          add(null, item);
        }
      }
    } else if (errorsData is Map) {
      errorsData.forEach((key, value) {
        if (value is List) {
          for (final message in value) {
            add(key, message);
          }
        } else {
          add(key, value);
        }
      });
    }
    if (items.isEmpty) add(null, json['message']);
    errors = items;
  }

}

class Errors {
  String? code;
  String? message;

  Errors({this.code, this.message});

  Errors.fromJson(Map<String, dynamic> json) {
    code = json['code']?.toString();
    message = json['message'];
  }

}
