import 'dart:io';

class ApiException extends HttpException {
  final int code;
  final String title;
  final String? id;
  final String? detail;

  ApiException(
    super.message, {
    required this.code,
    required this.title,
    this.id,
    this.detail,
  });
}

class UnknownApiException extends HttpException {
  UnknownApiException(super.message);
}
