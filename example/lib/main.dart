import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import 'router/app_router.dart';
import 'state/screen_protection_service.dart';
import 'state/vault_files_service.dart';

void ensureAppServicesRegistered() {
  if (!Wire.isRegistered<ScreenProtectionService>()) {
    Wire.put<ScreenProtectionService>(ScreenProtectionService());
  }
  if (!Wire.isRegistered<VaultFilesService>()) {
    Wire.put<VaultFilesService>(VaultFilesService());
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ensureAppServicesRegistered();
  unawaited(Wire.find<ScreenProtectionService>().initialize());
  runApp(const ScreenProtectionDemoApp());
}

class ScreenProtectionDemoApp extends StatefulWidget {
  const ScreenProtectionDemoApp({super.key});

  @override
  State<ScreenProtectionDemoApp> createState() =>
      _ScreenProtectionDemoAppState();
}

class _ScreenProtectionDemoAppState extends State<ScreenProtectionDemoApp> {
  late final AdaptiveRouter _router;

  @override
  void initState() {
    super.initState();
    ensureAppServicesRegistered();
    unawaited(Wire.find<ScreenProtectionService>().initialize());
    _router = createAppRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'XueHua Screen Protection',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F4C81),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF38BDF8),
        brightness: Brightness.dark,
      ),
      routerConfig: _router,
    );
  }
}
