import 'package:flutter/material.dart';
import '../../models/card_model.dart';
import '../../models/deck_model.dart';
import '../../services/card_repository.dart';
import '../../services/deck_repository.dart';
import 'pool_page.dart';
import 'deck_page.dart';
import 'deck_list_page.dart';
import 'life_counter_page.dart'; // ✅ 新增血量頁面匯入

class HomePage extends StatefulWidget {
  final CardRepository cardRepo;
  final DeckRepository deckRepo;

  const HomePage({
    super.key,
    required this.cardRepo,
    required this.deckRepo,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Deck? currentDeck;
  int _currentIndex = 0; // ✅ 當前頁索引

  @override
  void initState() {
    super.initState();
    if (widget.deckRepo.all.isNotEmpty) {
      currentDeck = widget.deckRepo.all.first;
      widget.deckRepo.currentName = currentDeck!.name;
    }
  }

  Map<String, TcgCard> get _cardMap => {
        for (final c in widget.cardRepo.all) c.cardId: c
      };

  /// ✅ 更新牌組
  Future<void> _changeCount(String cid, int delta) async {
    if (currentDeck == null) return;
    await widget.deckRepo.updateCount(currentDeck!, cid, delta);
    setState(() {});
  }

  /// ✅ 清空
  Future<void> _clearDeck() async {
    if (currentDeck == null) return;
    currentDeck!.counts.clear();
    await widget.deckRepo.update(currentDeck!);
    setState(() {});
  }

  void _checkDeck() {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('✅ 已檢查 (看 Deck Page 標頭)')));
  }

  /// ✅ 牌組管理頁
  void _openDeckList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) {
          return DeckListPage(
            repo: widget.deckRepo,
            onLoad: (d) {
              Navigator.pop(ctx);
              setState(() {
                currentDeck = d;
                widget.deckRepo.currentName = d.name;
              });
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ===== Page 列表 =====
    final pages = [
      /// 卡池頁
      currentDeck == null
          ? const Center(child: Text('請先建立牌組'))
          : PoolPage(
              repo: widget.cardRepo,
              deckCounts: currentDeck!.counts,
              onChangeCount: _changeCount,
            ),

      /// 牌組頁
      currentDeck == null
          ? const Center(child: Text('請先建立牌組'))
          : DeckPage(
              deck: currentDeck!,
              cardMap: _cardMap,
              repo: widget.deckRepo,
              onClear: _clearDeck,
              onCheck: _checkDeck,
            ),

      /// 血量計頁
      const LifeCounterPage(),
    ];

    // ===== App 標題文字 =====
    String title;
    switch (_currentIndex) {
      case 0:
        title = currentDeck == null
            ? '卡池'
            : '(當前牌組：${currentDeck!.name})';
        break;
      case 1:
        title = currentDeck == null ? '無牌組' : '牌組：${currentDeck!.name}';
        break;
      case 2:
        title = '血盤';
        break;
      default:
        title = 'TCG 工具';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_currentIndex == 1) // 只在牌組頁顯示
            IconButton(
              icon: const Icon(Icons.menu_book),
              tooltip: '牌組管理',
              onPressed: _openDeckList,
            ),
        ],
      ),
      body: IndexedStack( // ✅ 保留各頁狀態
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books_outlined),
            label: '卡池',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.style_outlined),
            label: '牌組',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: '血量',
          ),
        ],
      ),
    );
  }
}
