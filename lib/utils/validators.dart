import 'constants.dart';

class SubscriptionLinkValidator {
  SubscriptionLinkValidator._();

  /// Accepts any link whose host is [AppConstants.allowedSubscriptionHost],
  /// regardless of scheme, subpath or query params.
  static bool isValid(String raw) {
    final input = raw.trim();
    if (input.isEmpty) return false;

    final uri = Uri.tryParse(input);
    if (uri == null || uri.host.isEmpty) return false;

    return uri.host.toLowerCase() == AppConstants.allowedSubscriptionHost;
  }
}
