import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants.dart';

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  bool get onboardingPolicyAccepted =>
      _prefs.getBool(AppConstants.prefOnboardingPolicyAccepted) ?? false;

  Future<void> setOnboardingPolicyAccepted(bool value) =>
      _prefs.setBool(AppConstants.prefOnboardingPolicyAccepted, value);

  bool get onboardingCompleted =>
      _prefs.getBool(AppConstants.prefOnboardingCompleted) ?? false;

  Future<void> setOnboardingCompleted(bool value) =>
      _prefs.setBool(AppConstants.prefOnboardingCompleted, value);

  String? get subscriptionUrl =>
      _prefs.getString(AppConstants.prefSubscriptionUrl);

  Future<void> setSubscriptionUrl(String url) =>
      _prefs.setString(AppConstants.prefSubscriptionUrl, url);

  String? get selectedServerLink =>
      _prefs.getString(AppConstants.prefSelectedServerLink);

  Future<void> setSelectedServerLink(String link) =>
      _prefs.setString(AppConstants.prefSelectedServerLink, link);

  int get totalUploadBytes =>
      _prefs.getInt(AppConstants.prefTotalUploadBytes) ?? 0;

  int get totalDownloadBytes =>
      _prefs.getInt(AppConstants.prefTotalDownloadBytes) ?? 0;

  Future<void> addTraffic({required int uploadBytes, required int downloadBytes}) async {
    await _prefs.setInt(
      AppConstants.prefTotalUploadBytes,
      totalUploadBytes + uploadBytes,
    );
    await _prefs.setInt(
      AppConstants.prefTotalDownloadBytes,
      totalDownloadBytes + downloadBytes,
    );
  }

  DateTime? get subscriptionExpireAt {
    final millis = _prefs.getInt(AppConstants.prefSubscriptionExpireAt);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> setSubscriptionExpireAt(DateTime? value) async {
    if (value == null) {
      await _prefs.remove(AppConstants.prefSubscriptionExpireAt);
    } else {
      await _prefs.setInt(
        AppConstants.prefSubscriptionExpireAt,
        value.millisecondsSinceEpoch,
      );
    }
  }

  DateTime? get connectedSince {
    final millis = _prefs.getInt(AppConstants.prefConnectedSince);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> setConnectedSince(DateTime? value) async {
    if (value == null) {
      await _prefs.remove(AppConstants.prefConnectedSince);
    } else {
      await _prefs.setInt(
        AppConstants.prefConnectedSince,
        value.millisecondsSinceEpoch,
      );
    }
  }
}
