class AppConstants {
  AppConstants._();

  static const String appName = 'Колпак VPN';

  /// Only links whose host matches this are accepted as subscription links,
  /// anywhere a link can be entered (onboarding, drawer, QR scan).
  static const String allowedSubscriptionHost = 'sub.colpak-safe.ru';

  static const String telegramBotUrl = 'https://t.me/ColpakVPN_bot';

  static const String invalidLinkMessage = 'Ссылка не колпак впн';

  // SharedPreferences keys
  static const String prefOnboardingPolicyAccepted =
      'onboarding_policy_accepted';
  static const String prefOnboardingCompleted = 'onboarding_completed';
  static const String prefSubscriptionUrl = 'subscription_url';
  static const String prefSelectedServerLink = 'selected_server_link';
  static const String prefTotalUploadBytes = 'total_upload_bytes';
  static const String prefTotalDownloadBytes = 'total_download_bytes';
  static const String prefConnectedSince = 'connected_since_millis';
  static const String prefSubscriptionExpireAt = 'subscription_expire_at_millis';

  static const List<String> reminderMessages = [
    'Понимаю что вы хотите защиту. Но и передышку бы надо 😘',
    'Мы любим когда вы под защитой 🥰, но не забывайте возвращаться в реальный мир 🫡',
    'Колпак надет уже давно... может снимем на минутку? 😄',
    '5+ часов под защитой — вы наш любимый пользователь! Но отдохните немного 💜',
    'Вы серьёзно? Уже столько часов? Уважаю 😎 Но всё же — передышка не помешает',
  ];
}
