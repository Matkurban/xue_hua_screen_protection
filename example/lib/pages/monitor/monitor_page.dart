import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_screen_protection/xue_hua_screen_protection.dart';

import '../../state/screen_protection_service.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class MonitorPage extends StatelessWidget {
  const MonitorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ScreenProtectionService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('能力与日志'),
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
          final caps = service.capabilities.value;
          final events = service.events.value;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              SectionCard(
                title: '当前平台能力矩阵',
                subtitle: caps == null
                    ? '正在检测当前操作系统能力...'
                    : '${caps.platform.toUpperCase()} · ${caps.osVersion}',
                child: caps == null
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _CapabilityRow(
                            label: '硬件防截屏',
                            supported: caps.supportsHardwareAntiScreenshot,
                          ),
                          const Divider(height: 16),
                          _CapabilityRow(
                            label: '硬件防录屏',
                            supported: caps.supportsHardwareAntiRecording,
                          ),
                          const Divider(height: 16),
                          _CapabilityRow(
                            label: '截屏事件检测',
                            supported: caps.supportsScreenshotDetection,
                          ),
                          const Divider(height: 16),
                          _CapabilityRow(
                            label: '录屏状态检测',
                            supported: caps.supportsRecordingDetection,
                          ),
                          const Divider(height: 16),
                          _CapabilityRow(
                            label: '原生切换遮罩',
                            supported: caps.supportsNativeAppSwitcherMask,
                          ),
                          const Divider(height: 16),
                          _CapabilityRow(
                            label: '原生毛玻璃模糊',
                            supported: caps.supportsNativeBlurEffect,
                          ),
                          if (caps.limitations.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    '平台说明',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 6),
                                  for (final note in caps.limitations)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        '• $note',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '实时安全事件日志 (${events.length})',
                subtitle: '订阅 onProtectionEvent，记录截屏、录屏、遮罩与快捷键拦截事件',
                trailing: TextButton.icon(
                  onPressed: events.isEmpty ? null : service.clearEvents,
                  icon: const Icon(Icons.clear_all_rounded, size: 18),
                  label: const Text('清空'),
                ),
                child: events.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.event_note_outlined,
                        title: '暂无安全事件',
                        subtitle: '可尝试触发 3 秒遮罩预览、切换应用窗口或截屏来查看实时事件流。',
                      )
                    : Column(
                        children: <Widget>[
                          for (var i = 0; i < events.length; i++) ...<Widget>[
                            if (i > 0) const Divider(height: 16),
                            _EventLogTile(event: events[i]),
                          ],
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

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({required this.label, required this.supported});

  final String label;
  final bool supported;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(child: Text(label)),
        StatusPill(
          label: supported ? '支持' : '不支持',
          icon: supported ? Icons.check_circle_outline : Icons.block_rounded,
          tone: supported ? StatusPillTone.positive : StatusPillTone.neutral,
        ),
      ],
    );
  }
}

class _EventLogTile extends StatelessWidget {
  const _EventLogTile({required this.event});

  final ScreenProtectionEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time =
        '${event.timestamp.hour.toString().padLeft(2, '0')}:'
        '${event.timestamp.minute.toString().padLeft(2, '0')}:'
        '${event.timestamp.second.toString().padLeft(2, '0')}';
    final metaText = event.metadata.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join(', ');

    final StatusPillTone tone;
    switch (event.type) {
      case ScreenProtectionEventType.screenshotTaken:
      case ScreenProtectionEventType.recordingStarted:
      case ScreenProtectionEventType.shortcutBlocked:
        tone = StatusPillTone.warning;
      case ScreenProtectionEventType.maskShown:
      case ScreenProtectionEventType.maskHidden:
      case ScreenProtectionEventType.recordingStopped:
        tone = StatusPillTone.positive;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StatusPill(label: event.type.name, tone: tone),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '$time · ${event.platform}',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (metaText.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  metaText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
