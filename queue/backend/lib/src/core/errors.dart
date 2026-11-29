class ApiError implements Exception {
  ApiError(this.status, this.code, this.message, [this.fields]);
  final int status;
  final String code;
  final String message;
  final Map<String, String>? fields;

  Map<String, Object?> to_json() => {
        'error': {
          'code': code,
          'message': message,
          if (fields != null) 'fields': fields,
        }
      };
}

ApiError bad_request(String message, [Map<String, String>? fields]) =>
    ApiError(400, 'invalid_request', message, fields);
ApiError field_error(String key, String message) =>
    bad_request('Check the highlighted fields', {key: message});
ApiError unauthorized([String message = 'Please log in again']) =>
    ApiError(401, 'unauthorized', message);
ApiError forbidden([String message = 'You are not allowed to do this']) =>
    ApiError(403, 'forbidden', message);
ApiError not_found([String message = 'Record not found']) =>
    ApiError(404, 'not_found', message);
ApiError conflict(String message) => ApiError(409, 'conflict', message);
