import 'package:flutter/material.dart';
import 'package:flutter_markread/services/settings_service.dart';
import 'package:flutter_markread/screens/data_management_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settingsService = SettingsService.instance;
  bool _useBrowserOnly = false;
  Map<String, bool> _platformSettings = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      // 加载全局设置
      _useBrowserOnly = await _settingsService.getUseBrowserOnly();
      
      // 加载平台特定设置
      final settings = await _settingsService.getPlatformSettings();
      _platformSettings = {
        '小红书': settings['小红书']?['use_native'] ?? true,
        '哔哩哔哩': settings['哔哩哔哩']?['use_native'] ?? true,
        '抖音': settings['抖音']?['use_native'] ?? true,
        '知乎': settings['知乎']?['use_native'] ?? true,
      };
    } catch (e) {
      print('Error loading settings: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    try {
      await _settingsService.setUseBrowserOnly(_useBrowserOnly);
      
      final settings = {
        '小红书': {'use_native': _platformSettings['小红书'] ?? true},
        '哔哩哔哩': {'use_native': _platformSettings['哔哩哔哩'] ?? true},
        '抖音': {'use_native': _platformSettings['抖音'] ?? true},
        '知乎': {'use_native': _platformSettings['知乎'] ?? true},
      };
      await _settingsService.setPlatformSettings(settings);
      
      // 显示成功消息
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('设置已保存')),
      );
    } catch (e) {
      print('Error saving settings: $e');
      // 显示错误消息
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存设置失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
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
                      '链接打开设置',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '配置如何打开各个平台的链接',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('仅使用浏览器打开链接'),
              subtitle: const Text('启用后，将忽略原生应用，始终使用浏览器打开链接'),
              value: _useBrowserOnly,
              onChanged: (value) {
                setState(() {
                  _useBrowserOnly = value;
                });
                _saveSettings();
              },
            ),
            const SizedBox(height: 24),
            Text(
              '平台特定设置',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (!_useBrowserOnly) ...[
              for (var platform in _platformSettings.keys) 
                SwitchListTile(
                  title: Text('${platform}使用原生应用'),
                  subtitle: const Text('启用后，将尝试使用相应平台的原生应用打开链接'),
                  value: _platformSettings[platform] ?? true,
                  onChanged: (value) {
                    setState(() {
                      _platformSettings[platform] = value;
                    });
                    _saveSettings();
                  },
                ),
            ] else ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  '已启用「仅使用浏览器打开链接」，平台特定设置暂时被忽略',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                title: const Text('数据管理'),
                subtitle: const Text('导入导出数据备份'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DataManagementScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}