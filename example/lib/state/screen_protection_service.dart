import 'dart:async';

import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_screen_protection/xue_hua_screen_protection.dart';

class ScreenProtectionService extends WireService {
  ScreenProtectionService({XueHuaScreenProtection? plugin})
    : _plugin = plugin ?? XueHuaScreenProtection.instance;

  final XueHuaScreenProtection _plugin;
  Timer? _previewTimer;

  late final FlutterSignal<ScreenProtectionStatus?> status;
  late final FlutterSignal<ScreenProtectionCapabilities?> capabilities;
  late final FlutterSignal<bool> secureScreenEnabled;
  late final FlutterSignal<ScreenProtectionMaskConfig> maskConfig;
  late final FlutterSignal<WebProtectionConfig> webConfig;
  late final FlutterSignal<bool> watermarkEnabled;
  late final FlutterSignal<String> watermarkText;
  late final FlutterSignal<String> watermarkSubText;
  late final ListSignal<ScreenProtectionEvent> events;
  late final FlutterSignal<bool> isPreviewingMask;
  late final FlutterSignal<String?> lastError;

  @override
  void onInit() {
    super.onInit();
    status = createSignal<ScreenProtectionStatus?>(null);
    capabilities = createSignal<ScreenProtectionCapabilities?>(null);
    secureScreenEnabled = createSignal<bool>(false);
    maskConfig = createSignal<ScreenProtectionMaskConfig>(
      const ScreenProtectionMaskConfig(
        enabled: true,
        style: ScreenProtectionMaskStyle.blur,
        blurSigma: 20.0,
        title: '隐私内容已保护',
        subtitle: '应用已切换至后台或失去焦点，敏感信息已自动遮挡。',
        showLockIcon: true,
        protectOnWindowBlur: true,
      ),
    );
    webConfig = createSignal<WebProtectionConfig>(const WebProtectionConfig());
    watermarkEnabled = createSignal<bool>(true);
    watermarkText = createSignal<String>('机密文档 · 严禁截屏外传');
    watermarkSubText = createSignal<String>('XueHua Vault · 内部预览');
    events = createListSignal<ScreenProtectionEvent>(<ScreenProtectionEvent>[]);
    isPreviewingMask = createSignal<bool>(false);
    lastError = createSignal<String?>(null);

    final sub = _plugin.onProtectionEvent.listen(_onProtectionEvent);
    autoDispose(() {
      _previewTimer?.cancel();
      sub.cancel();
    });
  }

  void _onProtectionEvent(ScreenProtectionEvent event) {
    final updated = <ScreenProtectionEvent>[event, ...events.value];
    if (updated.length > 50) {
      updated.removeRange(50, updated.length);
    }
    events.value = updated;
    unawaited(refreshStatus());
  }

  Future<void> initialize() async {
    try {
      final caps = await _plugin.getCapabilities();
      capabilities.value = caps;
      await _plugin.configureAppSwitcherProtection(maskConfig.value);
      await _plugin.configureWebProtection(webConfig.value);
      await refreshStatus();
      lastError.value = null;
    } catch (error) {
      lastError.value = '初始化防护状态失败：$error';
    }
  }

  Future<void> refreshStatus() async {
    try {
      final snapshot = await _plugin.getProtectionStatus();
      status.value = snapshot;
      secureScreenEnabled.value = snapshot.isSecureScreenEnabled;
    } catch (_) {
      // Ignore transient status refresh errors in headless/test runs.
    }
  }

  Future<void> toggleSecureScreen(bool enabled) async {
    try {
      final ok = await _plugin.setSecureScreen(enabled);
      if (ok) {
        secureScreenEnabled.value = enabled;
      }
      await refreshStatus();
      lastError.value = null;
    } catch (error) {
      lastError.value = '切换防截屏/录屏失败：$error';
    }
  }

  Future<void> updateMaskConfig(ScreenProtectionMaskConfig config) async {
    maskConfig.value = config;
    try {
      await _plugin.configureAppSwitcherProtection(config);
      await refreshStatus();
      lastError.value = null;
    } catch (error) {
      lastError.value = '更新遮罩配置失败：$error';
    }
  }

  Future<void> updateWebConfig(WebProtectionConfig config) async {
    webConfig.value = config;
    try {
      await _plugin.configureWebProtection(config);
      lastError.value = null;
    } catch (error) {
      lastError.value = '更新 Web 加固配置失败：$error';
    }
  }

  Future<void> previewMaskFor3Seconds() async {
    _previewTimer?.cancel();
    isPreviewingMask.value = true;
    try {
      await _plugin.showPrivacyMask();
      await refreshStatus();
      _previewTimer = Timer(const Duration(seconds: 3), () {
        unawaited(_finishMaskPreview());
      });
    } catch (error) {
      isPreviewingMask.value = false;
      lastError.value = '预览遮罩失败：$error';
    }
  }

  Future<void> _finishMaskPreview() async {
    try {
      await _plugin.hidePrivacyMask();
      await refreshStatus();
    } catch (_) {
      // Ignore cleanup errors when engine detaches during preview.
    } finally {
      isPreviewingMask.value = false;
    }
  }

  void setWatermarkEnabled(bool enabled) {
    watermarkEnabled.value = enabled;
  }

  void updateWatermarkText(String text, String subText) {
    watermarkText.value = text;
    watermarkSubText.value = subText;
  }

  void clearEvents() {
    events.value = <ScreenProtectionEvent>[];
  }
}
