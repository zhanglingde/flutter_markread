import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_markread/database/database_service.dart';
import 'package:flutter_markread/screens/home_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() async {
  // 确保所有Flutter绑定都已初始化
  WidgetsFlutterBinding.ensureInitialized();
  
  // Windows平台特定的数据库初始化
  if (Platform.isWindows) {
    // 初始化sqflite_ffi
    sqfliteFfiInit();
    // 设置全局databaseFactory
    databaseFactory = databaseFactoryFfi;
  }
  
  // 初始化数据库
  final dbService = DatabaseService.instance;
  await dbService.database; // 触发数据库初始化
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '稍后读',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
