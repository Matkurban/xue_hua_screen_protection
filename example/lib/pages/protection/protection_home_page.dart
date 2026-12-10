import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import '../../state/screen_protection_service.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class ProtectionHomePage extends StatelessWidget {
  const ProtectionHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ScreenProtectionService>();
    final router = AdaptiveRouter.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('防护控制'),
        actions: <Widget>[
          IconButton(
            tooltip: '刷新状态',
            onPressed: service.refreshStatus,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SignalBuilder(
        builder: (context) {
          final status = service.status.value;
          final secureEnabled = service.secureScreenEnabled.value;
          final maskActive =
              status?.isAppSwitcherMaskEnabled ??
              service.maskConfig.value.enabled;
          final isRecording = status?.isScreenBeingRecorded ?? false;
          final isPreviewing = service.isPreviewingMask.value;
          final platform =
              status?.platform ??
              service.capabilities.value?.platform ??
              'unknown';
          final error = service.lastError.value;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              if (error != null) ...<Widget>[
                SectionCard(
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(error)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SectionCard(
                title: '当前防护状态',
                subtitle: '实时同步原生防截屏、录屏检测与后台隐私遮罩状态',
                trailing: StatusPill(
                  label: platform.toUpperCase(),
                  icon: Icons.devices_rounded,
                  tone: StatusPillTone.neutral,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    StatusPill(
                      label: secureEnabled ? '防截屏/录屏：已开启' : '防截屏/录屏：未开启',
                      icon: secureEnabled
                          ? Icons.verified_user_rounded
                          : Icons.shield_outlined,
                      tone: secureEnabled
                          ? StatusPillTone.positive
                          : StatusPillTone.neutral,
                    ),
                    StatusPill(
                      label: isRecording ? '录屏检测：正在录屏' : '录屏检测：安全',
                      icon: isRecording
                          ? Icons.videocam_rounded
                          : Icons.videocam_off_outlined,
                      tone: isRecording
                          ? StatusPillTone.warning
                          : StatusPillTone.positive,
                    ),
                    StatusPill(
                      label: maskActive ? '切换遮罩：已启用' : '切换遮罩：未启用',
                      icon: maskActive
                          ? Icons.blur_on_rounded
                          : Icons.blur_off_rounded,
                      tone: maskActive
                          ? StatusPillTone.positive
                          : StatusPillTone.neutral,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '快捷操作',
                subtitle: '一键控制硬件级安全屏幕或快速体验隐私遮罩',
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('硬件防截屏 / 防录屏'),
                      subtitle: const Text(
                        '启用系统级 FLAG_SECURE / sharingType / DisplayAffinity 保护',
                      ),
                      value: secureEnabled,
                      onChanged: (value) => service.toggleSecureScreen(value),
                    ),
                    const Divider(height: 20),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: isPreviewing
                                ? null
                                : service.previewMaskFor3Seconds,
                            icon: const Icon(Icons.visibility_off_rounded),
                            label: Text(
                              isPreviewing ? '遮罩预览中...' : '3 秒预览隐私遮罩',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                router.pushNamed('/protection/scope'),
                            icon: const Icon(Icons.lock_clock_rounded),
                            label: const Text('自动防护示例'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '详细配置与演示',
                subtitle: '宽屏下将在右侧第二栏展开详情页',
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: <Widget>[
                    _ProtectionRouteTile(
                      icon: Icons.blur_circular_rounded,
                      title: '应用切换与失焦遮罩',
                      subtitle: '配置模糊/纯色样式、模糊强度与失焦自动遮挡',
                      onTap: () => router.pushNamed('/protection/mask'),
                    ),
                    const Divider(height: 1, indent: 56),
                    _ProtectionRouteTile(
                      icon: Icons.public_rounded,
                      title: 'Web 端加固设置',
                      subtitle: '禁用右键菜单、打印/PDF 导出及截屏快捷键拦截',
                      onTap: () => router.pushNamed('/protection/web'),
                    ),
                    const Divider(height: 1, indent: 56),
                    _ProtectionRouteTile(
                      icon: Icons.verified_user_outlined,
                      title: '声明式自动防护页（Scope）',
                      subtitle: '进入页面自动开启防护与水印，离开或切换分支自动恢复',
                      onTap: () => router.pushNamed('/protection/scope'),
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

class _ProtectionRouteTile extends StatelessWidget {
  const _ProtectionRouteTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
