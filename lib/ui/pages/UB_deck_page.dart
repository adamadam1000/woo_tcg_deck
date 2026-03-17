import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../../models/card_model.dart';
import '../../models/deck_model.dart';
import '../../services/deck_repository.dart';
import '../widgets/charts.dart';

class DeckPage extends StatefulWidget {
  final Deck deck;
  final Map<String, TcgCard> cardMap;
  final DeckRepository repo;        // ✅ 傳入 repo 用於即時儲存
  final VoidCallback onClear;
  final VoidCallback onCheck;

  const DeckPage({
    super.key,
    required this.deck,
    required this.cardMap,
    required this.repo,
    required this.onClear,
    required this.onCheck,
  });

  @override
  State<DeckPage> createState() => _DeckPageState();
}

class _DeckPageState extends State<DeckPage> {
  /// 卡片能力展開狀態
  final Map<String, bool> _open = {};

  /// ✅ 修改牌數並即時儲存
  Future<void> _changeAndSave(String cid, int delta) async {
    await widget.repo.updateCount(widget.deck, cid, delta);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.deck.counts.entries
        .sorted((a, b) => a.key.compareTo(b.key))
        .toList();

    final problem = _checkProblems();

    return LayoutBuilder(
      builder: (ctx, c) {
        /// ✅ 圖表 widget
        final chartWidget = FittedBox(
          fit: BoxFit.contain,  // 自動縮放
          child: SizedBox(
            width: 300,          // 限制最大寬
            child: DeckCharts(
              deck: widget.deck.counts,
              cardMap: widget.cardMap,
            ),
          ),
        );

        /// ✅ 寬螢幕：右側顯示
        final sideCharts = SizedBox(
          width: 320,
          child: chartWidget,
        );

        /// ✅ 手機：下方顯示
        final bottomCharts = SizedBox(
          height: 260,
          child: chartWidget,
        );

        final listArea = Expanded(
          child: _deckTable(context, rows, problemIds: problem.problemIds),
        );

        return Column(
          children: [
            _header(problem.summary),
            Expanded(
              child: Row(
                children: [
                  if (c.maxWidth >= 900) ...[
                    listArea,
                    const SizedBox(width: 8),
                    sideCharts,
                  ] else ...[
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: _deckTable(
                              context,
                              rows,
                              problemIds: problem.problemIds,
                            ),
                          ),
                          const SizedBox(height: 8),
                          bottomCharts,
                        ],
                      ),
                    )
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// ✅ Header（總張數 / 清空）
  Widget _header(String summary) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          Text(
            '總張數：${widget.deck.total}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: const Text('清空'),
            onPressed: () async {
              widget.deck.counts.clear();
              await widget.repo.update(widget.deck);
              widget.onClear();
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
    );
  }

  /// ✅ Deck Table（含能力展收）
  Widget _deckTable(
    BuildContext context,
    List<MapEntry<String, int>> rows, {
    Set<String>? problemIds,
  }) {
    const small = TextStyle(fontSize: 12);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(8),
      ),
      margin: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
      child: ListView.separated(
        itemCount: rows.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final e = rows[i];
          final c = widget.cardMap[e.key];
          final cnt = e.value;
          final name = c?.name ?? '(不存在的卡號)';
          final type = c?.type ?? '';
          final color = typeColors[type] ?? 0xFFFFFFFF;
          final opened = _open[e.key] ?? false;
          final hasAbility = (c?.ability ?? '').isNotEmpty;
          final isBad = (problemIds?.contains(e.key) ?? false);

          return Container(
            color: isBad ? const Color(0xFFFFCCCC) : Color(color),
            child: ListTile(
              dense: true,
              title: Text('${e.key} — $name', style: small),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '數量:$cnt  Limit:${c?.limit ?? 4}  費用:${c?.cost ?? 0}  季節:${c?.season ?? ''}',
                    style: small,
                  ),
                  if (opened && hasAbility) ...[
                    const SizedBox(height: 4),
                    Text(c!.ability, style: small),
                  ],
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '－1',
                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                    onPressed: () => _changeAndSave(e.key, -1),
                  ),
                  Text('$cnt', style: small),
                  IconButton(
                    tooltip: '＋1',
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    onPressed: () => _changeAndSave(e.key, 1),
                  ),
                ],
              ),

              /// ✅ 點擊 → 展開 / 收合
              onTap: () {
                if (!hasAbility) return;
                setState(() => _open[e.key] = !opened);
              },

              /// ✅ 長按 → 顯示能力
              onLongPress: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(name),
                    content: Text(c?.ability ?? '（查無此卡）'),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// ✅ 合法性檢查：>=40、limit 超標、卡號不存在
  _ProblemResult _checkProblems() {
    final ids = <String>{};
    final msgs = <String>[];

    if (widget.deck.total < 40) {
      msgs.add('❌ 牌組未達 40 張（目前 ${widget.deck.total}）');
    }

    widget.deck.counts.forEach((cid, cnt) {
      final c = widget.cardMap[cid];
      if (c == null) {
        msgs.add('❌ 卡號 $cid 不存在於 CardList');
        ids.add(cid);
      } else if (cnt > c.limit) {
        msgs.add('❌ ${c.name} × $cnt，超過上限 ${c.limit}');
        ids.add(cid);
      }
    });

    if (msgs.isEmpty) {
      msgs.add('✅ 無異常');
    }

    final summary = msgs.take(3).join('；') + (msgs.length > 3 ? ' …' : '');

    return _ProblemResult(ids, summary);
  }
}

class _ProblemResult {
  final Set<String> problemIds;
  final String summary;
  _ProblemResult(this.problemIds, this.summary);
}
