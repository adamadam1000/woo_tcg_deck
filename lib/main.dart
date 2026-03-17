import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:woo_tcg_deck/services/card_repository.dart';
import 'package:woo_tcg_deck/services/deck_repository.dart';
import 'package:woo_tcg_deck/ui/pages/main_scaffold.dart';
import 'package:woo_tcg_deck/ui/pages/splash_page.dart';

void main() {
  // 確保 Flutter 引擎已初始化
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Woo TCG Deck Builder',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const AppInitializer(),
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitialized = false;
  late final DeckRepository _deckRepository;
  late final CardRepository _cardRepository;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // 初始化 Repositories
    _deckRepository = DeckRepository();
    _cardRepository = CardRepository();

    // 平行執行非同步載入
    await Future.wait([
      _deckRepository.load(),
      _loadCardData(),
      Future.delayed(const Duration(seconds: 2)), // 確保啟動畫面至少顯示2秒
    ]);

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  Future<void> _loadCardData() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final localCardList = File('${appDir.path}/CardList.csv');
      if (await localCardList.exists()) {
        await _cardRepository.loadFromLocalFile(localCardList.path);
      } else {
        // 請確保您在 pubspec.yaml 中已設定 'assets/CardList.csv'
        await _cardRepository.loadFromAssetCsv('assets/CardList.csv');
      }
    } catch (e) {
      // 處理載入錯誤
      print('Failed to load card data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialized) {
      return MainScaffold(
        deckRepository: _deckRepository,
        cardRepository: _cardRepository,
      );
    } else {
      return const SplashPage();
    }
  }
}
