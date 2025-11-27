import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/article.dart';
import '../models/tag.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;
  
  // Table names
  static const String tableArticles = 'articles';
  static const String tableTags = 'tags';
  static const String tableArticleTags = 'article_tags';

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('markread.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE articles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        url TEXT NOT NULL,
        title TEXT,
        content TEXT,
        source_platform TEXT,
        source_id TEXT,
        thumbnail_url TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        read BOOLEAN DEFAULT 0,
        favorite BOOLEAN DEFAULT 0,
        UNIQUE(url)
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color INTEGER DEFAULT 0xFF007AFF,
        UNIQUE(name)
      )
    ''');

    await db.execute('''
      CREATE TABLE article_tags (
        article_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (article_id, tag_id),
        FOREIGN KEY (article_id) REFERENCES articles (id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags (id) ON DELETE CASCADE
      )
    ''');
  }

  // Article operations
  Future<Article> createArticle(Article article) async {
    final db = await instance.database;
    final id = await db.insert('articles', article.toJson(), conflictAlgorithm: ConflictAlgorithm.ignore);
    return article.copy(id: id);
  }

  Future<Article?> getArticle(int id) async {
    final db = await instance.database;
    final maps = await db.query('articles', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) {
      return Article.fromJson(maps.first);
    }
    return null;
  }

  Future<List<Article>> getArticles({String? sourcePlatform, bool? read, bool? favorite, String? tag}) async {
    final db = await instance.database;
    String query = 'SELECT DISTINCT a.* FROM articles a';
    List<String> whereConditions = [];
    List<dynamic> whereArgs = [];

    if (tag != null && tag.isNotEmpty) {
      query += ' JOIN article_tags at ON a.id = at.article_id JOIN tags t ON at.tag_id = t.id';
      whereConditions.add('t.name = ?');
      whereArgs.add(tag);
    }

    if (sourcePlatform != null && sourcePlatform.isNotEmpty) {
      whereConditions.add('source_platform = ?');
      whereArgs.add(sourcePlatform);
    }

    if (read != null) {
      whereConditions.add('read = ?');
      whereArgs.add(read ? 1 : 0);
    }

    if (favorite != null) {
      whereConditions.add('favorite = ?');
      whereArgs.add(favorite ? 1 : 0);
    }

    if (whereConditions.isNotEmpty) {
      query += ' WHERE ' + whereConditions.join(' AND ');
    }

    query += ' ORDER BY created_at DESC';

    final result = await db.rawQuery(query, whereArgs);
    return result.map((json) => Article.fromJson(json)).toList();
  }

  Future<int> updateArticle(Article article) async {
    final db = await instance.database;
    return db.update('articles', article.toJson(), where: 'id = ?', whereArgs: [article.id]);
  }

  Future<int> deleteArticle(int id) async {
    final db = await instance.database;
    return db.delete('articles', where: 'id = ?', whereArgs: [id]);
  }

  // Tag operations
  Future<Tag> createTag(Tag tag) async {
    final db = await instance.database;
    final id = await db.insert('tags', tag.toJson(), conflictAlgorithm: ConflictAlgorithm.ignore);
    if (id == 0) {
      // Tag already exists, get its id
      final maps = await db.query('tags', where: 'name = ?', whereArgs: [tag.name]);
      if (maps.isNotEmpty) {
        return Tag.fromJson(maps.first);
      }
    }
    return tag.copy(id: id);
  }

  Future<List<Tag>> getAllTags() async {
    final db = await instance.database;
    final result = await db.query('tags', orderBy: 'name');
    return result.map((json) => Tag.fromJson(json)).toList();
  }

  Future<List<Tag>> getArticleTags(int articleId) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT t.* FROM tags t
      JOIN article_tags at ON t.id = at.tag_id
      WHERE at.article_id = ?
      ORDER BY t.name
    ''', [articleId]);
    return result.map((json) => Tag.fromJson(json)).toList();
  }

  // Article-Tag relationship operations
  Future<void> addTagToArticle(int articleId, int tagId) async {
    final db = await instance.database;
    await db.insert('article_tags', {'article_id': articleId, 'tag_id': tagId}, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeTagFromArticle(int articleId, int tagId) async {
    final db = await instance.database;
    await db.delete('article_tags', where: 'article_id = ? AND tag_id = ?', whereArgs: [articleId, tagId]);
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }

  // 导出数据为JSON文件
  Future<String> exportData() async {
    try {
      final articles = await getArticles();
      final tags = await getAllTags();
      final articleTags = await _getArticleTags();

      final exportData = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'articles': articles.map((a) => a.toJson()).toList(),
        'tags': tags.map((t) => t.toJson()).toList(),
        'articleTags': articleTags,
      };

      final jsonStr = jsonEncode(exportData);
      
      // 获取文档目录
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/markread_export_${DateTime.now().millisecondsSinceEpoch}.json';
      
      // 写入文件
      final file = File(filePath);
      await file.writeAsString(jsonStr);
      
      return filePath;
    } catch (e) {
      print('Error exporting data: $e');
      rethrow;
    }
  }

  // 从JSON文件导入数据
  Future<void> importData(String filePath) async {
    try {
      final file = File(filePath);
      if (!file.existsSync()) {
        throw Exception('文件不存在');
      }

      final jsonStr = await file.readAsString();
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      // 开启事务
      await _database!.transaction((txn) async {
        // 清空现有数据
        await txn.delete('article_tags');
        await txn.delete('tags');
        await txn.delete('articles');

        // 导入标签
        if (data.containsKey('tags') && data['tags'] is List) {
          for (var tagJson in data['tags']) {
            final tag = Tag.fromJson(Map<String, dynamic>.from(tagJson));
            await txn.insert('tags', tag.toJson());
          }
        }

        // 导入文章
        if (data.containsKey('articles') && data['articles'] is List) {
          for (var articleJson in data['articles']) {
            final article = Article.fromJson(Map<String, dynamic>.from(articleJson));
            await txn.insert('articles', article.toJson());
          }
        }

        // 导入文章标签关联
        if (data.containsKey('articleTags') && data['articleTags'] is List) {
          for (var articleTag in data['articleTags']) {
            await txn.insert('article_tags', Map<String, dynamic>.from(articleTag));
          }
        }
      });
    } catch (e) {
      print('Error importing data: $e');
      rethrow;
    }
  }

  // 获取文章标签关联数据
  Future<List<Map<String, dynamic>>> _getArticleTags() async {
    final result = await _database!.query(tableArticleTags);
    return result;
  }
}