/// Contract for persisted user preferences (balance visibility and theme).
abstract interface class PreferencesRepository {
  Future<bool> isBalanceHidden();
  Future<void> setBalanceHidden(bool hidden);

  Future<String?> getThemeModeName();
  Future<void> setThemeModeName(String modeName);
}
