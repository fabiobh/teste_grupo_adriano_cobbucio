import '../repositories/preferences_repository.dart';

class ToggleBalanceVisibilityUseCase {
  const ToggleBalanceVisibilityUseCase(this._preferencesRepository);

  final PreferencesRepository _preferencesRepository;

  Future<bool> isHidden() => _preferencesRepository.isBalanceHidden();

  Future<bool> setHidden(bool hidden) async {
    await _preferencesRepository.setBalanceHidden(hidden);
    return hidden;
  }
}
