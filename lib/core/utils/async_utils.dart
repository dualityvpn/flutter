import 'dart:async';

import 'package:duality/core/exceptions/vpn_exceptions.dart';

/// Races multiple async tasks and completes when the first task finishes.
///
/// All tasks are started concurrently. When one task completes (either
/// successfully or with an error), that result is returned and other tasks
/// continue running in the background (Dart doesn't support task cancellation).
///
/// If the first completing task throws an error, that error is propagated.
Future<void> waitUntilOneOfTasksFinished({
  required Future<void> Function() task1,
  required Future<void> Function() task2,
  required Future<void> Function() task3,
}) async {
  // Start all tasks concurrently
  final futures = <Future<void>>[
    task1(),
    task2(),
    task3(),
  ];

  // Wait for the first task to complete (success or failure)
  await Future.any(futures);
}

/// Races two tasks with a timeout, completing when the first finishes.
///
/// This is a convenience wrapper around [waitUntilOneOfTasksFinished] that
/// automatically adds a timeout task as the third racing task.
///
/// If the timeout expires before either task completes, throws a
/// [ConnectionTimeoutException].
///
/// Example:
/// ```dart
/// await waitUntilOneOfTasksFinishedWithTimer(
///   timeout: const Duration(seconds: 30),
///   task1: () async {
///     await connectToVPN();
///     await validateConnection();
///   },
///   task2: () async {
///     await monitorAppState();
///   },
/// );
/// ```
Future<void> waitUntilOneOfTasksFinishedWithTimer({
  required Duration timeout,
  required Future<void> Function() task1,
  required Future<void> Function() task2,
}) async {
  await waitUntilOneOfTasksFinished(
    task1: task1,
    task2: task2,
    task3: () async {
      await Future.delayed(timeout);
      throw ConnectionTimeoutException(
        'Operation timed out',
        timeout,
      );
    },
  );
}
