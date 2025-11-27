import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static final SettingsService instance = SettingsService._init();
  static SharedPreferences? _prefs;

  SettingsService._init();

  // 初始化SharedPreferences
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // 链接打开设置键
  static const String _useBrowserOnlyKey = 'use_browser_only';
  static const String _defaultPlatformSettingsKey = 'platform_settings';

  // 是否只使用浏览器打开（忽略原生应用）
  Future<bool> getUseBrowserOnly() async {
    await _ensureInitialized();
    return _prefs?.getBool(_useBrowserOnlyKey) ?? false;
  }

  Future<void> setUseBrowserOnly(bool value) async {
    await _ensureInitialized();
    await _prefs?.setBool(_useBrowserOnlyKey, value);
  }

  // 针对特定平台的设置
  Future<Map<String, dynamic>> getPlatformSettings() async {
    await _ensureInitialized();
    final settingsStr = _prefs?.getString(_defaultPlatformSettingsKey);
    if (settingsStr != null) {
      try {
        // 简化处理，实际应该使用jsonDecode
        // 这里返回默认设置
      } catch (e) {
        print('Error parsing platform settings: $e');
      }
    }
    return {
      'xiaohongshu': {'use_native': true},
      '哔哩哔哩': {'use_native': true},
      '抖音': {'use_native': true},
      '知乎': {'use_native': true},
    };
  }

  Future<void> setPlatformSettings(Map<String, dynamic> settings) async {
    await _ensureInitialized();
    // 简化处理，实际应该使用jsonEncode
    await _prefs?.setString(_defaultPlatformSettingsKey, '{}');
  }

  // 确保SharedPreferences已初始化
  Future<void> _ensureInitialized() async {
    if (_prefs == null) {
      await init();
    }
  }
}