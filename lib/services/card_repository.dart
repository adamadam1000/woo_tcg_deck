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
    String id = '',
    String name = '',
    String season = '',
    String attribute = '',
    int? exactCost,
    String? pack,
    String ability = '',     // ✅ 新增
    String? type, // ✅ 新增：類型條件
    bool costAbove10 = false, // ✅ 新增

  }) {
    return _cards.where((c) {
      bool ok = true;

      if (id.isNotEmpty) {
        ok &= c.cardId.toLowerCase().contains(id.toLowerCase());
      }
      if (name.isNotEmpty) {
        ok &= c.name.toLowerCase().contains(name.toLowerCase());
      }
      if (season.isNotEmpty) {
        ok &= c.season.toLowerCase().contains(season.toLowerCase());
      }
      if (attribute.isNotEmpty) {
        ok &= c.attribute.toLowerCase().contains(attribute.toLowerCase());
      }
      if (ability.isNotEmpty) {
        ok &= c.ability.toLowerCase().contains(ability.toLowerCase());
      }
      if (type != null && type.isNotEmpty && !c.type.contains(type)) return false; // ✅ 加上這行

      if (exactCost != null) {
        ok &= c.cost == exactCost;
      }
      // ✅ pack 過濾
      if (pack != null && pack.isNotEmpty) {
        ok &= (c.pack == pack);
      }

      // ✅ 費用篩選邏輯
      if (costAbove10) {
        if (c.cost < 10) return false;
      } else if (exactCost != null) {
        if (c.cost != exactCost) return false;
      }

      return ok;
    }).toList();
  }

  /// ====== 從 CardID 推算卡包 ======
  /// ex： First-01 → First
  String _extractPack(String cid) {
    if (!cid.contains('-')) return '';
    return cid.split('-').first;
  }
}
