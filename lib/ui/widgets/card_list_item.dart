import 'package:flutter/material.dart';
import 'package:woo_tcg_deck/models/card_model.dart';

class CardListItem extends StatelessWidget {
  final TcgCard card;
  final int count;
  final VoidCallback? onTap;
  final Widget? trailing;

  const CardListItem({
    super.key,
    required this.card,
    this.onTap,
    this.trailing,
    this.count = 0,
  });

  // Helper to get decoration based on season
  BoxDecoration _getCardBackground() {
    final seasons = card.season.runes.map((i) => String.fromCharCode(i)).toList();
    final seasonColors = {
      '春': Colors.pink.shade50,
      '夏': Colors.green.shade50,
      '秋': Colors.brown.shade100,
      '冬': Colors.lightBlue.shade50,
    };

    if (seasons.length > 1) {
      final colors = seasons
          .map((s) => seasonColors[s])
          .where((c) => c != null)
          .cast<Color>()
          .toList();
      if (colors.isEmpty) return BoxDecoration(color: Colors.grey.shade200);
      return BoxDecoration(
        gradient: LinearGradient(
          colors: colors.length > 1 ? colors : [colors.first, colors.first],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      );
    } else {
      return BoxDecoration(
        color: seasonColors[card.season] ?? Colors.grey.shade200,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade400, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: _getCardBackground(),
          child: ListTile(
            title: Text('${card.name} [${card.cardId}]'),
            subtitle: Text(
              '類型: ${card.type} / 費用: ${card.cost} / 季節: ${card.season}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: trailing,
            leading: count > 0
                ? CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: Text(
                      'x$count',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}