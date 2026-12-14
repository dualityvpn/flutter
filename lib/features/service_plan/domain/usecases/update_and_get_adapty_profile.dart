import 'dart:io';

import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:injectable/injectable.dart';

@injectable
class UpdateAndGetAdaptyProfileUseCase implements UseCase<AdaptyProfile?, ProfileEntity?> {
  final AdaptyService _adaptyService;

  const UpdateAndGetAdaptyProfileUseCase(this._adaptyService);

  @override
  Future<AdaptyProfile?> call(ProfileEntity? profileEntity) async {
    final bool isAdaptyPlatform = Platform.isAndroid || Platform.isIOS;
    final String? userId = profileEntity?.userId;
    if (isAdaptyPlatform && (userId?.isNotEmpty ?? false)) {
      await _adaptyService.callIdentifyUser(userId!);

      return await _adaptyService.callGetProfile();
    }
    return null;
  }
}
