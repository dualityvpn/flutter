import 'package:duality/core/services/location/data/datasources/remote/touch_remote_datasource.dart';
import 'package:duality/core/services/location/data/models/touch_info.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/location/touch_service_impl.dart';

abstract interface class TouchService {
  /// Asks the backend's touch endpoint where the device is. A failed request keeps the country
  /// of the last successful one.
  Future<void> init();

  /// Upper-case two-letter ISO code of the device's country, or `null` when it is unknown: the
  /// touch request has not succeeded yet, or the backend answered without a country or `UNKNOWN`.
  String? get countryCode;
}
