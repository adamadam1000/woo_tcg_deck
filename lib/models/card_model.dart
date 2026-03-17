import 'pack_defs.dart';

/// ✅ TcgCard Model
class TcgCard {
  final String cardId;
  final String name;
  final String type;     // 場所/怪異/道具/季節
  final int cost;        // 0..10+
  final String season;   // 春/夏/秋/冬/空
  final String attribute;
  final String ability;
  final int limit;       // 預設 4
  final String pack;     // ✅ 卡包

  const TcgCard({
    required this.cardId,
    required this.name,
    required this.type,
    required this.cost,
    required this.season,
    required this.attribute,
    required this.ability,
    required this.limit,
    required this.pack,
  });

  /// ✅ CSV 解析
  factory TcgCard.fromCsvRow(List<String> row, Map<String,int> headerIndex) {
    String _get(String key) {
      final idx = headerIndex[key];
      if (idx == null || idx < 0 || idx >= row.length) return '';
      return row[idx].trim();
    }

    int parseInt(String s, {int def = 0}) {
      final v = int.tryParse(s.trim());
      return v ?? def;
    }

    // 容錯：Limit 空字串/nan 視為 4
    int normLimit(String s) {
      final ls = s.trim().toLowerCase();
      if (ls.isEmpty || ls == 'nan') return 4;
      return int.tryParse(ls) ?? 4;
    }

    return TcgCard(
      cardId: _get('CardID'),
      name: _get('Name'),
      type: _get('Type'),
      cost: parseInt(_get('Cost')),
      season: _get('Season'),
      attribute: _get('Attribute'),
      ability: _get('Ability'),
      limit: normLimit(_get('Limit')),
      pack: _get('CardID').split('-').first,   // ✅ 解析 pack
    );
  }
}

/// ✅ UI 擴充：包中文 / icon
extension TcgCardExt on TcgCard {
  /// 轉中文包名
  String get packZh => kPackNameZh[pack] ?? pack;

  /// 對應 icon path
  String? get packIcon => kPackIconPath[pack];
}

/// ✅ Seasons
const kSeasons = ['春','夏','秋','冬','無'];

/// ✅ Types
const kTypes   = ['場所','怪異','道具','季節'];

/// ✅ 費用 bucket
const kCostBuckets = [
  '0','1','2','3','4','5','6','7','8','9','10+'
];

/// ✅ 類別顏色
const typeColors = {
  '場所': 0xFFFFCCCC,
  '怪異': 0xFFE6CCFF,
  '季節': 0xFFFFFFCC,
  '道具': 0xFFEEEEEE,
};

