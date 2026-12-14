import 'package:duality/core/errors/failure.dart';

/// Result wrapper for async operations that need independent error handling.
///
/// Used primarily for parallel operations where some failures should not
/// prevent other operations from completing.
///
/// Example:
/// ```dart
/// final (result1, result2) = await (
///   attempt(() => someAsyncOperation()),
///   attempt(() => anotherAsyncOperation()),
/// ).wait;
///
/// if (result1.isSuccess) {
///   print('Got value: ${result1.value}');
/// } else {
///   print('Got failure: ${result1.failure}');
/// }
/// ```
class AsyncResult<T> {
  final T? data;
  final Failure? failure;

  /// Returns true if the operation succeeded.
  bool get isSuccess => failure == null;

  /// Returns true if the operation failed.
  bool get isFailure => failure != null;

  /// Gets the successful value. Throws if the result is a failure.
  T get value {
    if (data == null) {
      throw StateError('Cannot get value from a failed AsyncResult');
    }
    return data as T;
  }

  /// Creates a successful result.
  AsyncResult.success(this.data) : failure = null;

  /// Creates a failed result.
  AsyncResult.failure(this.failure) : data = null;
}

/// Attempts to execute an async operation and wraps the result in AsyncResult.
///
/// If the operation succeeds, returns AsyncResult.success with the value.
/// If the operation throws a Failure, returns AsyncResult.failure with the failure.
/// If the operation throws anything else, it will propagate the exception.
///
/// Example:
/// ```dart
/// final result = await attempt(() => repository.getData());
/// if (result.isSuccess) {
///   useData(result.value);
/// } else {
///   handleFailure(result.failure!);
/// }
/// ```
Future<AsyncResult<T>> attempt<T>(Future<T> Function() fn) async {
  try {
    final value = await fn();
    return AsyncResult.success(value);
  } on Failure catch (f) {
    return AsyncResult.failure(f);
  }
}
