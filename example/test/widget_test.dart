import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_screen_protection/xue_hua_screen_protection.dart';
import 'package:xue_hua_screen_protection_example/main.dart';

class _MockScreenProtectionBackend implements ScreenProtectionBackend {
  final StreamController<ScreenProtectionEvent> _controller =
      StreamController<ScreenProtectionEvent>.broadcast();

  bool _secureEnabled = false;
  bool _maskVisible = false;
  ScreenProtectionMaskConfig _maskConfig =
      const ScreenProtectionMaskConfig.disabled();

  @override
  Future<bool> setSecureScreen(bool enabled) async {
    _secureEnabled = enabled;
    return true;
  }

  @override
  Future<bool> isSecureScreenEnabled() async => _secureEnabled;

  @override
  Future<bool> configureAppSwitcherProtection(
    ScreenProtectionMaskConfig config,
  ) async {
    _maskConfig = config;
    return true;
  }

  @override
  Future<bool> configureWebProtection(WebProtectionConfig config) async =>
      false;

  @override
  Future<bool> isScreenBeingRecorded() async => false;

  @override
  Future<ScreenProtectionStatus> getProtectionStatus() async {
    return ScreenProtectionStatus(
      isSecureScreenEnabled: _secureEnabled,
      isAppSwitcherMaskEnabled:
          _maskConfig.enabled &&
          _maskConfig.style != ScreenProtectionMaskStyle.none,
      isScreenBeingRecorded: false,
      isMaskCurrentlyVisible: _maskVisible,
      platform: 'test',
    );
  }

  @override
  Future<ScreenProtectionCapabilities> getCapabilities() async {
    return const ScreenProtectionCapabilities(
      platform: 'test',
      osVersion: 'TestOS 1.0',
      supportsHardwareAntiScreenshot: true,
      supportsHardwareAntiRecording: true,
      supportsScreenshotDetection: true,
      supportsRecordingDetection: true,
      supportsNativeAppSwitcherMask: true,
      supportsNativeBlurEffect: true,
    );
  }

  @override
  Future<bool> showPrivacyMask() async {
    _maskVisible = true;
    return true;
  }

  @override
  Future<bool> hidePrivacyMask() async {
    _maskVisible = false;
    return true;
  }

  @override
  Stream<ScreenProtectionEvent> get onProtectionEvent => _controller.stream;

  void dispose() {
    _controller.close();
  }
}

void main() {
  late _MockScreenProtectionBackend backend;

  setUp(() async {
    await Wire.resetAsync(clearPermanent: true);
    backend = _MockScreenProtectionBackend();
    XueHuaScreenProtection.setBackendForTesting(backend);
  });

  tearDown(() async {
    await Wire.resetAsync(clearPermanent: true);
    XueHuaScreenProtection.resetBackendForTesting();
    backend.dispose();
  });

  testWidgets(
    'ScreenProtectionDemoApp renders 3 tabs, toggles secure screen, and navigates',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ScreenProtectionDemoApp());
      await tester.pumpAndSettle();

      // Verify 3 tabs are rendered.
      expect(find.text('防护控制'), findsWidgets);
      expect(find.text('保密文件'), findsWidgets);
      expect(find.text('能力与日志'), findsWidgets);

      // Toggle hardware anti-screenshot / recording switch.
      final secureSwitch = find.byType(SwitchListTile).first;
      await tester.tap(secureSwitch);
      await tester.pumpAndSettle();
      expect(await backend.isSecureScreenEnabled(), isTrue);

      // Navigate to mask settings sub-page.
      await tester.tap(find.text('应用切换与失焦遮罩'));
      await tester.pumpAndSettle();
      expect(find.text('遮罩样式与模糊强度'), findsOneWidget);

      // Switch to Vault tab.
      await tester.tap(find.text('保密文件').first);
      await tester.pumpAndSettle();
      expect(find.text('导入本地文件进行防拍预览'), findsOneWidget);

      // Switch to Monitor tab.
      await tester.tap(find.text('能力与日志').first);
      await tester.pumpAndSettle();
      expect(find.text('当前平台能力矩阵'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
