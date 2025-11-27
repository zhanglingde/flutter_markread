import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:flutter_markread/services/settings_service.dart';
import 'package:flutter_markread/services/url_processor_service.dart';

class UrlLauncherService {
  static final UrlLauncherService instance = UrlLauncherService._init();
  final SettingsService settingsService = SettingsService.instance;
  final UrlProcessorService urlProcessorService = UrlProcessorService.instance;

  UrlLauncherService._init();

  // 启动链接
  Future<bool> launchUrl(String url) async {
    try {
      // 检查是否可以启动URL
      if (await canLaunchUrlString(url)) {
        // 桌面平台直接使用浏览器打开
        if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.linux) {
          return await _launchInBrowser(url);
        } else {
          // 检查用户设置
          final useBrowserOnly = await settingsService.getUseBrowserOnly();
          if (useBrowserOnly) {
            return await _launchInBrowser(url);
          }
          
          // 检查平台特定设置
          final platform = urlProcessorService.identifyPlatform(url);
          final platformSettings = await settingsService.getPlatformSettings();
          
          if (platform != null && platformSettings.containsKey(platform)) {
            final platformSetting = platformSettings[platform] as Map<String, dynamic>;
            if (platformSetting.containsKey('use_native') && platformSetting['use_native'] == true) {
              // 尝试使用原生应用打开
              final launched = await _launchInNativeApp(url);
              if (launched) return true;
            }
          }
          
          // 默认使用浏览器
          return await _launchInBrowser(url);
        }
      }
      return false;
    } catch (e) {
      print('Error launching URL: $e');
      return false;
    }
  }

  // 使用浏览器打开
  Future<bool> _launchInBrowser(String url) async {
    return await launchUrlString(
      url,
      mode: LaunchMode.externalApplication,
    );
  }

  // 尝试使用原生应用打开
  Future<bool> _launchInNativeApp(String url) async {
    // 尝试转换为对应应用的Scheme
    final nativeUrl = _convertToNativeScheme(url);
    
    if (nativeUrl != null && await canLaunchUrlString(nativeUrl)) {
      final launched = await launchUrlString(
        nativeUrl,
        mode: LaunchMode.externalNonBrowserApplication,
      );
      if (launched) return true;
    }
    
    // 如果无法使用原生应用打开，则回退到浏览器
    return await _launchInBrowser(url);
  }

  // 转换为原生应用的Scheme
  String? _convertToNativeScheme(String url) {
    if (url.contains('xiaohongshu.com')) {
      // 小红书的Scheme
      final RegExp regExp = RegExp(r'xiaohongshu\.com\/explore\/(\w+)');
      final match = regExp.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        return 'xiaohongshu://www.xiaohongshu.com/explore/${match.group(1)}';
      }
    } else if (url.contains('bilibili.com') || url.contains('b23.tv')) {
      // 哔哩哔哩的Scheme
      if (url.contains('b23.tv')) {
        // 短链接可能需要解析，这里简化处理
        return null;
      }
      
      final RegExp avRegExp = RegExp(r'video\/av(\d+)');
      final RegExp bvRegExp = RegExp(r'video\/BV([\w\d]+)');
      
      final avMatch = avRegExp.firstMatch(url);
      final bvMatch = bvRegExp.firstMatch(url);
      
      if (avMatch != null && avMatch.groupCount >= 1) {
        return 'bilibili://video/av${avMatch.group(1)}';
      } else if (bvMatch != null && bvMatch.groupCount >= 1) {
        return 'bilibili://video/BV${bvMatch.group(1)}';
      }
    } else if (url.contains('douyin.com') || url.contains('v.douyin.com')) {
      // 抖音的Scheme
      final RegExp regExp = RegExp(r'video\/(\d+)');
      final match = regExp.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        return 'douyin://video/${match.group(1)}';
      }
      // 尝试通用Scheme
      return 'snssdk1128://www.douyin.com/video/${url.split('/').last}';
    } else if (url.contains('zhihu.com')) {
      // 知乎的Scheme
      final RegExp questionRegExp = RegExp(r'question\/(\d+)');
      final RegExp answerRegExp = RegExp(r'answer\/(\d+)');
      
      final questionMatch = questionRegExp.firstMatch(url);
      final answerMatch = answerRegExp.firstMatch(url);
      
      if (questionMatch != null && questionMatch.groupCount >= 1) {
        return 'zhihu://question/${questionMatch.group(1)}';
      } else if (answerMatch != null && answerMatch.groupCount >= 1) {
        return 'zhihu://answer/${answerMatch.group(1)}';
      }
    }
    
    return null;
  }
}