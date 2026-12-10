import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import '../../state/vault_file_item.dart';
import '../../state/vault_files_service.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/section_card.dart';
import '../widgets/status_pill.dart';

class VaultFilesPage extends StatelessWidget {
  const VaultFilesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vaultService = Wire.find<VaultFilesService>();
    final router = AdaptiveRouter.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('保密文件')),
      body: SignalBuilder(
        builder: (context) {
          final items = vaultService.files.value;
          final selectedId = vaultService.selectedFileId.value;
          final isBusy = vaultService.isBusy.value;
          final error = vaultService.lastError.value;

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SectionCard(
                  title: '导入本地文件进行防拍预览',
                  subtitle: '通过 xue_hua_file_operations 选择文件，在受防截屏与水印保护的视图中预览',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: isBusy
                            ? null
                            : () async {
                                final item = await vaultService
                                    .pickSingleFile();
                                if (item != null && context.mounted) {
                                  router.pushNamed('/vault/${item.id}');
                                }
                              },
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('选择任意文件'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: isBusy
                            ? null
                            : () async {
                                final picked = await vaultService.pickImages();
                                if (picked.isNotEmpty && context.mounted) {
                                  router.pushNamed('/vault/${picked.first.id}');
                                }
                              },
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('选择图片'),
                      ),
                      OutlinedButton.icon(
                        onPressed: items.isEmpty || isBusy
                            ? null
                            : vaultService.clearFiles,
                        icon: const Icon(Icons.delete_sweep_outlined),
                        label: const Text('清空'),
                      ),
                    ],
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SectionCard(
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.error_outline_rounded,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(error)),
                        IconButton(
                          tooltip: '关闭提示',
                          onPressed: vaultService.clearError,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: items.isEmpty
                    ? EmptyStateView(
                        icon: Icons.folder_special_outlined,
                        title: '尚未选择保密文件',
                        subtitle:
                            '点击上方「选择任意文件」或「选择图片」导入本地文件，点击条目即可进入防截屏与动态水印预览。',
                        action: FilledButton.icon(
                          onPressed: isBusy
                              ? null
                              : () async {
                                  final item = await vaultService
                                      .pickSingleFile();
                                  if (item != null && context.mounted) {
                                    router.pushNamed('/vault/${item.id}');
                                  }
                                },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('立即选择文件'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return _VaultFileListTile(
                            item: item,
                            selected: item.id == selectedId,
                            onTap: () {
                              vaultService.selectFile(item.id);
                              router.pushNamed('/vault/${item.id}');
                            },
                            onRemove: () => vaultService.removeFile(item.id),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VaultFileListTile extends StatelessWidget {
  const _VaultFileListTile({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onRemove,
  });

  final VaultFileItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final IconData icon;
    if (item.isImage) {
      icon = Icons.image_outlined;
    } else if (item.isText) {
      icon = Icons.description_outlined;
    } else {
      icon = Icons.insert_drive_file_outlined;
    }

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: selected
          ? colors.secondaryContainer.withValues(alpha: 0.45)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(icon),
        ),
        title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              StatusPill(label: item.typeLabel),
              Text(
                item.formattedSize,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        trailing: IconButton(
          tooltip: '移除',
          onPressed: onRemove,
          icon: const Icon(Icons.close_rounded, size: 18),
        ),
        onTap: onTap,
      ),
    );
  }
}
