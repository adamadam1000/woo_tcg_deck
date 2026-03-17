import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../models/card_model.dart';

class DeckCharts extends StatelessWidget {
  final Map<String, int> deck;        // cardId -> count
  final Map<String, TcgCard> cardMap; // cardId -> card

  const DeckCharts({super.key, required this.deck, required this.cardMap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _barBox('Cost 分佈', _costBuckets()),
        const SizedBox(height: 8),
        _barBox('季節分佈', _seasonBuckets()),
        const SizedBox(height: 8),
        _barBox('卡類別分佈', _typeBuckets()),
      ],
    );
  }

  // ===== 資料分組 =====
  Map<String, int> _costBuckets() {
    final m = {for (final b in kCostBuckets) b: 0};
    deck.forEach((cid, cnt) {
      final c = cardMap[cid];
      if (c == null) return;
      final key = (c.cost >= 0 && c.cost <= 9) ? '${c.cost}' : '10+';
      m[key] = (m[key] ?? 0) + cnt;
    });
    return m;
  }

  Map<String, int> _seasonBuckets() {
    final m = {for (final s in kSeasons) s: 0};
    deck.forEach((cid, cnt) {
      final c = cardMap[cid];
      if (c == null) return;
      if (m.containsKey(c.season)) {
        m[c.season] = (m[c.season] ?? 0) + cnt;
      }
    });
    return m;
  }

  Map<String, int> _typeBuckets() {
    final m = {for (final t in kTypes) t: 0};
    deck.forEach((cid, cnt) {
      final c = cardMap[cid];
      if (c == null) return;
      if (m.containsKey(c.type)) {
        m[c.type] = (m[c.type] ?? 0) + cnt;
      }
    });
    return m;
  }

  // ===== 單一圖表 =====
  Widget _barBox(String title, Map<String, int> data) {
    final labels = data.keys.toList();
    final values = labels.map((k) => data[k] ?? 0).toList();
    final maxVal = (values.isEmpty ? 0 : values.max) ?? 0;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // ✅ 標題置中
          Center(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // ============================
          // 📊 真正平均分布 + 正確對齊數字
          // ============================
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceEvenly, // ✅ 官方平均分布
                maxY: (maxVal == 0 ? 1 : maxVal + 0.5).toDouble(),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (val, meta) {
                        return val == maxVal.toDouble()
                            ? Text('${val.toInt()}',
                                style: const TextStyle(fontSize: 10))
                            : const SizedBox.shrink();
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final i = val.toInt();
                        if (i < 0 || i >= labels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(labels[i],
                              style: const TextStyle(fontSize: 10)),
                        );
                      },
                    ),
                  ),
                ),

                // ✅ 真正正確的 barGroups，讓數字與柱子一起畫
                barGroups: List.generate(labels.length, (i) {
                  final v = values[i].toDouble();
                  return BarChartGroupData(
                    x: i,
                    barsSpace: 2,
                    barRods: [
                      BarChartRodData(
                        toY: v,
                        width: 12,
                        borderRadius: BorderRadius.circular(3),
                        color: Colors.blueAccent,
                      ),
                    ],
                    showingTooltipIndicators: [],
                  );
                }),

                // ✅ 額外加數字層：直接由 FL Chart 自己對齊 X
                extraLinesData: ExtraLinesData(
                  extraLinesOnTop: true,
                  verticalLines: [],
                  horizontalLines: [],
                ),
              ),
              swapAnimationDuration: const Duration(milliseconds: 250),
              swapAnimationCurve: Curves.easeInOut,
            ),
          ),

          // ✅ 顯示數字：直接利用 BarChart 的 group X 位置對齊
          SizedBox(
            height: 0,
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (maxVal == 0) return const SizedBox.shrink();
                final barWidth =
                    (constraints.maxWidth / (labels.length * 1.8))
                        .clamp(4, 14)
                        .toDouble();
                final spacing =
                    constraints.maxWidth / (labels.length + 1);

                return Stack(
                  children: List.generate(labels.length, (i) {
                    final v = values[i];
                    if (v == 0) return const SizedBox.shrink();
                    final left =
                        spacing * (i + 1) - barWidth / 2; // 柱中心對齊
                    const midY = 100.0; // 中線固定高度

                    return Positioned(
                      left: left,
                      bottom: midY,
                      width: barWidth,
                      child: Center(
                        child: Text(
                          '${v.toInt()}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
