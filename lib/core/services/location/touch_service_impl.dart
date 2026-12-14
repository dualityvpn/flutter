part of 'package:duality/core/services/location/touch_service.dart';

@LazySingleton(as: TouchService)
class TouchServiceImpl implements TouchService {
  final TouchRemoteDatasource _touchRemoteDatasource;
  final LoggerService _loggerService;

  TouchServiceImpl(
    this._touchRemoteDatasource,
    this._loggerService,
  );

  static final RegExp _isoCountryCode = RegExp(r'^[A-Za-z]{2}$');

  String? _countryCode;

  @override
  String? get countryCode => _countryCode;

  @override
  Future<void> init() async {
    try {
      final TouchInfo? locationInfo = (await _touchRemoteDatasource.getTouchInfo()).locationInfo;
      _countryCode = _countryCodeOf(locationInfo);
    } catch (e, s) {
      _loggerService.handle(
        e,
        stackTrace: s,
      );
    }
  }

  /// The country of a touch response, or `null` for `UNKNOWN`, an empty code, or anything else
  /// that is not a two-letter ISO code.
  static String? _countryCodeOf(TouchInfo? locationInfo) {
    final String? code = locationInfo?.countryCode;
    if (code == null || !_isoCountryCode.hasMatch(code)) {
      return null;
    }
    return code.toUpperCase();
  }
}
