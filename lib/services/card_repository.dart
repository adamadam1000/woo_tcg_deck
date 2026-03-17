import 'dart:async';
import 'package:flutter/services.dart' show rootBundle;
import 'package:csv/csv.dart';
import '../models/card_model.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import '../models/card_model.dart';

extension CardRepositoryReload on CardRepository {
  /// 從 App 內部檔案（CardList.csv）重新載入
  Future<void> loadFromLocalFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      _cards = [];
      return;
    }

    final csvStr = await file.readAsString();
    final rows = const CsvToListConverter(
      eol: '\n',
      shouldParseNumbers: false,
    )
        .convert(csvStr)
        .map((r) => r.map((e) => e?.toString() ?? '').toList())
        .toList();

    if (rows.isEmpty) {
      _cards = [];
      return;
    }

    final header = rows.first.map((s) => s.toString().trim()).toList();
    final headerIndex = <String, int>{};
    for (int i = 0; i < header.length; i++) {
      headerIndex[header[i]] = i;
    }

    for (final req in [
      'CardID',
      'Name',
      'Type',
      'Cost',
      'Season',
      'Attribute',
      'Ability',
      'Limit',
    ]) {
      headerIndex.putIfAbsent(req, () => -1);
    }

    _cards = rows.skip(1).where((r) => r.isNotEmpty).map((r) {
      return TcgCard.fromCsvRow(r.cast<String>(), headerIndex);
    }).toList();
  }
}


class CardRepository {
  List<TcgCard> _cards = [];

  List<TcgCard> get all => _cards;

  /// 載入 Assets 內 CSV
  Future<void> loadFromAssetCsv(String assetPath) async {
    final csvStr = await rootBundle.loadString(assetPath);

    final rows = const CsvToListConverter(
      eol: '\n',
      shouldParseNumbers: false,
    )
        .convert(csvStr)
        .map((r) => r.map((e) => e?.toString() ?? '').toList())
        .toList();

    if (rows.isEmpty) {
      _cards = [];
      return;
    }

    // ====== 解析表頭 ======
    final header = rows.first.map((s) => s.toString().trim()).toList();
    final headerIndex = <String, int>{};

    for (int i = 0; i < header.length; i++) {
      headerIndex[header[i]] = i;
    }

    // 必要欄位容錯
    for (final req in [
      'CardID',
      'Name',
      'Type',
      'Cost',
      'Season',
      'Attribute',
      'Ability',
      'Limit',
    ]) {
      headerIndex.putIfAbsent(req, () => -1);
    }

    _cards = rows.skip(1).where((r) => r.isNotEmpty).map((r) {
      final card = TcgCard.fromCsvRow(r.cast<String>(), headerIndex);

      // ✅ 若 Model 沒帶 pack → 自動由 CardID 推出
      if (card.pack == null || card.pack!.isEmpty) {
      }

      return card;
    }).toList();
  }

  /// ====== 過濾 ======
  List<TcgCard> filter({
    String keyword = '',
    String season = '',
    String attribute = '',
    int? exactCost,
    String? pack,
    String? type,
    bool costAbove10 = false,
    bool isLimited = false,
  }) {
    return _cards.where((c) {
      // 關鍵字搜尋 (ID, Name, Ability 之間為 OR 關係)
      if (keyword.isNotEmpty) {
        final lowerKeyword = keyword.toLowerCase();
        final match = c.cardId.toLowerCase().contains(lowerKeyword) ||
            c.name.toLowerCase().contains(lowerKeyword) ||
            c.ability.toLowerCase().contains(lowerKeyword);
        if (!match) return false;
      }
 
      // 其他篩選條件 (AND 關係)
      if (season.isNotEmpty) {
        if (season == '混合') {
          // 混合：季節字串長度大於 1 (例如 "春夏", "春夏秋冬")
          if (c.season.length <= 1) return false;
        } else {
          // 單一季節：完全比對 (例如 "春")，不包含混合季節
          if (c.season != season) return false;
        }
      }
      if (attribute.isNotEmpty) {
        if (!c.attribute.toLowerCase().contains(attribute.toLowerCase())) return false;
      }
      if (type != null && type.isNotEmpty && !c.type.contains(type)) return false;
 
      // ✅ limit 過濾
      if (isLimited) {
        // 使用 toString() 以兼容 int 或 String 類型的 limit
        if (c.limit.toString().isEmpty || c.limit.toString() == '0') return false;
      }

      // ✅ pack 過濾
      if (pack != null && pack.isNotEmpty) {
        if (c.pack != pack) return false;
      }
 
      // ✅ 費用篩選邏輯
      if (costAbove10) {
        if (c.cost < 10) return false;
      } else if (exactCost != null) {
        if (c.cost != exactCost) return false;
      }

      return true;
    }).toList();
  }

  /// 取得所有卡包類型
  List<String> getUniquePacks() {
    final packs = _cards.map((c) => c.pack).where((p) => p != null && p.isNotEmpty).toSet();
    return packs.cast<String>().toList()..sort();
  }

  /// 取得所有屬性
  List<String> getUniqueAttributes() {
    // 屬性範例: "廃屋,人形", "廃集落,幽靈", "蟲,病"
    // 在此手動新增以確保順序和完整性，如果需要動態產生，請取消註解下面那行
    // final attributes = _cards.expand((c) => c.attribute.split(',')).where((a) => a.isNotEmpty && a.trim().isNotEmpty).toSet();
    // TODO: 在此處手動新增屬性
    final attributes = <String>{'廃屋', '人形', '廃集落', '幽靈', '神隱し', '廃別莊', '腐乱', '速攻', '怨靈', '廃旅館', '動物', '廃病院', '蟲', '火事', '逆境', '罪', '呪', '神秘', '廃神社', '狐面', '病', '陰', '死神', '神', '鎌', '灯火', '藁人形', '日本人形', '廃マンション', '胎內', '血液', '石像', '廃車', '妖怪', '廃設施', '牢獄', '幻', '古城', '鬼', '廃村', '靈場', '鏡', '蘇生', '人魚', '岬', '菌', '鮮明', '不屈', '古書', '溪谷', '大蛇', '七不思議', 'WBD', '視線', '事件', '怨念', '貓', '都市傳說', 'UMA', '樂器', '海', '災害', '廃門', 'おじさん', '噂', '虹', 'ゴリラ', '廃隧道', '樹木', '不吉', '鳥', '髑髏', 'からくり', '家屋', '電話', '無', '交通事故', '惡夢', '墓地', '犬族', '園', '花', '時計', '糧', '廢校', '花面の神', '寫真', 'SSS', '銃', '廢門'};
    return attributes.toList()..sort();
  }

  /// ====== 從 CardID 推算卡包 ======
  /// ex： First-01 → First
  String _extractPack(String cid) {
    if (!cid.contains('-')) return '';
    return cid.split('-').first;
  }
}
