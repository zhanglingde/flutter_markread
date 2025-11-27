import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markread/database/database_service.dart';
import 'package:flutter_markread/models/article.dart';
import 'package:flutter_markread/services/url_launcher_service.dart';
import 'package:flutter_markread/services/url_processor_service.dart';
import 'package:flutter_markread/screens/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Article> articles = [];
  bool isLoading = true;
  final DatabaseService dbService = DatabaseService.instance;
  final UrlProcessorService urlProcessorService = UrlProcessorService.instance;
  final UrlLauncherService urlLauncherService = UrlLauncherService.instance;

  @override
  void initState() {
    super.initState();
    loadArticles();
    // 监听剪贴板变化
    _listenToClipboard();
  }

  // 加载文章列表
  Future<void> loadArticles() async {
    try {
      final loadedArticles = await dbService.getArticles();
      setState(() {
        articles = loadedArticles;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading articles: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  // 监听剪贴板
  void _listenToClipboard() {
    Clipboard.getData('text/plain').then((clipboardData) {
      if (clipboardData != null && clipboardData.text != null) {
        final text = clipboardData.text!;
        if (_isValidUrl(text)) {
          _handleUrlFromClipboard(text);
        }
      }
    });
  }

  // 检查是否为有效URL
  bool _isValidUrl(String text) {
    try {
      final uri = Uri.parse(text);
      return uri.isAbsolute && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  // 处理剪贴板中的URL
  void _handleUrlFromClipboard(String url) async {
    // 检查数据库中是否已存在该URL
    final existingArticles = await dbService.getArticles();
    if (existingArticles.any((article) => article.url == url)) {
      return; // URL已存在，不重复添加
    }

    // 询问用户是否添加
    if (mounted) {
      final shouldAdd = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('发现链接'),
          content: const Text('是否将剪贴板中的链接添加到稍后读？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('添加'),
            ),
          ],
        ),
      );

      if (shouldAdd == true) {
        await _addArticleFromUrl(url);
      }
    }
  }

  // 从URL添加文章
  Future<void> _addArticleFromUrl(String url) async {
    try {
      // 显示加载指示器
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
          ),
        ),
      );
      
      // 提取内容
      final article = await urlProcessorService.extractContentFromUrl(url);
      
      // 保存到数据库
      await dbService.createArticle(article);
      
      // 重新加载列表
      await loadArticles();
      
      // 关闭加载指示器
      Navigator.of(context).pop();
      
      // 显示成功提示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已成功解析并添加到稍后读'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // 关闭加载指示器
      Navigator.of(context).pop();
      
      // 显示错误提示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('解析失败，请检查链接是否有效'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      print('Error adding article: $e');
    }
  }

  // 打开文章
  Future<void> _openArticle(Article article) async {
    try {
      // 标记为已读
      await dbService.updateArticle(article.copy(read: true));
      
      // 打开链接
      await urlLauncherService.launchUrl(article.url);
      
      // 重新加载列表
      await loadArticles();
    } catch (e) {
      print('Error opening article: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法打开链接')),
        );
      }
    }
  }

  // 切换收藏状态
  Future<void> _toggleFavorite(Article article) async {
    try {
      await dbService.updateArticle(article.copy(favorite: !article.favorite));
      await loadArticles();
    } catch (e) {
      print('Error toggling favorite: $e');
    }
  }

  // 删除文章
  Future<void> _deleteArticle(int id) async {
    try {
      await dbService.deleteArticle(id);
      await loadArticles();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('删除成功')),
        );
      }
    } catch (e) {
      print('Error deleting article: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('删除失败，请重试')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildMainScreen();
  }

  Widget _buildMainScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('稍后读'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_link), // 使用更明确的链接图标
            onPressed: () => _showAddUrlDialog(context),
            tooltip: '添加并解析链接',
            iconSize: 24, // 增加图标大小
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : articles.isEmpty
              ? const Center(child: Text('暂无文章'))
              : ListView.builder(
                  itemCount: articles.length,
                  itemBuilder: (context, index) {
                    final article = articles[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        title: Text(
                          article.title ?? '无标题',
                          style: TextStyle(
                            decoration: article.read ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (article.sourcePlatform != null) 
                              Text('来源: ${article.sourcePlatform}'),
                            if (article.content != null) 
                              Text(article.content!.length > 100 
                                ? '${article.content!.substring(0, 100)}...' 
                                : article.content!),
                            Text(
                              article.createdAt?.toString() ?? '',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                        leading: article.thumbnailUrl != null
                            ? Image.network(
                                article.thumbnailUrl!,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              )
                            : const Icon(Icons.link),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                article.favorite ? Icons.star : Icons.star_border,
                                color: article.favorite ? Colors.yellow : null,
                              ),
                              onPressed: () => _toggleFavorite(article),
                              tooltip: article.favorite ? '取消收藏' : '收藏',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _deleteArticle(article.id!),
                              tooltip: '删除',
                            ),
                          ],
                        ),
                        onTap: () => _openArticle(article),
                      ),
                    );
                  },
                ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: '首页',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            );
          }
        },
      ),
    );
  }

  // 显示添加URL对话框
  Future<void> _showAddUrlDialog(BuildContext context) {
    final TextEditingController urlController = TextEditingController();
    
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('添加并解析链接'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('请输入要解析的网页链接，系统会自动提取内容加入稍后读'),
            const SizedBox(height: 12),
            TextField(
              controller: urlController,
              decoration: InputDecoration(
                labelText: 'URL',
                border: OutlineInputBorder(),
                hintText: 'https://example.com',
                prefixIcon: const Icon(Icons.link),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              keyboardType: TextInputType.url,
              autofocus: true,
              style: const TextStyle(fontSize: 16),
              autofillHints: [AutofillHints.url],
              onSubmitted: (_) => _handleAddUrl(context, urlController.text),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => _handleAddUrl(context, urlController.text),
            child: const Text('解析并添加'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  void _handleAddUrl(BuildContext context, String url) {
    // 关闭对话框
    Navigator.of(context).pop();
    
    if (url.isNotEmpty && _isValidUrl(url)) {
      // 添加URL
      _addArticleFromUrl(url);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('请输入有效的链接'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}