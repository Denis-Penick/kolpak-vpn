import 'package:flutter/material.dart';

import 'app.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.create();
  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(
    KolpakApp(storage: storage, notificationService: notificationService),
  );
}
