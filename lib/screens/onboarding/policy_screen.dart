import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/storage_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/page_transitions.dart';
import '../../widgets/gradient_background.dart';
import 'legal_document_screen.dart';

class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key, required this.onAccepted});

  final VoidCallback onAccepted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          const SizedBox(height: 48),
          Expanded(
            child: GradientBackground(
              child: SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegalTitle(
                        text: 'Политика конфиденциальности',
                        onTap: () => Navigator.of(context).push(
                          appPageRoute(
                            const LegalDocumentScreen(
                              title: 'Политика конфиденциальности',
                              assetPath: 'assets/legal/privacy_policy.txt',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      _LegalTitle(
                        text: 'Пользовательское соглашение',
                        onTap: () => Navigator.of(context).push(
                          appPageRoute(
                            const LegalDocumentScreen(
                              title: 'Пользовательское соглашение',
                              assetPath: 'assets/legal/terms.txt',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 48),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () async {
                            final storage = context.read<StorageService>();
                            await storage.setOnboardingPolicyAccepted(true);
                            onAccepted();
                          },
                          child: const Text('Принимаю'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Далее использования вы соглашаетесь что прочитали '
                        'пользовательское соглашение и политику конфиденциальности.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _LegalTitle extends StatelessWidget {
  const _LegalTitle({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.accent,
          ),
        ),
      ),
    );
  }
}
