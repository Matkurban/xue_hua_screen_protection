import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_screen_protection/xue_hua_screen_protection.dart';

import '../../state/screen_protection_service.dart';
import '../../state/vault_file_item.dart';
import '../../state/vault_files_service.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class VaultFilePreviewPage extends StatefulWidget {
  const VaultFilePreviewPage({super.key, required this.fileId});

  final String fileId;

  @override
  State<VaultFilePreviewPage> createState() => _VaultFilePreviewPageState();
}

class _VaultFilePreviewPageState extends State<VaultFilePreviewPage> {
  late final TextEditingController _watermarkController;

  @override
  void initState() {
    super.initState();
    final protection = Wire.find<ScreenProtectionService>();
    _watermarkController = TextEditingController(
      text: protection.watermarkText.value,
    );
  }

  @override
  void dispose() {
    _watermarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final protection = Wire.find<ScreenProtectionService>();
    final vaultService = Wire.find<VaultFilesService>();

    return SignalBuilder(
      builder: (context) {
        final item = vaultService.findById(widget.fileId);
        final watermarkOn = protection.watermarkEnabled.value;
        final watermarkText = protection.watermarkText.value;
        final watermarkSubText = protection.watermarkSubText.value;

        return ScreenProtectionScope(
          enableSecureScreen: true,
          maskConfig: protection.maskConfig.value.copyWith(enabled: true),
          child: Scaffold(
            appBar: AppBar(
              title: Text(item?.name ?? '保密预览'),
              actions: <Widget>[
                if (item != null &&
                    (item.path != null || item.identifier != null))
                  IconButton(
                    tooltip: '使用系统默认应用打开',
                    onPressed: () => vaultService.openFile(item),
                    icon: const Icon(Icons.open_in_new_rounded),
                  ),
              ],
            ),
            body: item == null
                ? const EmptyStateView(
                    icon: Icons.find_in_page_outlined,
                    title: '文件不存在或已被移除',
                    subtitle: '请返回保密文件列表重新选择需要预览的文件。',
                  )
                : Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: SectionCard(
                          child: Column(
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const StatusPill(
                                    label: '防截屏已自动开启',
                                    icon: Icons.verified_user_rounded,
                                    tone: StatusPillTone.positive,
                                  ),
                                  const Spacer(),
                                  const Text('动态水印'),
                                  const SizedBox(width: 8),
                                  Switch(
                                    value: watermarkOn,
                                    onChanged: protection.setWatermarkEnabled,
                                  ),
                                ],
                              ),
                              if (watermarkOn) ...<Widget>[
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _watermarkController,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                    labelText: '水印文字',
                                    hintText: '输入自定义防拍水印文案',
                                  ),
                                  onChanged: (value) {
                                    protection.updateWatermarkText(
                                      value.trim().isEmpty
                                          ? '机密文档 · 严禁外传'
                                          : value,
                                      watermarkSubText,
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: watermarkOn
                                ? ScreenProtectionWatermark(
                                    text: watermarkText,
                                    subText: watermarkSubText,
                                    child: _VaultPreviewBody(
                                      item: item,
                                      onOpenSystem: () =>
                                          vaultService.openFile(item),
                                    ),
                                  )
                                : _VaultPreviewBody(
                                    item: item,
                                    onOpenSystem: () =>
                                        vaultService.openFile(item),
                                  ),
                          ),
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

class _VaultPreviewBody extends StatelessWidget {
  const _VaultPreviewBody({required this.item, required this.onOpenSystem});

  final VaultFileItem item;
  final VoidCallback onOpenSystem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (item.canPreviewImage) {
      return Container(
        width: double.infinity,
        color: colors.surfaceContainerLow,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: InteractiveViewer(
          child: Image.memory(item.bytes!, fit: BoxFit.contain),
        ),
      );
    }

    if (item.canPreviewText) {
      return Container(
        width: double.infinity,
        color: colors.surfaceContainerLow,
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Text(
            item.decodedText.isEmpty ? '(空文本文件)' : item.decodedText,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              height: 1.5,
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      color: colors.surfaceContainerLow,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SectionCard(
          title: item.name,
          subtitle: '该文件格式暂不支持内联渲染，可查看元信息或调用系统默认应用打开',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _FileMetaRow(label: '类型', value: item.typeLabel),
              const SizedBox(height: 8),
              _FileMetaRow(label: '大小', value: item.formattedSize),
              if (item.path != null) ...<Widget>[
                const SizedBox(height: 8),
                _FileMetaRow(label: '路径', value: item.path!),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenSystem,
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('使用系统默认应用打开'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FileMetaRow extends StatelessWidget {
  const _FileMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 48,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
