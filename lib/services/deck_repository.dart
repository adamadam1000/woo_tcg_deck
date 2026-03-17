import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/deck_model.dart';
import 'card_repository.dart';

class DeckRepository {
  static const _key = 'woo_decks';

  List<Deck> _decks = [];
  String? currentName;

  List<Deck> get all => List.unmodifiable(_decks);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _decks = [];
      return;
    }
    try {
      final list = jsonDecode(raw) as List;
      _decks = list.map((e) => Deck.fromJson(e)).toList();
    } catch (_) {
      _decks = [];
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final js = jsonEncode(_decks.map((d) => d.toJson()).toList());
    await prefs.setString(_key, js);
  }

  Future<void> create(String name) async {
    _decks.add(Deck(name: name));
    await _save();
  }

  Future<void> delete(Deck deck) async {
    _decks.remove(deck);
    await _save();
  }

  Future<void> rename(Deck deck, String newName) async {
    final idx = _decks.indexOf(deck);
    if (idx >= 0) {
      _decks[idx] = deck.copyWith(name: newName);
      await _save();
    }
  }

  Future<void> clone(Deck deck) async {
    var baseName = "${deck.name}-複製";
    var name = baseName;
    int i = 1;
    while (_decks.any((d) => d.name == name)) {
      name = "$baseName($i)";
      i++;
    }
    _decks.add(deck.copyWith(name: name));
    await _save();
  }

  Future<void> update(Deck deck) async {
    final idx = _decks.indexOf(deck);
    if (idx >= 0) {
      _decks[idx] = deck;
      await _save();
    }
  }

  Future<void> updateCount(Deck deck, String cid, int delta) async {
    final now = deck.counts[cid] ?? 0;
    final next = now + delta;
    if (next <= 0) {
      deck.counts.remove(cid);
    } else {
      deck.counts[cid] = next;
    }
    await update(deck);
  }

  /// --------------------------
  /// ✅ Export — JSON text
  /// --------------------------
  String exportDeck(Deck deck) {
    return jsonEncode(deck.toJson());
  }

  /// --------------------------
  /// ✅ Export Base64 — 可當 link 使用
  /// --------------------------
  String exportDeckBase64(Deck deck) {
    final jsonStr = exportDeck(deck);
    final bytes = utf8.encode(jsonStr);
    return base64UrlEncode(bytes);
  }

  /// --------------------------
  /// ✅ Export link
  /// 目前 local → 用 base64Url
  /// --------------------------
  String exportDeckLink(Deck deck) {
    final code = exportDeckBase64(deck);
    return "woo://import?d=$code";
  }

  /// --------------------------
  /// ✅ Import — JSON
  /// --------------------------
  Future<Deck?> importDeckJson(String jsonStr) async {
    try {
      final obj = jsonDecode(jsonStr);
      final d = Deck.fromJson(obj);
      return _addUniqueDeck(d);
    } catch (_) {
      return null;
    }
  }

  /// --------------------------
  /// ✅ Import Base64 link
  /// --------------------------
  Future<Deck?> importDeckBase64(String base64Str) async {
    try {
      final js = utf8.decode(base64Url.decode(base64Str));
      return importDeckJson(js);
    } catch (_) {
      return null;
    }
  }

  /// --------------------------
  /// ✅ Import QR (等同 Base64)
  /// --------------------------
  Future<Deck?> importDeckQr(String qrString) async {
    /// 假設 QR 內容 = base64 或 JSON
    if (qrString.startsWith("{")) {
      return importDeckJson(qrString);
    } else {
      return importDeckBase64(qrString);
    }
  }

  /// 將 deck 加到列表，並處理避重名
  Future<Deck?> _addUniqueDeck(Deck d) async {
    String name = d.name;
    int i = 1;
    while (_decks.any((x) => x.name == name)) {
      name = "${d.name}-複製$i";
      i++;
    }
    final newDeck = d.copyWith(name: name);
    _decks.add(newDeck);
    await _save();
    return newDeck;
  }
}
