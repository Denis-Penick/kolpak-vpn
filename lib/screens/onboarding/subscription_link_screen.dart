import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/storage_service.dart';
import '../../services/subscription_service.dart';
import '../../services/vpn_connection_service_base.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/page_transitions.dart';
import '../../utils/validators.dart';
import '../../widgets/gradient_background.dart';
import '../qr/qr_scanner_screen.dart';

class SubscriptionLinkScreen extends StatefulWidget {
  const SubscriptionLinkScreen({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<SubscriptionLinkScreen> createState() =>
      _SubscriptionLinkScreenState();
}

class _SubscriptionLinkScreenState extends State<SubscriptionLinkScreen> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(String rawLink) async {
    final link = rawLink.trim();

    if (!SubscriptionLinkValidator.isValid(link)) {
      setState(() => _errorText = AppConstants.invalidLinkMessage);
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    try {
      final vpnService = context.read<VpnConnectionServiceBase>();
      final storage = context.read<StorageService>();

      await vpnService.saveSubscriptionUrlAndRefresh(link);
      await storage.setOnboardingCompleted(true);

      if (!mounted) return;
      widget.onCompleted();
    } on SubscriptionFetchException catch (e) {
      setState(() => _errorText = e.message);
    } catch (_) {
      setState(() => _errorText = 'Не удалось загрузить список серверов');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) return;
    _controller.text = text;
    setState(() => _errorText = null);
  }

  Future<void> _scanQrCode() async {
    final result = await Navigator.of(
      context,
    ).push<String>(appPageRoute(const QrScannerScreen()));
    if (result == null || result.isEmpty) return;
    _controller.text = result;
    setState(() => _errorText = null);
  }

  Future<void> _openTelegramBot() async {
    final uri = Uri.parse(AppConstants.telegramBotUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Последний шаг перед использованием',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _controller,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Вставьте ссылку от колпак',
                    errorText: _errorText,
                  ),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _openTelegramBot,
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                      children: [
                        TextSpan(text: 'Нету? '),
                        TextSpan(
                          text: 'получить',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSubmitting ? null : _pasteFromClipboard,
                        child: const Text('из буфера'),
                      ),
                    ),
                    // No camera-based QR flow on desktop — mobile_scanner has
                    // no Windows backend, and "из буфера" covers the same
                    // need there.
                    if (!Platform.isWindows) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSubmitting ? null : _scanQrCode,
                          child: const Text('QR код'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => _submit(_controller.text),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Продолжить'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
