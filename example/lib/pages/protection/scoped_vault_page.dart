import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_screen_protection/xue_hua_screen_protection.dart';

import '../../state/screen_protection_service.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class ScopedVaultPage extends StatelessWidget {
  const ScopedVaultPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ScreenProtectionService>();

    return SignalBuilder(
      builder: (context) {
        final watermarkOn = service.watermarkEnabled.value;
        final text = service.watermarkText.value;
        final subText = service.watermarkSubText.value;

        return ScreenProtectionScope(
          enableSecureScreen: true,
          maskConfig: service.maskConfig.value.copyWith(enabled: true),
          watermarkText: watermarkOn ? text : null,
          watermarkSubText: watermarkOn ? subText : null,
          child: Scaffold(
            appBar: AppBar(title: const Text('自动防护示例（Scope）')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                const SectionCard(
                  title: '声明式生命周期防护已激活',
                  subtitle: '进入本页面自动开启防截屏、失焦遮罩与水印；返回或切换到其他 Tab 后自动恢复原有设置。',
                  trailing: StatusPill(
                    label: '自动防护中',
                    icon: Icons.verified_user_rounded,
                    tone: StatusPillTone.positive,
                  ),
                  child: Text(
                    'ScreenProtectionScope 会自动感知路由推入/弹出、分栏滑出和 Tab 分支切换，无需手动在 initState / dispose 中配对开关。',
                  ),
                ),
                const SizedBox(height: 12),
                const SectionCard(
                  title: '机密财务凭证示例',
                  subtitle: '以下为演示用敏感数据，当前区域受防截屏与动态水印双重保护',
                  child: Column(
                    children: <Widget>[
                      _SecretFieldRow(
                        label: '金库账户编号',
                        value: 'XH-TR-2026-8841-9024',
                      ),
                      Divider(height: 20),
                      _SecretFieldRow(
                        label: '一次性授权密钥',
                        value: 'K9F2-7Q8M-X4P1-V6W3',
                      ),
                      Divider(height: 20),
                      _SecretFieldRow(
                        label: '托管清算额度',
                        value: '¥ 12,850,000.00',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SecretFieldRow extends StatelessWidget {
  const _SecretFieldRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }
}
