import 'package:duality/core/enums/code_refusal.dart';
import 'package:duality/generated/l10n.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

abstract class Failure extends Equatable implements Exception {
  const Failure();

  @override
  List<Object?> get props => [];

  String getMessage(BuildContext context);
}

class NoInternetFailure extends Failure {
  const NoInternetFailure();

  @override
  String getMessage(BuildContext context) => S.of(context).networkErrorNoInternet;
}

class MessageFailure extends Failure {
  final String? message;
  const MessageFailure(this.message);

  @override
  String getMessage(BuildContext context) => message ?? S.of(context).networkErrorUnknown;
}

class PolicyNotAcceptedFailure extends Failure {
  const PolicyNotAcceptedFailure();

  @override
  String getMessage(BuildContext context) => S.of(context).errorsNoVpnPrivacyPolicy;
}

class UnauthorizedServerFailure extends Failure {
  @override
  String getMessage(BuildContext context) => S.of(context).networkErrorUnauthorized;
}

class UnknownFailure extends Failure {
  final StackTrace? stackTrace;
  final Object? error;

  const UnknownFailure({
    this.error,
    this.stackTrace,
  });

  @override
  List<Object?> get props => [
    error,
    stackTrace,
  ];

  @override
  String getMessage(BuildContext context) => S.current.networkErrorUnknown;
}

class EmptyServerListFailure extends Failure {
  const EmptyServerListFailure();

  @override
  String getMessage(BuildContext context) => S.of(context).errorsEmptyServerList;
}

class TrafficNotAvailableFailure extends Failure {
  const TrafficNotAvailableFailure();

  @override
  String getMessage(BuildContext context) => S.of(context).errorsTrafficNotAvailable;
}

class NoVpnPrivacyPolicyFailure extends Failure {
  const NoVpnPrivacyPolicyFailure();

  @override
  String getMessage(BuildContext context) => S.of(context).errorsNoVpnPrivacyPolicy;
}

/// The VPN configuration could not be fetched and the backend did not refuse it: no connection,
/// or an answer without the backend's error body (a gateway or proxy page). [cause] is what the
/// screen shows.
class ConfigUnreachableFailure extends Failure {
  final Failure cause;

  const ConfigUnreachableFailure(this.cause);

  @override
  List<Object?> get props => [cause];

  @override
  String getMessage(BuildContext context) => cause.getMessage(context);
}

/// HTTP 429: too many attempts in the backend's window.
class TooManyAttemptsFailure extends Failure {
  const TooManyAttemptsFailure();

  @override
  String getMessage(BuildContext context) => S.of(context).codeErrorTooManyAttempts;
}

/// A typed code the backend refused (a voucher key, a referral or a promo code).
class CodeRefusedFailure extends Failure {
  final CodeRefusal refusal;

  const CodeRefusedFailure(this.refusal);

  @override
  List<Object?> get props => [refusal];

  @override
  String getMessage(BuildContext context) => switch (refusal) {
    CodeRefusal.notFound => S.of(context).codeErrorNotFound,
    CodeRefusal.alreadyRedeemed => S.of(context).codeErrorAlreadyRedeemed,
    CodeRefusal.unavailable => S.of(context).codeErrorUnavailable,
    CodeRefusal.activeSubscription => S.of(context).codeErrorActiveSubscription,
    CodeRefusal.ownCode => S.of(context).codeErrorOwnCode,
    CodeRefusal.expired => S.of(context).codeErrorExpired,
    CodeRefusal.alreadyUsed => S.of(context).codeErrorAlreadyUsed,
    CodeRefusal.unlimitedTraffic => S.of(context).codeErrorUnlimitedTraffic,
  };
}
