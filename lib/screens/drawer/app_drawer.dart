import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/storage_service.dart';
import '../../services/subscription_service.dart';
import '../../services/vpn_connection_service_base.dart';
import '../../theme/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/format_utils.dart';
import '../../utils/validators.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  late final TextEditingController _urlController;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: context.read<StorageService>().subscriptionUrl ?? '',
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final link = _urlController.text.trim();
    if (!SubscriptionLinkValidator.isValid(link)) {
      setState(() => _errorText = AppConstants.invalidLinkMessage);
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    try {
      await context
          .read<VpnConnectionServiceBase>()
          .saveSubscriptionUrlAndRefresh(link);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ссылка подписки сохранена')),
      );
    } on SubscriptionFetchException catch (e) {
      setState(() => _errorText = e.message);
    } catch (_) {
      setState(() => _errorText = 'Не удалось загрузить список серверов');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vpnService = context.watch<VpnConnectionServiceBase>();

    return Drawer(
      backgroundColor: AppColors.cardBackground,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              AppConstants.appName,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),

            const _SectionTitle('Ссылка подписки'),
            const SizedBox(height: 10),
            TextField(
              controller: _urlController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Вставьте ссылку от колпак',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Сохранить'),
              ),
            ),

            const SizedBox(height: 28),
            const _SectionTitle('Трафик'),
            const SizedBox(height: 10),
            _StatsCard(
              rows: [
                _StatRow(
                  'Скорость отдачи',
                  FormatUtils.bytesPerSecond(vpnService.status.uploadSpeed),
                ),
                _StatRow(
                  'Скорость приёма',
                  FormatUtils.bytesPerSecond(vpnService.status.downloadSpeed),
                ),
                _StatRow(
                  'Всего отправлено',
                  FormatUtils.bytes(vpnService.totalUploadBytes),
                ),
                _StatRow(
                  'Всего получено',
                  FormatUtils.bytes(vpnService.totalDownloadBytes),
                ),
              ],
            ),

            const SizedBox(height: 28),
            const _SectionTitle('О приложении'),
            const SizedBox(height: 10),
            const _StatsCard(
              rows: [
                _StatRow('Приложение', AppConstants.appName),
                _StatRow('Версия', '1.0.0'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _StatRow {
  const _StatRow(this.label, this.value);
  final String label;
  final String value;
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.rows});
  final List<_StatRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundTop,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: rows
            .map(
              (row) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      row.label,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      row.value,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
