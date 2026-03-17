import 'package:flutter/material.dart';
import 'package:woo_tcg_deck/models/card_model.dart';
import 'package:woo_tcg_deck/models/deck_model.dart';
import 'package:woo_tcg_deck/services/card_repository.dart';
import 'package:woo_tcg_deck/services/deck_repository.dart';
import 'package:woo_tcg_deck/ui/widgets/card_list_item.dart';

class CardPickerPage extends StatefulWidget {
  final CardRepository cardRepo;
  final DeckRepository deckRepo;
  final Deck deck;

  const CardPickerPage({
    super.key,
    required this.cardRepo,
    required this.deckRepo,
    required this.deck,
  });

  @override
  State<CardPickerPage> createState() => _CardPickerPageState();
}

class _CardPickerPageState extends State<CardPickerPage> {
  List<TcgCard> _filteredCards = [];
  final _searchController = TextEditingController();

  String? _selectedSeason, _selectedType, _selectedPack, _selectedAttribute;
  int? _selectedCost;
  bool _isLimitedOnly = false;

  late final List<String> _packOptions;
  late final List<String> _attributeOptions;

  @override
  void initState() {
    super.initState();
    _filteredCards = widget.cardRepo.all;
    _packOptions = widget.cardRepo.getUniquePacks();
    _attributeOptions = widget.cardRepo.getUniqueAttributes();
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    setState(() {
      _filteredCards = widget.cardRepo.filter(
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

  void _addCardToDeck(TcgCard card) {
    final currentCount = widget.deck.counts[card.cardId] ?? 0;
    // 兼容 String 或 int 類型的 limit
    final limit = int.tryParse(card.limit.toString()) ?? 4; // 預設限制為4

    if (currentCount < limit) {
      widget.deckRepo.updateCount(widget.deck, card.cardId, 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已加入: ${card.name}'),
          duration: const Duration(seconds: 1),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已達上限: ${card.name} (限制: $limit)'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('選擇卡片')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜尋...',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
              ),
            ),
          ),
          ExpansionTile(
            title: const Text('篩選條件'),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    _buildDropdown<String>(hint: '季節', value: _selectedSeason, items: const ['春', '夏', '秋', '冬', '混合'], onChanged: (v) => setState(() {_selectedSeason = v; _applyFilters();})),
                    _buildDropdown<int>(hint: '費用', value: _selectedCost, items: List.generate(11, (i) => i), labelBuilder: (i) => i == 10 ? '10+' : '$i', onChanged: (v) => setState(() {_selectedCost = v; _applyFilters();})),
                    _buildDropdown<String>(hint: '種類', value: _selectedType, items: const ['場所', '怪異', '道具', '季節'], onChanged: (v) => setState(() {_selectedType = v; _applyFilters();})),
                    _buildDropdown<String>(hint: '卡包', value: _selectedPack, items: _packOptions, onChanged: (v) => setState(() {_selectedPack = v; _applyFilters();})),
                    _buildDropdown<String>(hint: '屬性', value: _selectedAttribute, items: _attributeOptions, onChanged: (v) => setState(() {_selectedAttribute = v; _applyFilters();})),
                  ],
                ),
              ),
              SwitchListTile(title: const Text('僅顯示限制卡'), value: _isLimitedOnly, onChanged: (v) => setState(() {_isLimitedOnly = v; _applyFilters();})),
              TextButton.icon(
                icon: const Icon(Icons.clear_all),
                label: const Text('清除所有篩選'),
                onPressed: () => setState(() {
                  _searchController.clear();
                  _selectedSeason = null; _selectedCost = null; _selectedType = null;
                  _selectedPack = null; _selectedAttribute = null; _isLimitedOnly = false;
                  _applyFilters();
                }),
              ),
            ],
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredCards.length,
              itemBuilder: (context, index) {
                final card = _filteredCards[index];
                return CardListItem(
                  card: card,
                  onTap: () => _addCardToDeck(card),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown<T>({ required String hint, required T? value, required List<T> items, required ValueChanged<T?> onChanged, String Function(T)? labelBuilder}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(8)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          hint: Text(hint),
          value: value,
          isDense: true,
          onChanged: onChanged,
          items: [
            DropdownMenuItem<T>(value: null, child: Text('全$hint', style: const TextStyle(color: Colors.grey))),
            ...items.map((item) => DropdownMenuItem<T>(value: item, child: Text(labelBuilder != null ? labelBuilder(item) : item.toString()))),
          ],
        ),
      ),
    );
  }
}