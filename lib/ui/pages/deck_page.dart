import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/card_model.dart';
import '../../models/deck_model.dart';
import '../../services/deck_repository.dart';
import '../widgets/charts.dart';

class DeckPage extends StatefulWidget {
  final Deck deck;
  final Map<String, TcgCard> cardMap;
  final DeckRepository repo;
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
  final Map<String, bool> _open = {};

  Future<void> _changeAndSave(String cid, int delta) async {
    await widget.repo.updateCount(widget.deck, cid, delta);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.deck.counts.entries.sorted((a, b) => a.key.compareTo(b.key)).toList();
    final problem = _checkProblems();

    return Column(
      children: [
        _header(problem.summary),
        Expanded(
          child: _deckTable(context, rows, problemIds: problem.problemIds),
        ),
      ],
    );
  }

  Widget _header(String summary) {
    final problem = _checkProblems();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 第一列：張數與錯誤摘要
          Row(
            children: [
              Text(
                '總張數：${widget.deck.total}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showProblemDialog(problem.fullSummary),
                  child: Text(
                    summary,
                    style: TextStyle(
                      color: summary.contains('❌')
                          ? Colors.redAccent
                          : Colors.green.shade700,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline, // ✅ 可點擊提示
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 第二列：功能按鈕群組
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              /*OutlinedButton.icon(
                onPressed: widget.onCheck,
                icon: const Icon(Icons.rule),
                label: const Text('檢查'),
              ),*/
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
              FilledButton.icon(
                icon: const Icon(Icons.bar_chart),
                label: const Text('統計'),
                onPressed: () => _openChartPanel(context),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('分享'),
                onPressed: _openShareSheet,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 右側滑出 Chart Panel（MTG Arena 風）
  void _openChartPanel(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "ChartsPanel",
      barrierColor: Colors.black54,
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final slide = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim1, curve: Curves.easeOut));
        return SlideTransition(
          position: slide,
          child: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 320,
              child: Material(
                elevation: 12,
                color: Theme.of(context).scaffoldBackgroundColor,
                child: ChartPanel(
                  deck: widget.deck,
                  cardMap: widget.cardMap,
                  onClose: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openShareSheet() {
    final jsonStr = widget.repo.exportDeck(widget.deck);
    final link = widget.repo.exportDeckLink(widget.deck);
    final base64 = widget.repo.exportDeckBase64(widget.deck);

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.text_snippet_outlined),
              title: const Text('JSON 文字'),
              onTap: () {
                Navigator.pop(context);
                _showTextDialog('JSON 文字', jsonStr);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('分享連結（Base64 Link）'),
              onTap: () {
                Navigator.pop(context);
                _showTextDialog('分享連結', link, extraActions: [
                  TextButton.icon(
                    onPressed: () => Share.share(link),
                    icon: const Icon(Icons.ios_share),
                    label: const Text('系統分享'),
                  )
                ]);
              },
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_2),
              title: const Text('顯示 QR Code'),
              subtitle: const Text('對方掃描即可匯入（離線可用）'),
              onTap: () {
                Navigator.pop(context);
                _showQrDialog(title: '牌組 QR Code', data: base64);
              },
            ),
          ],
        ),
      ),
    );
  }

  // 共用：文案對話框
  void _showTextDialog(String title, String content, {List<Widget> extraActions = const []}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SizedBox(width: 500, child: SelectableText(content)),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: content));
              _toast('已複製到剪貼簿');
            },
            icon: const Icon(Icons.copy),
            label: const Text('複製'),
          ),
          ...extraActions,
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }

  // 共用：QR 對話框
  void _showQrDialog({required String title, required String data}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 280,
          height: 280,
          child: Center(
            child: QrImageView(
              data: data,
              size: 240,
              version: QrVersions.auto,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: data));
              _toast('已複製內容（可轉貼）');
            },
            child: const Text('複製內容'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }

  /// Deck 卡列表
  /// Deck 卡列表（新版格式：季節|費用|卡名|效果|-數量+）
  Widget _deckTable(
    BuildContext context,
    List<MapEntry<String, int>> rows, {
    Set<String>? problemIds,
  }) {
    const small = TextStyle(fontSize: 13);
    const seasonColors = {
      '春': Color(0xFFFF77AA), // 粉紅
      '夏': Color(0xFF33AA33), // 綠
      '秋': Color(0xFFAA7733), // 棕
      '冬': Color(0xFF3399FF), // 淺藍
    };

    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListView.separated(
        itemCount: rows.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final e = rows[i];
          final c = widget.cardMap[e.key];
          final cnt = e.value;
          final name = c?.name ?? '(不存在的卡號)';
          final type = c?.type ?? '';
          final ability = c?.ability ?? '';
          final season = c?.season ?? '';
          final cost = c?.cost ?? 0;
          final seasonColor = seasonColors[season] ?? Colors.black54;
          final isBad = (problemIds?.contains(e.key) ?? false);
          final bgColor = isBad
              ? const Color(0xFFFFCCCC)
              : Color(typeColors[type] ?? 0xFFFFFFFF);

          // 展開狀態
          final opened = _open[e.key] ?? false;
          final hasAbility = ability.isNotEmpty;

          return Container(
            color: bgColor,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 季節（置中）
                SizedBox(
                  width: 48,
                  child: Center(
                    child: Text(
                      season,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20, // 🔹季節字體大小
                        color: seasonColor,
                      ),
                    ),
                  ),
                ),
                // 費用（置中）
                SizedBox(
                  width: 40,
                  child: Center(
                    child: Text(
                      cost.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20, // 🔹費用字體稍大以凸顯
                      ),
                    ),
                  ),
                ),
                // 卡名與效果
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (hasAbility) {
                        setState(() => _open[e.key] = !opened);
                      }
                    },
                    onLongPress: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text(name),
                          content: Text(
                              ability.isNotEmpty ? ability : "（無效果）"),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (hasAbility)
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 150),
                            crossFadeState: opened
                                ? CrossFadeState.showSecond
                                : CrossFadeState.showFirst,
                            firstChild: Text(
                              ability,
                              style: small,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            secondChild: Text(
                              ability,
                              style: small,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // - 數量 +
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: '－1',
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      onPressed: () => _changeAndSave(e.key, -1),
                    ),
                    Text(
                      '$cnt',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      tooltip: '＋1',
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      onPressed: () => _changeAndSave(e.key, 1),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }



  _ProblemResult _checkProblems() {
    final ids = <String>{};
    final msgs = <String>[];

    if (widget.deck.total < 40) {
      msgs.add('❌ 牌組未達 40 張（目前 ${widget.deck.total}）');
    }

    widget.deck.counts.forEach((cid, cnt) {
      final c = widget.cardMap[cid];
      if (c == null) {
        msgs.add('❌ 卡號 $cid 不存在於卡池');
        ids.add(cid);
      } else if (cnt > c.limit) {
        msgs.add('❌ ${c.name} × $cnt，超過上限 ${c.limit}');
        ids.add(cid);
      }
    });

    if (msgs.isEmpty) msgs.add('✅ 無異常');
    final summary = msgs.take(3).join('；') + (msgs.length > 3 ? ' …' : '');
    final full = msgs.join('\n');
    return _ProblemResult(ids, summary, full);
  }


  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showProblemDialog(String fullSummary) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('🔍 牌組檢查結果'),
        content: SingleChildScrollView(
          child: Text(
            fullSummary,
            style: const TextStyle(height: 1.5),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }



}




class _ProblemResult {
  final Set<String> problemIds;
  final String summary;
  final String fullSummary;
  _ProblemResult(this.problemIds, this.summary, this.fullSummary);
}

/// 右側滑出 Panel（chart）
class ChartPanel extends StatelessWidget {
  final Deck deck;
  final Map<String, TcgCard> cardMap;
  final VoidCallback onClose;

  const ChartPanel({
    super.key,
    required this.deck,
    required this.cardMap,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppBar(
          title: const Text("統計"),
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: onClose,
            ),
          ],
        ),
        Expanded(
          child: DeckCharts(
            deck: deck.counts,
            cardMap: cardMap,
          ),
        ),
      ],
    );
  }
}
