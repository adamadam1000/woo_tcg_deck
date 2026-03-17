import 'package:flutter/material.dart';
import 'models/card_model.dart';
import 'services/card_repository.dart';
import 'services/deck_repository.dart';
import 'ui/pages/home_page.dart';

// ✅ 入口
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TcgRoot());
}

/// ✅ MaterialApp 放最外層，避免 Navigator / ScaffoldMessenger 問題
class TcgRoot extends StatelessWidget {
  const TcgRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TCG Deck (Flutter)',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      home: const TcgApp(),
    );
  }
}

/// ✅ App 狀態
class TcgApp extends StatefulWidget {
  const TcgApp({super.key});

  @override
  State<TcgApp> createState() => _TcgAppState();
}

class _TcgAppState extends State<TcgApp> {
  final cardRepo = CardRepository();
  final deckRepo = DeckRepository();

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// ✅ 初始化：讀取卡表 + deck
  Future<void> _init() async {
    await cardRepo.loadFromAssetCsv('assets/CardList.csv');
    await deckRepo.load();

    // 若無 deck → 自動建立
    if (deckRepo.all.isEmpty) {
      await deckRepo.create('default');
    }

    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return HomePage(
      cardRepo: cardRepo,
      deckRepo: deckRepo,
    );
  }
}
