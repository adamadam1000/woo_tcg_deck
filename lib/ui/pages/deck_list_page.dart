import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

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
          // ✅ 匯入：短按開啟匯入介面，長按觸發隱藏更新功能
          GestureDetector(
            onTap: _openImportSheet,
            onLongPress: _importCardListCsv, // ⬅️ 隱藏功能
            child: const Padding(
              padding: EdgeInsets.all(8.0),
              child: Icon(Icons.download),
            ),
          ),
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
                        tooltip: '分享',
                        icon: const Icon(Icons.share),
                        onPressed: () => _openShareSheet(d),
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

  // ===== 分享 =====
  void _openShareSheet(Deck d) {
    final jsonStr = widget.repo.exportDeck(d);
    final link = widget.repo.exportDeckLink(d);
    final base64 = widget.repo.exportDeckBase64(d);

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
                _showQrDialog(
                  title: '牌組 QR Code',
                  data: base64,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ===== 匯入 =====
  void _openImportSheet() {
    final pasteCtl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            top: 12,
          ),
          child: DefaultTabController(
            length: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TabBar(tabs: [
                  Tab(text: '貼上文字/連結'),
                  Tab(text: '掃描 QR'),
                ]),
                SizedBox(
                  height: 360,
                  child: TabBarView(
                    children: [
                      // 貼上
                      Column(
                        children: [
                          const SizedBox(height: 12),
                          TextField(
                            controller: pasteCtl,
                            maxLines: 8,
                            decoration: const InputDecoration(
                              hintText: '貼上 JSON / Base64 / Link（woo://import?d=...）',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              FilledButton.icon(
                                onPressed: () async {
                                  final s = pasteCtl.text.trim();
                                  if (s.isEmpty) return;
                                  final added = await widget.repo.importDeckQr(s);
                                  if (added == null) {
                                    _toast('匯入失敗，格式不正確');
                                    return;
                                  }
                                  if (mounted) {
                                    setState(() {});
                                    _toast('已匯入：${added.name}');
                                    Navigator.pop(context);
                                  }
                                },
                                icon: const Icon(Icons.download_done),
                                label: const Text('自動解析並匯入'),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                                  pasteCtl.text = (data?.text ?? '').trim();
                                },
                                icon: const Icon(Icons.content_paste),
                                label: const Text('貼上'),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // ✅ 隱藏卡表更新功能（長按觸發）
                          GestureDetector(
                            onLongPress: _importCardListCsv,
                            child: const Text(
                              '📁 匯入卡表更新（長按觸發）',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                      // 掃描
                      Column(
                        children: [
                          const SizedBox(height: 8),
                          const Text('將對準 QR Code 進行匯入'),
                          const SizedBox(height: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: MobileScanner(
                                onDetect: (capture) async {
                                  final codes = capture.barcodes;
                                  for (final bc in codes) {
                                    final raw = bc.rawValue;
                                    if (raw == null || raw.isEmpty) continue;
                                    final added = await widget.repo.importDeckQr(raw);
                                    if (added != null && mounted) {
                                      setState(() {});
                                      _toast('已匯入：${added.name}');
                                      Navigator.pop(context);
                                      break;
                                    }
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===== 共用：文案對話框 =====
  void _showTextDialog(String title, String content, {List<Widget> extraActions = const []}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 500,
          child: SelectableText(content),
        ),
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

  // ===== 共用：QR 對話框 =====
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

  // ===== 隱藏功能：更新 CardList =====
  Future<void> _importCardListCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.isEmpty) return;

      final picked = File(result.files.single.path!);
      final name = result.files.single.name;

      if (name != 'CardList_updata.csv') {
        _toast('❌ 檔名需為 CardList_updata.csv');
        return;
      }

      final appDir = await getApplicationDocumentsDirectory();
      final destPath = '${appDir.path}/CardList.csv';
      await picked.copy(destPath);

      _toast('✅ 卡表已更新為新版 CardList.csv');
    } catch (e) {
      _toast('更新失敗：$e');
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
