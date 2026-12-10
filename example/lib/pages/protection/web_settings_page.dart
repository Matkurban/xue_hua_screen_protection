import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';

import '../../state/screen_protection_service.dart';
import '../widgets/section_card.dart';

class WebSettingsPage extends StatelessWidget {
  const WebSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ScreenProtectionService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Web 端加固设置')),
      body: SignalBuilder(
        builder: (context) {
          final config = service.webConfig.value;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              SectionCard(
                title: '浏览器安全加固策略',
                subtitle: '仅在 Web 平台生效，原生平台调用时自动安全忽略',
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('禁用右键菜单'),
                      subtitle: const Text(
                        '拦截 contextmenu 事件并上报 shortcutBlocked',
                      ),
                      value: config.disableContextMenu,
                      onChanged: (value) {
                        service.updateWebConfig(
                          config.copyWith(disableContextMenu: value),
                        );
                      },
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('禁用打印与导出 PDF'),
                      subtitle: const Text('注入 @media print 隐藏规则防止浏览器打印页面'),
                      value: config.disablePrint,
                      onChanged: (value) {
                        service.updateWebConfig(
                          config.copyWith(disablePrint: value),
                        );
                      },
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('拦截截图与打印快捷键'),
                      subtitle: const Text(
                        '拦截 PrintScreen、Cmd/Ctrl+P、Cmd/Ctrl+S 与 DevTools 快捷键',
                      ),
                      value: config.interceptCaptureShortcuts,
                      onChanged: (value) {
                        service.updateWebConfig(
                          config.copyWith(interceptCaptureShortcuts: value),
                        );
                      },
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('禁止拖拽与文本选择'),
                      subtitle: const Text(
                        '通过 CSS user-select 与 dragstart 防止直接复制',
                      ),
                      value: config.disableDragAndSelect,
                      onChanged: (value) {
                        service.updateWebConfig(
                          config.copyWith(disableDragAndSelect: value),
                        );
                      },
                    ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('切标签页或失焦时自动模糊'),
                      subtitle: const Text(
                        '监听 visibilitychange 与 window blur 自动盖上遮罩',
                      ),
                      value: config.blurOnVisibilityChange,
                      onChanged: (value) {
                        service.updateWebConfig(
                          config.copyWith(blurOnVisibilityChange: value),
                        );
                      },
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
