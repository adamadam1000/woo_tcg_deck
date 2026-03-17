import 'package:flutter/material.dart';
import 'package:woo_tcg_deck/models/card_model.dart';
import 'package:woo_tcg_deck/services/card_repository.dart';

class CardListTabPage extends StatefulWidget {
  final CardRepository repo;
  const CardListTabPage({super.key, required this.repo});

  @override
  State<CardListTabPage> createState() => _CardListTabPageState();
}

class _CardListTabPageState extends State<CardListTabPage> {
  List<TcgCard> _filteredCards = [];
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // 初始顯示所有卡片
    _filteredCards = widget.repo.all;
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.removeListener(_applyFilters);
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    setState(() {
      _filteredCards = widget.repo.filter(
        keyword: _searchController.text,
        // TODO: 增加更多 UI 控制項來設定 type, season, cost 等篩選條件
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('卡表'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜尋 ID, 名稱, 能力...',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
              ),
            ),
          ),
          // TODO: 在此處加入更多篩選器 UI (例如 Dropdown, Chips)
          Expanded(
            child: _filteredCards.isEmpty
                ? const Center(child: Text('找不到符合條件的卡片'))
                : ListView.builder(
                    itemCount: _filteredCards.length,
                    itemBuilder: (context, index) {
                      final card = _filteredCards[index];
                      return ListTile(
                        title: Text('${card.name} [${card.cardId}]'),
                        subtitle: Text(
                          '類型: ${card.type} / 費用: ${card.cost} / 季節: ${card.season}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () {
                          // 點擊後顯示卡片詳細資訊
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(card.name),
                              content: SingleChildScrollView(
                                child: ListBody(
                                  children: <Widget>[
                                    Text('ID: ${card.cardId}'),
                                    Text('類型: ${card.type}'),
                                    Text('費用: ${card.cost}'),
                                    Text('季節: ${card.season}'),
                                    Text('屬性: ${card.attribute}'),
                                    Text('限制: ${card.limit}'),
                                    const SizedBox(height: 8),
                                    const Text('能力:', style: TextStyle(fontWeight: FontWeight.bold)),
                                    Text(card.ability),
                                  ],
                                ),
                              ),
                              actions: <Widget>[
                                TextButton(
                                  child: const Text('關閉'),
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
