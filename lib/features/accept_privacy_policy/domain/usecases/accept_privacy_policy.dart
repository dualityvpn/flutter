import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/accept_privacy_policy/domain/repositories/accept_privacy_policy_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class AcceptPrivacyPolicyUseCase implements UseCase<bool, Null> {
  final AcceptPrivacyPolicyRepository _acceptPrivacyPolicyRepository;

  const AcceptPrivacyPolicyUseCase(this._acceptPrivacyPolicyRepository);

  @override
  Future<bool> call(Null params) async {
    final either = await _acceptPrivacyPolicyRepository.acceptPrivacyPolicy();
    return either.fold(
      (failure) => throw failure,
      (result) => result,
    );
  }
}
