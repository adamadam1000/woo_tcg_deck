import 'package:flutter/material.dart';
import 'package:woo_tcg_deck/models/deck_model.dart';
import 'package:woo_tcg_deck/services/card_repository.dart';
import 'package:woo_tcg_deck/services/deck_repository.dart';
import 'package:woo_tcg_deck/ui/pages/battle_page.dart';
import 'package:woo_tcg_deck/ui/pages/card_list_tab_page.dart';
import 'package:woo_tcg_deck/ui/pages/deck_edit_page.dart';
import 'package:woo_tcg_deck/ui/pages/deck_list_page.dart';
import 'package:woo_tcg_deck/ui/pages/other_page.dart';

class MainScaffold extends StatefulWidget {
  final DeckRepository deckRepository;
  final CardRepository cardRepository;

  const MainScaffold({
    super.key,
    required this.deckRepository,
    required this.cardRepository,
  });

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _selectedIndex = 0; // 預設進入 '牌組'
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = <Widget>[
      // 0: 牌組
      DeckListPage(
        repo: widget.deckRepository,
        onLoad: (Deck deck) {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => DeckEditPage(
              deck: deck,
              deckRepo: widget.deckRepository,
              cardRepo: widget.cardRepository,
            ),
          ));
        },
      ),
      // 1: 卡表
      CardListTabPage(repo: widget.cardRepository),
      // 2: 首頁
      Scaffold(
        appBar: AppBar(title: const Text('首頁')),
        body: const Center(child: Text('這是首頁')),
      ),
      // 3: 戰鬥
      const BattlePage(),
      // 4: 其他
      const OtherPage(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed, // 讓所有 item 都顯示 label
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books_outlined),
            activeIcon: Icon(Icons.library_books),
            label: '牌組',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.style_outlined),
            activeIcon: Icon(Icons.style),
            label: '卡表',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: '首頁',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shield_outlined),
            activeIcon: Icon(Icons.shield),
            label: '戰鬥',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.more_horiz),
            activeIcon: Icon(Icons.more_horiz),
            label: '其他',
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
