import 'package:flutter/material.dart';
import '../../models/deck_model.dart';
import '../../services/deck_repository.dart';

class DeckListPage extends StatefulWidget {
  final DeckRepository repo;
  final void Function(Deck deck) onLoad;

  const DeckListPage({
    super.key,
    required this.repo,
    required this.onLoad,
  });

  @override
  State<DeckListPage> createState() => _DeckListPageState();
}

class _DeckListPageState extends State<DeckListPage> {
  @override
  Widget build(BuildContext context) {
    final decks = widget.repo.all;

    return Scaffold(
      appBar: AppBar(
        title: const Text('牌組管理'),
        actions: [
          IconButton(
            tooltip: "新增牌組",
            icon: const Icon(Icons.add),
            onPressed: () async {
              final name = await _inputDialog(context, '新建牌組名稱');
              if (name != null && name.trim().isNotEmpty) {
                await widget.repo.create(name.trim());
                setState(() {});
              }
            },
          ),
        ],
      ),
      body: decks.isEmpty
          ? const Center(child: Text("尚無牌組"))
          : ListView.separated(
              itemCount: decks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final d = decks[i];
                return ListTile(
                  title: Text(d.name),
                  subtitle: Text("共 ${d.total} 張卡"),
                  onTap: () => widget.onLoad(d),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: '匯出 / 分享',
                        icon: const Icon(Icons.share),
                        onPressed: () {
                          final s = widget.repo.exportDeck(d);
                          _showShare(context, s);
                        },
                      ),
                      IconButton(
                        tooltip: '重新命名',
                        icon: const Icon(Icons.edit),
                        onPressed: () async {
                          final newName = await _inputDialog(
                            context,
                            '輸入新名稱',
                            defaultValue: d.name,
                          );
                          if (newName != null &&
                              newName.trim().isNotEmpty &&
                              newName.trim() != d.name) {
                            await widget.repo.rename(d, newName.trim());
                            setState(() {});
                          }
                        },
                      ),
                      IconButton(
                        tooltip: '複製',
                        icon: const Icon(Icons.copy),
                        onPressed: () async {
                          await widget.repo.clone(d);
                          setState(() {});
                        },
                      ),
                      IconButton(
                        tooltip: '刪除',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _confirmDelete(context, d),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Deck deck) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('刪除確認'),
        content: Text('確定刪除牌組「${deck.name}」？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('刪除'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await widget.repo.delete(deck);
      setState(() {});
    }
  }

  Future<String?> _inputDialog(
    BuildContext context,
    String title, {
    String defaultValue = '',
  }) async {
    final ctl = TextEditingController(text: defaultValue);

    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctl,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctl.text.trim()),
            child: const Text('確定'),
          ),
        ],
      ),
    );
  }

  void _showShare(BuildContext context, String s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('分享牌組'),
        content: SelectableText(s),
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
