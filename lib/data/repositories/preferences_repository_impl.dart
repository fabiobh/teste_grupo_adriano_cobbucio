import '../../domain/repositories/preferences_repository.dart';
import '../datasources/local/preferences_local_datasource.dart';

class PreferencesRepositoryImpl implements PreferencesRepository {
  const PreferencesRepositoryImpl(this._localDataSource);

  final PreferencesLocalDataSource _localDataSource;

  @override
  Future<bool> isBalanceHidden() => _localDataSource.isBalanceHidden();

  @override
  Future<void> setBalanceHidden(bool hidden) =>
      _localDataSource.setBalanceHidden(hidden);

  @override
  Future<String?> getThemeModeName() => _localDataSource.getThemeModeName();

  @override
  Future<void> setThemeModeName(String modeName) =>
      _localDataSource.setThemeModeName(modeName);
}
