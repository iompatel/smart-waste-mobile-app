/// Typed API exception carrying HTTP status code and optional backend error code (e.g. EMAIL_NOT_VERIFIED).
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => statusCode == null ? message : '$message (HTTP $statusCode)';
}
