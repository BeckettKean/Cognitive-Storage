import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../database/app_database.dart';

class BackupResult {
  const BackupResult({required this.success, required this.message});
  final bool success;
  final String message;
}

class BackupService {
  static Future<BackupResult> exportDatabase(AppDatabase db) async {
    try {
      final jsonStr = await db.exportToJson();
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'cognitive_storage_backup_$stamp.json';

      final savedUri = await FilePicker.saveFile(
        dialogTitle: '保存 Cognitive Storage JSON 备份',
        fileName: fileName,
        mimeType: 'application/json',
        bytes: bytes,
      );
      if (savedUri == null && !kIsWeb) {
        return const BackupResult(success: false, message: '已取消导出');
      }
      return BackupResult(
        success: true,
        message: kIsWeb
            ? '已触发下载备份文件：$fileName'
            : '备份已保存至：${savedUri?.toString() ?? fileName}',
      );
    } catch (e) {
      return BackupResult(success: false, message: '导出失败：$e');
    }
  }

  static Future<BackupResult> copyJsonToClipboard(AppDatabase db) async {
    try {
      final jsonStr = await db.exportToJson();
      await Clipboard.setData(ClipboardData(text: jsonStr));
      return const BackupResult(
        success: true,
        message: '完整 JSON 备份已复制到剪贴板',
      );
    } catch (e) {
      return BackupResult(success: false, message: '复制失败：$e');
    }
  }

  static Future<BackupResult> importDatabase(AppDatabase db) async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: '选择 Cognitive Storage JSON 备份文件',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) {
        return const BackupResult(success: false, message: '未选择文件');
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return const BackupResult(success: false, message: '文件内容为空');
      }
      final rawJson = utf8.decode(bytes);
      await db.importFromJson(rawJson);
      return const BackupResult(
        success: true,
        message: 'JSON 档案恢复成功，所有模块数据已同步更新',
      );
    } catch (e) {
      return BackupResult(success: false, message: '恢复失败（请确认 JSON 格式正确）：$e');
    }
  }
}
