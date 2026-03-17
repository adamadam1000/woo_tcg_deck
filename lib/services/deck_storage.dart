import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/deck_model.dart';

class DeckStorage {
  static const String defaultDeckName = 'default';
  static const String deckFileName = 'default.json';

  Future<Directory> _deckDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/decks');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _deckFile() async {
    final dir = await _deckDir();
    return File('${dir.path}/$deckFileName');
  }

  Future<Deck> loadDeck() async {
    try {
      final f = await _deckFile();
      if (await f.exists()) {
        final text = await f.readAsString();
        final j = jsonDecode(text);
        return Deck.fromJson(j);
      }
    } catch (_) {}
    return Deck(name: defaultDeckName);
  }

  Future<void> saveDeck(Deck deck) async {
    final f = await _deckFile();
    await f.writeAsString(jsonEncode(deck.toJson()));
  }

  Future<void> clearDeck() async {
    final f = await _deckFile();
    if (await f.exists()) await f.delete();
  }
}
