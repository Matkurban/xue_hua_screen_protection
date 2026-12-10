import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';

import 'vault_file_item.dart';

class VaultFilesService extends WireService {
  VaultFilesService({XueHuaFileOperations? fileOps})
    : _fileOps = fileOps ?? XueHuaFileOperations.instance;

  final XueHuaFileOperations _fileOps;
  int _nextId = 1;

  late final ListSignal<VaultFileItem> files;
  late final FlutterSignal<String?> selectedFileId;
  late final FlutterSignal<bool> isBusy;
  late final FlutterSignal<String?> lastError;

  @override
  void onInit() {
    super.onInit();
    files = createListSignal<VaultFileItem>(<VaultFileItem>[]);
    selectedFileId = createSignal<String?>(null);
    isBusy = createSignal<bool>(false);
    lastError = createSignal<String?>(null);
  }

  Future<VaultFileItem?> pickSingleFile() async {
    isBusy.value = true;
    lastError.value = null;
    try {
      final picked = await _fileOps.pickFile(withData: true);
      if (picked == null) {
        return null;
      }
      final item = VaultFileItem.fromPlatformFile(
        picked,
        id: 'file_${_nextId++}',
      );
      files.value = <VaultFileItem>[item, ...files.value];
      selectedFileId.value = item.id;
      return item;
    } on FileOperationsException catch (error) {
      lastError.value = _formatFileError(error);
      return null;
    } catch (error) {
      lastError.value = '选择文件失败：$error';
      return null;
    } finally {
      isBusy.value = false;
    }
  }

  Future<List<VaultFileItem>> pickImages() async {
    isBusy.value = true;
    lastError.value = null;
    try {
      final picked = await _fileOps.pickFiles(
        type: FileType.image,
        maxFiles: 10,
        withData: true,
      );
      if (picked == null || picked.isEmpty) {
        return const <VaultFileItem>[];
      }
      final newItems = <VaultFileItem>[
        for (final file in picked)
          VaultFileItem.fromPlatformFile(file, id: 'file_${_nextId++}'),
      ];
      files.value = <VaultFileItem>[...newItems, ...files.value];
      selectedFileId.value = newItems.first.id;
      return newItems;
    } on FileOperationsException catch (error) {
      lastError.value = _formatFileError(error);
      return const <VaultFileItem>[];
    } catch (error) {
      lastError.value = '批量选择图片失败：$error';
      return const <VaultFileItem>[];
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> openFile(VaultFileItem item) async {
    lastError.value = null;
    try {
      await _fileOps.openFile(path: item.path, identifier: item.identifier);
    } on FileOperationsException catch (error) {
      lastError.value = _formatFileError(error);
    } catch (error) {
      lastError.value = '无法使用系统应用打开文件：$error';
    }
  }

  VaultFileItem? findById(String id) {
    for (final item in files.value) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  void selectFile(String? id) {
    selectedFileId.value = id;
  }

  void removeFile(String id) {
    final remaining = files.value.where((item) => item.id != id).toList();
    files.value = remaining;
    if (selectedFileId.value == id) {
      selectedFileId.value = remaining.isEmpty ? null : remaining.first.id;
    }
  }

  void clearFiles() {
    files.value = <VaultFileItem>[];
    selectedFileId.value = null;
    lastError.value = null;
  }

  void clearError() {
    lastError.value = null;
  }

  String _formatFileError(FileOperationsException error) {
    final msg = error.message;
    if (msg.isNotEmpty) {
      return '${error.code.name}: $msg';
    }
    return '文件操作失败 (${error.code.name})';
  }
}
