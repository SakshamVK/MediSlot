import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app must still start if notification setup fails on some device.
  try {
    await NotificationService.instance.initialize(
      onNotificationTap: (_) => appRouter.go('/appointments'),
    );
  } catch (error) {
    debugPrint('Notification setup failed: $error');
  }

  runApp(const ProviderScope(child: MediSlotApp()));
}

class MediSlotApp extends StatelessWidget {
  const MediSlotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MediSlot',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
