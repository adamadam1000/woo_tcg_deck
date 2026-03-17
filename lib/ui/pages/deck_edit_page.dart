import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:woo_tcg_deck/models/card_model.dart';
import 'package:woo_tcg_deck/models/deck_model.dart';
import 'package:woo_tcg_deck/services/card_repository.dart';
import 'package:woo_tcg_deck/services/deck_repository.dart';
import 'package:woo_tcg_deck/ui/pages/card_picker_page.dart';
import 'package:woo_tcg_deck/ui/widgets/card_list_item.dart';

class DeckEditPage extends StatefulWidget {
  final Deck deck;
  final DeckRepository deckRepo;
  final CardRepository cardRepo;

  const DeckEditPage({
    super.key,
    required this.deck,
    required this.deckRepo,
    required this.cardRepo,
  });

  @override
  State<DeckEditPage> createState() => _DeckEditPageState();
}

class _DeckEditPageState extends State<DeckEditPage> {
  late Deck _currentDeck;

  @override
  void initState() {
    super.initState();
    _currentDeck = widget.deck;
  }

  void _refreshDeck() {
    // DeckRepository holds the single source of truth. Find the latest version.
    setState(() {
      _currentDeck = widget.deckRepo.all.firstWhere((d) => d.name == _currentDeck.name, orElse: () => _currentDeck);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardsInDeck = _currentDeck.counts.entries
        .map((entry) {
          final card = widget.cardRepo.all.firstWhereOrNull((c) => c.cardId == entry.key);
          return card != null ? MapEntry(card, entry.value) : null;
        })
        .whereType<MapEntry<TcgCard, int>>()
        .toList()
      ..sort((a, b) => a.key.cardId.compareTo(b.key.cardId));

    final totalCards = cardsInDeck.fold<int>(0, (sum, entry) => sum + entry.value);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_currentDeck.name),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.edit), text: '編輯'),
              Tab(icon: Icon(Icons.analytics), text: '分析'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Edit Tab
            ListView.builder(
              itemCount: cardsInDeck.length,
              itemBuilder: (context, index) {
                final entry = cardsInDeck[index];
                return CardListItem(
                  card: entry.key,
                  count: entry.value,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          widget.deckRepo.updateCount(_currentDeck, entry.key.cardId, -1).then((_) => _refreshDeck());
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          widget.deckRepo.updateCount(_currentDeck, entry.key.cardId, 1).then((_) => _refreshDeck());
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
            // Analysis Tab
            _buildAnalysisTab(cardsInDeck, totalCards),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.add),
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CardPickerPage(
                  cardRepo: widget.cardRepo,
                  deckRepo: widget.deckRepo,
                  deck: _currentDeck,
                ),
              ),
            );
            _refreshDeck(); // Refresh after returning from picker
          },
        ),
      ),
    );
  }

  Widget _buildAnalysisTab(List<MapEntry<TcgCard, int>> cardsInDeck, int totalCards) {
    // Cost Distribution
    final Map<int, int> costCounts = {};
    for (var entry in cardsInDeck) {
      costCounts.update(entry.key.cost, (value) => value + entry.value, ifAbsent: () => entry.value);
    }
    final costRods = List.generate(11, (i) {
      final cost = i;
      final count = costCounts[cost] ?? 0;
      return BarChartGroupData(x: cost, barRods: [BarChartRodData(toY: count.toDouble(), color: Colors.blue, width: 16)]);
    });

    // Season Distribution
    final Map<String, int> seasonCounts = {'春': 0, '夏': 0, '秋': 0, '冬': 0};
    for (var entry in cardsInDeck) {
      for (var char in entry.key.season.runes) {
        final seasonChar = String.fromCharCode(char);
        if (seasonCounts.containsKey(seasonChar)) {
          seasonCounts.update(seasonChar, (value) => value + entry.value);
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('總卡牌數: $totalCards', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('季節分佈: 春:${seasonCounts['春']} / 夏:${seasonCounts['夏']} / 秋:${seasonCounts['秋']} / 冬:${seasonCounts['冬']}', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 24),
          Text('費用分佈', style: Theme.of(context).textTheme.titleLarge),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barGroups: costRods,
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) => Text(value.toInt() == 10 ? '10+' : value.toInt().toString()))),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: true),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('季節分佈圖', style: Theme.of(context).textTheme.titleLarge),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barGroups: [
                  _buildSeasonBar(0, '春', seasonCounts['春']!, Colors.pink),
                  _buildSeasonBar(1, '夏', seasonCounts['夏']!, Colors.green),
                  _buildSeasonBar(2, '秋', seasonCounts['秋']!, Colors.brown),
                  _buildSeasonBar(3, '冬', seasonCounts['冬']!, Colors.lightBlue),
                ],
                 titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) {
                    const style = TextStyle(fontWeight: FontWeight.bold, fontSize: 14);
                    Widget text;
                    switch (value.toInt()) {
                      case 0: text = const Text('春', style: style); break;
                      case 1: text = const Text('夏', style: style); break;
                      case 2: text = const Text('秋', style: style); break;
                      case 3: text = const Text('冬', style: style); break;
                      default: text = const Text('', style: style); break;
                    }
                    return SideTitleWidget(axisSide: meta.axisSide, child: text);
                  })),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                 borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildSeasonBar(int x, String label, int count, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [BarChartRodData(toY: count.toDouble(), color: color, width: 30)],
    );
  }
}