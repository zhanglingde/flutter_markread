import 'dart:convert';
import 'dart:io';
import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;
import '../models/article.dart';

class UrlProcessorService {
  static final UrlProcessorService instance = UrlProcessorService._init();

  UrlProcessorService._init();

  // 识别平台类型
  String? identifyPlatform(String url) {
    if (url.contains('xiaohongshu.com')) {
      return '小红书';
    } else if (url.contains('bilibili.com') || url.contains('b23.tv')) {
      return '哔哩哔哩';
    } else if (url.contains('douyin.com') || url.contains('v.douyin.com')) {
      return '抖音';
    } else if (url.contains('zhihu.com')) {
      return '知乎';
    } else if (url.contains('weibo.com')) {
      return '微博';
    } else if (url.contains('toutiao.com') || url.contains('www.ixigua.com')) {
      return '头条/西瓜';
    }
    return null;
  }

  // 从链接中提取内容
  Future<Article> extractContentFromUrl(String url) async {
    final platform = identifyPlatform(url);
    String? sourceId;
    String? title;
    String? content;
    String? thumbnailUrl;

    try {
      // 发送HTTP请求获取页面内容
      final response = await http.get(Uri.parse(url), headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36'
      });

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);

        // 根据不同平台提取信息
        switch (platform) {
          case '小红书':
            title = document.querySelector('title')?.text;
            content = extractTextFromElement(document.querySelector('article') ?? document.querySelector('.content'));
            thumbnailUrl = extractImageUrl(document.querySelector('meta[property="og:image"]'));
            sourceId = extractXHSId(url);
            break;
          case '哔哩哔哩':
            title = document.querySelector('title')?.text;
            content = extractTextFromElement(document.querySelector('.article-holder') ?? document.querySelector('.video-desc'));
            thumbnailUrl = extractImageUrl(document.querySelector('meta[property="og:image"]'));
            sourceId = extractBilibiliId(url);
            break;
          case '抖音':
            title = document.querySelector('title')?.text;
            content = extractTextFromElement(document.querySelector('.video-description') ?? document.querySelector('.desc'));
            thumbnailUrl = extractImageUrl(document.querySelector('meta[property="og:image"]'));
            sourceId = extractDouyinId(url);
            break;
          case '知乎':
            title = document.querySelector('title')?.text;
            content = extractTextFromElement(document.querySelector('.Post-RichTextContainer') ?? document.querySelector('.RichText'));
            thumbnailUrl = extractImageUrl(document.querySelector('meta[property="og:image"]'));
            sourceId = extractZhihuId(url);
            break;
          default:
            // 通用提取
            title = document.querySelector('title')?.text;
            content = extractTextFromElement(document.querySelector('article') ?? document.querySelector('main') ?? document.querySelector('.content'));
            thumbnailUrl = extractImageUrl(document.querySelector('meta[property="og:image"]'));
        }

        // 如果没有提取到标题，使用URL作为标题
        if (title == null || title.isEmpty) {
          title = url;
        }
      }
    } catch (e) {
      print('Error extracting content: $e');
      title = url; // 出错时使用URL作为标题
    }

    return Article(
      url: url,
      title: title,
      content: content,
      sourcePlatform: platform,
      sourceId: sourceId,
      thumbnailUrl: thumbnailUrl,
      createdAt: DateTime.now(),
      read: false,
      favorite: false,
    );
  }

  // 提取文本内容
  String? extractTextFromElement(dynamic element) {
    if (element == null) return null;
    
    // 获取文本内容并清理
    String text = element.text ?? '';
    text = text.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    
    // 限制内容长度
    if (text.length > 1000) {
      text = text.substring(0, 1000) + '...';
    }
    
    return text;
  }

  // 提取图片URL
  String? extractImageUrl(dynamic metaElement) {
    if (metaElement != null && metaElement.attributes.containsKey('content')) {
      return metaElement.attributes['content'];
    }
    return null;
  }

  // 提取各平台ID
  String? extractXHSId(String url) {
    final RegExp regExp = RegExp(r'xiaohongshu\.com\/explore\/(\w+)');
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }

  String? extractBilibiliId(String url) {
    if (url.contains('b23.tv')) {
      // 短链接需要额外处理，这里简化处理
      return null;
    }
    final RegExp regExp = RegExp(r'video\/av(\d+)|video\/BV([\w\d]+)');
    final match = regExp.firstMatch(url);
    return match?.group(1) ?? match?.group(2);
  }

  String? extractDouyinId(String url) {
    final RegExp regExp = RegExp(r'video\/(\d+)');
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }

  String? extractZhihuId(String url) {
    final RegExp regExp = RegExp(r'question\/(\d+)');
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }
}