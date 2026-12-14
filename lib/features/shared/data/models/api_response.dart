import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/features/shared/data/models/api_response_error.dart';
import 'package:duality/generated/l10n.dart';
import 'package:json_annotation/json_annotation.dart';

part 'api_response.g.dart';

@JsonSerializable(explicitToJson: true, genericArgumentFactories: true)
class ApiResponse<T> {
  final dynamic meta;
  final T? data;
  final List<ApiResponseError> errors;

  ApiResponse({
    this.meta,
    this.data,
    this.errors = const [],
  });

  factory ApiResponse.fromJson(Map<String, dynamic> json, T Function(Object? json) fromJsonT) =>
      _$ApiResponseFromJson<T>(json, fromJsonT);
  Map<String, dynamic> toJson(Object Function(T) toJsonT) => _$ApiResponseToJson<T>(this, toJsonT);

  Exception _toException() => errors.isNotEmpty
      ? ApiException(
          errors.first.detail ?? errors.first.title,
          code: errors.first.code,
          title: errors.first.title,
          id: errors.first.id,
          detail: errors.first.detail,
        )
      : UnknownApiException(S.current.networkErrorInvalidResponse);

  T getData() {
    if (data == null) {
      throw _toException();
    }
    return data!;
  }
}
