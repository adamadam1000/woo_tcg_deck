import 'package:flutter/material.dart';
import '../../models/card_model.dart';
import '../../models/deck_model.dart';
import '../../services/card_repository.dart';
import '../../services/deck_repository.dart';
import 'pool_page.dart';
import 'deck_page.dart';
import 'deck_list_page.dart';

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

  /// ✅ 使用 builder(ctx) → 避免 Navigator 不存在錯誤
  void _openDeckList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) {
          return DeckListPage(
            repo: widget.deckRepo,
            onLoad: (d) {
              Navigator.pop(ctx);   /// ✅ pop route context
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
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
              currentDeck == null ? '無牌組' : '牌組：${currentDeck!.name}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.menu_book),
              tooltip: '牌組管理',
              onPressed: _openDeckList,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: '卡池'),
              Tab(text: '牌組'),
            ],
          ),
        ),

        body: currentDeck == null
            ? const Center(child: Text('請先建立牌組'))
            : TabBarView(
                children: [
                  /// ✅ 卡池
                  PoolPage(
                    repo: widget.cardRepo,
                    deckCounts: currentDeck!.counts,
                    onChangeCount: _changeCount,
                  ),

                  /// ✅ Deck Page
                  DeckPage(
                    deck: currentDeck!,
                    cardMap: _cardMap,
                    repo: widget.deckRepo,
                    onClear: _clearDeck,
                    onCheck: _checkDeck,
                  ),
                ],
              ),
      ),
    );
  }
}
