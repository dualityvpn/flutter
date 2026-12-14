import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:injectable/injectable.dart';

@singleton
class AppUser {
  ProfileEntity? profile;
  LimitsEntity? limits;
  ConfigRequestEntity? configRequestEntity;

  bool get isPremium => profile?.status.isPremium ?? false;
}
