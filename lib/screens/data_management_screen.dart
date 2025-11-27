import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:flutter_markread/database/database_service.dart';

class DataManagementScreen extends StatefulWidget {
  const DataManagementScreen({super.key});

  @override
  State<DataManagementScreen> createState() => _DataManagementScreenState();
}

class _DataManagementScreenState extends State<DataManagementScreen> {
  final DatabaseService _dbService = DatabaseService.instance;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('数据管理'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '数据导入导出',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '您可以导出数据备份或导入之前的备份数据',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Column(
              children: [
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _exportData,
                  icon: const Icon(Icons.download),
                  label: const Text('导出数据'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _showImportDialog,
                  icon: const Icon(Icons.upload),
                  label: const Text('导入数据'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '关于数据管理',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '• 导出的数据包含所有文章和标签信息\n' 
                      '• 导入数据将替换当前所有数据\n' 
                      '• 建议定期导出数据备份\n' 
                      '• 数据文件存储在应用文档目录中',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 导出数据
  Future<void> _exportData() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final filePath = await _dbService.exportData();
      
      // 显示导出成功消息
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('导出成功'),
            content: Text('数据已导出到:\n$filePath'),
            actions: [
              TextButton(
                onPressed: () {
                  // 复制文件路径到剪贴板
                  Clipboard.setData(ClipboardData(text: filePath));
                  Navigator.pop(context);
                },
                child: const Text('复制路径'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('确定'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      print('Export failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('导出失败，请重试')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 显示导入对话框
  void _showImportDialog() {
    final TextEditingController filePathController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入数据'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('请输入备份文件的路径:'),
            TextField(
              controller: filePathController,
              decoration: const InputDecoration(
                hintText: '例如: C:\\Users\\用户名\\Documents\\markread_export_xxx.json',
                labelText: '文件路径',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            const Text(
              '警告: 导入数据将覆盖当前所有数据，此操作不可撤销。',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _importData(filePathController.text);
            },
            child: const Text('导入'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ),
    );
  }

  // 导入数据
  Future<void> _importData(String filePath) async {
    if (filePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效的文件路径')),
      );
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });

      await _dbService.importData(filePath);
      
      // 导入成功，重新加载数据
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('数据导入成功')),
        );
      }
    } catch (e) {
      print('Import failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('导入失败，请检查文件路径和格式')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}