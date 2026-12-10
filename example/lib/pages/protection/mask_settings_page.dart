import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_screen_protection/xue_hua_screen_protection.dart';

import '../../state/screen_protection_service.dart';
import '../widgets/section_card.dart';

class MaskSettingsPage extends StatelessWidget {
  const MaskSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ScreenProtectionService>();

    return Scaffold(
      appBar: AppBar(title: const Text('应用切换与失焦遮罩')),
      body: SignalBuilder(
        builder: (context) {
          final config = service.maskConfig.value;
          final isPreviewing = service.isPreviewingMask.value;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              SectionCard(
                title: '基础开关',
                subtitle: '控制应用进入多任务切换器或失去窗口焦点时是否自动遮挡画面',
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('启用切换遮罩'),
                      subtitle: const Text('应用切至后台时自动展示原生隐私遮罩'),
                      value: config.enabled,
                      onChanged: (value) {
                        service.updateMaskConfig(
                          config.copyWith(
                            enabled: value,
                            style:
                                value &&
                                    config.style ==
                                        ScreenProtectionMaskStyle.none
                                ? ScreenProtectionMaskStyle.blur
                                : config.style,
                          ),
                        );
                      },
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('窗口失焦立即触发'),
                      subtitle: const Text('桌面端切换窗口或移动端拉下控制中心时立即遮挡'),
                      value: config.protectOnWindowBlur,
                      onChanged: config.enabled
                          ? (value) {
                              service.updateMaskConfig(
                                config.copyWith(protectOnWindowBlur: value),
                              );
                            }
                          : null,
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('显示安全锁图标'),
                      value: config.showLockIcon,
                      onChanged: config.enabled
                          ? (value) {
                              service.updateMaskConfig(
                                config.copyWith(showLockIcon: value),
                              );
                            }
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '遮罩样式与模糊强度',
                subtitle: '选择毛玻璃模糊或纯色遮罩',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SegmentedButton<ScreenProtectionMaskStyle>(
                      segments:
                          const <ButtonSegment<ScreenProtectionMaskStyle>>[
                            ButtonSegment<ScreenProtectionMaskStyle>(
                              value: ScreenProtectionMaskStyle.blur,
                              icon: Icon(Icons.blur_on_rounded),
                              label: Text('模糊'),
                            ),
                            ButtonSegment<ScreenProtectionMaskStyle>(
                              value: ScreenProtectionMaskStyle.solidColor,
                              icon: Icon(Icons.format_color_fill_rounded),
                              label: Text('纯色'),
                            ),
                          ],
                      selected: <ScreenProtectionMaskStyle>{
                        config.style == ScreenProtectionMaskStyle.solidColor
                            ? ScreenProtectionMaskStyle.solidColor
                            : ScreenProtectionMaskStyle.blur,
                      },
                      onSelectionChanged: config.enabled
                          ? (selection) {
                              service.updateMaskConfig(
                                config.copyWith(style: selection.first),
                              );
                            }
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text('模糊强度 (blurSigma)'),
                        Text(
                          config.blurSigma.toStringAsFixed(0),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                    Slider(
                      value: config.blurSigma.clamp(4.0, 40.0),
                      min: 4.0,
                      max: 40.0,
                      divisions: 18,
                      label: config.blurSigma.toStringAsFixed(0),
                      onChanged:
                          config.enabled &&
                              config.style == ScreenProtectionMaskStyle.blur
                          ? (value) {
                              service.updateMaskConfig(
                                config.copyWith(blurSigma: value),
                              );
                            }
                          : null,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: isPreviewing
                            ? null
                            : service.previewMaskFor3Seconds,
                        icon: const Icon(Icons.preview_rounded),
                        label: Text(
                          isPreviewing ? '正在预览（3 秒后自动恢复）' : '立即预览 3 秒',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
