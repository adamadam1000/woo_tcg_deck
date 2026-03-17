import 'package:flutter/material.dart';
import 'package:woo_tcg_deck/models/card_model.dart';
import 'package:woo_tcg_deck/services/card_repository.dart';
import 'package:woo_tcg_deck/ui/widgets/card_list_item.dart';

class CardListTabPage extends StatefulWidget {
  final CardRepository repo;
  const CardListTabPage({super.key, required this.repo});

  @override
  State<CardListTabPage> createState() => _CardListTabPageState();
}

class _CardListTabPageState extends State<CardListTabPage> {
  List<TcgCard> _filteredCards = [];
  final _searchController = TextEditingController();

  // 篩選狀態
  String? _selectedSeason;
  int? _selectedCost;
  String? _selectedType;
  String? _selectedPack;
  String? _selectedAttribute;
  bool _isLimitedOnly = false;

  // Filter options
  late final List<String> _packOptions;
  late final List<String> _attributeOptions;

  @override
  void initState() {
    super.initState();
    // 初始顯示所有卡片
    _filteredCards = widget.repo.all;
    // 載入篩選選項
    _packOptions = widget.repo.getUniquePacks();
    _attributeOptions = widget.repo.getUniqueAttributes();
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
        season: _selectedSeason ?? '',
        type: _selectedType,
        exactCost: (_selectedCost != null && _selectedCost! < 10) ? _selectedCost : null,
        costAbove10: _selectedCost == 10,
        pack: _selectedPack,
        attribute: _selectedAttribute ?? '',
        isLimited: _isLimitedOnly,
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

          // 可收合的篩選區塊
          ExpansionTile(
            title: const Text('篩選條件'),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    _buildDropdown<String>(
                      hint: '季節',
                      value: _selectedSeason,
                      items: const ['春', '夏', '秋', '冬', '混合'],
                      onChanged: (val) => setState(() {
                        _selectedSeason = val;
                        _applyFilters();
                      }),
                    ),
                    _buildDropdown<int>(
                      hint: '費用',
                      value: _selectedCost,
                      items: List.generate(11, (i) => i), // 0-10
                      labelBuilder: (i) => i == 10 ? '10+' : '$i',
                      onChanged: (val) => setState(() {
                        _selectedCost = val;
                        _applyFilters();
                      }),
                    ),
                    _buildDropdown<String>(
                      hint: '種類',
                      value: _selectedType,
                      items: const ['場所', '怪異', '道具', '季節'],
                      onChanged: (val) => setState(() {
                        _selectedType = val;
                        _applyFilters();
                      }),
                    ),
                    _buildDropdown<String>(
                      hint: '卡包',
                      value: _selectedPack,
                      items: _packOptions,
                      onChanged: (val) => setState(() {
                        _selectedPack = val;
                        _applyFilters();
                      }),
                    ),
                    _buildDropdown<String>(
                      hint: '屬性',
                      value: _selectedAttribute,
                      items: _attributeOptions,
                      onChanged: (val) => setState(() {
                        _selectedAttribute = val;
                        _applyFilters();
                      }),
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                title: const Text('僅顯示限制卡'),
                value: _isLimitedOnly,
                onChanged: (val) {
                  setState(() {
                    _isLimitedOnly = val;
                    _applyFilters();
                  });
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.clear_all),
                label: const Text('清除所有篩選'),
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _selectedSeason = null;
                    _selectedCost = null;
                    _selectedType = null;
                    _selectedPack = null;
                    _selectedAttribute = null;
                    _isLimitedOnly = false;
                    _applyFilters();
                  });
                },
              ),
            ],
          ),

          Expanded(
            child: _filteredCards.isEmpty
                ? const Center(child: Text('找不到符合條件的卡片'))
                : ListView.builder(
                    itemCount: _filteredCards.length,
                    itemBuilder: (context, index) {
                      final card = _filteredCards[index];
                      return CardListItem(
                        card: card,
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
                                    Text('限制: ${card.limit > 0 ? "限用 ${card.limit} 張" : "無限制"}'),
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

  // 輔助建構 Dropdown 的函式
  Widget _buildDropdown<T>({
    required String hint,
    required T? value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
    String Function(T)? labelBuilder,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          hint: Text(hint),
          value: value,
          isDense: true,
          onChanged: onChanged,
          items: [
            DropdownMenuItem<T>(
              value: null,
              child: Text('全$hint', style: const TextStyle(color: Colors.grey)),
            ),
            ...items.map((item) {
              return DropdownMenuItem<T>(
                value: item,
                child: Text(labelBuilder != null ? labelBuilder(item) : item.toString()),
              );
            }),
          ],
        ),
      ),
    );
  }
}
