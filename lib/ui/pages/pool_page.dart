import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/card_model.dart';
import '../../models/pack_defs.dart';
import '../../services/card_repository.dart';
import 'package:flutter/services.dart' show rootBundle;

class PoolPage extends StatefulWidget {
  final CardRepository repo;
  final Map<String, int> deckCounts;
  final void Function(String cid, int delta) onChangeCount;

  const PoolPage({
    super.key,
    required this.repo,
    required this.deckCounts,
    required this.onChangeCount,
  });

  @override
  State<PoolPage> createState() => _PoolPageState();
}

class _PoolPageState extends State<PoolPage> {
  final _idCtl = TextEditingController();
  final _nameCtl = TextEditingController();
  final _costCtl = TextEditingController();
  final _seasonCtl = TextEditingController();
  final _attrCtl = TextEditingController();
  final _abilityCtl = TextEditingController();

  String? _pack;
  String? _type; // ✅ 新增：卡牌類型

  List<TcgCard> _view = [];
  bool gridMode = false;
  
  bool _filterExpanded = false; // ✅ 是否展開篩選列

  final Map<String, bool> _imageCache = {};

  @override
  void initState() {
    super.initState();
    _apply();
  }

  // 檢查圖檔是否存在（快取機制）
  Future<bool> _hasCardImage(String cardId) async {
    if (_imageCache.containsKey(cardId)) return _imageCache[cardId]!;
    final pathJpg = 'assets/cardimage/$cardId.jpg';
    final pathPng = 'assets/cardimage/$cardId.png';
    try {
      await rootBundle.load(pathJpg);
      _imageCache[cardId] = true;
      return true;
    } catch (_) {
      try {
        await rootBundle.load(pathPng);
        _imageCache[cardId] = true;
        return true;
      } catch (_) {
        _imageCache[cardId] = false;
        return false;
      }
    }
  }

  void _apply() {
    int? cost;
    bool costAbove10 = false;

    final costText = _costCtl.text.trim();
    if (costText.isNotEmpty) {
      if (costText == '10+') {
        costAbove10 = true;
      } else {
        cost = int.tryParse(costText);
      }
    }

    final r = widget.repo.filter(
      id: _idCtl.text.trim(),
      name: _nameCtl.text.trim(),
      season: _seasonCtl.text.trim(),
      attribute: _attrCtl.text.trim(),
      ability: _abilityCtl.text.trim(),
      exactCost: cost,
      pack: _pack,
      type: _type,
      costAbove10: costAbove10, // ✅ 新增參數
    );

    setState(() => _view = r);
  }


  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12);
    const seasonColors = {
      '春': Color(0xFFFF77AA),
      '夏': Color(0xFF33AA33),
      '秋': Color(0xFFAA7733),
      '冬': Color(0xFF3399FF),
    };
    return GestureDetector(
      behavior: HitTestBehavior.translucent, // ✅ 點擊空白區也能偵測
      onTap: _collapseFilters,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 篩選欄標題列
                GestureDetector(
                  onTap: () => setState(() => _filterExpanded = !_filterExpanded),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.filter_alt, color: Colors.blueGrey),
                        const SizedBox(width: 6),
                        Text(
                          _filterExpanded ? '隱藏篩選條件' : '顯示篩選條件',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        // 顯示目前篩選文字
                        Flexible(
                          child: Text(
                            _currentFilterSummary(),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 🔽 可摺疊內容區
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _boxField('CardID', _idCtl, onGo: _apply),
                        _boxField('名稱', _nameCtl, onGo: _apply),
                        _boxField('屬性', _attrCtl, onGo: _apply),
                        _boxField('效果', _abilityCtl, onGo: _apply),
                        _costDropdown(),      //費用
                        _seasonDropdown(),    //季節
                        _packDropdown(),      //卡包
                        _typeDropdown(),      //札類
                        FilledButton(onPressed: _apply, child: const Text('搜尋')),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                          ),
                          onPressed: _clearFilters,
                          child: const Text('清空篩選'),
                        ),
                        IconButton(
                          tooltip: gridMode ? '切換為列表顯示' : '切換為小卡顯示',
                          icon: Icon(gridMode ? Icons.view_list : Icons.grid_view),
                          onPressed: () => setState(() => gridMode = !gridMode),
                        ),
                      ],
                    ),
                  ),
                  crossFadeState: _filterExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 300),
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              thumbVisibility: true,         // ✅ 永遠顯示滾動條
              trackVisibility: true,         // ✅ 顯示滾動軌
              interactive: true,             // ✅ 可用滑鼠拖曳
              radius: const Radius.circular(8),
              thickness: 8,                  // ✅ 滾動條寬度
              child: gridMode
                  ? _buildGridMode(seasonColors)
                  : _buildListMode(seasonColors, small),
            ),
          ),
        ],
      )
    );
  }

  // ===== 列表模式 =====
  Widget _buildListMode(Map<String, Color> seasonColors, TextStyle small) {
    return ListView.builder(
      itemCount: _view.length,
      itemBuilder: (ctx, i) {
        final c = _view[i];
        final color = typeColors[c.type] ?? 0xFFFFFFFF;
        final cnt = widget.deckCounts[c.cardId] ?? 0;
        final seasonColor = seasonColors[c.season] ?? Colors.black54;
        final cardKey = GlobalKey();

        return Card(
          key: cardKey,               // ✅ 設定 key
          color: Color(color),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          elevation: 1.5,
          child: ListTile(
            dense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            leading: _packIcon(c),
            title: Text(
              '${c.cardId} — ${c.name}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 3),
                Text('卡包：${c.packZh}　類型：${c.type}', style: small),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      '費用：${c.cost}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '季節：${c.season}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: seasonColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (c.ability.isNotEmpty)
                  Text(
                    c.ability,
                    style: small,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: '－1',
                  onPressed: () => widget.onChangeCount(c.cardId, -1),
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                ),
                Text('$cnt',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold)),
                IconButton(
                  tooltip: '＋1',
                  onPressed: () => _tryAddCard(ctx, c, cardKey),
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                ),
              ],
            ),
            onTap: () => _tryAddCard(ctx, c, cardKey),
            onLongPress: () => _showCardDetail(c),
          ),
        );
      },
    );
  }

  // ===== 小卡模式（整張卡圖背景 + 動畫 + 新排版） =====
  Widget _buildGridMode(Map<String, Color> seasonColors) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      itemCount: _view.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (ctx, i) {
        final c = _view[i];
        final cnt = widget.deckCounts[c.cardId] ?? 0;
        final seasonColor = seasonColors[c.season] ?? Colors.white;
        final bgColor = Color(typeColors[c.type] ?? 0xFFCCCCCC);

        return FutureBuilder<bool>(
          future: _hasCardImage(c.cardId),
          builder: (context, snap) {
            final hasImage = snap.data ?? false;
            final cardImgPathJpg = 'assets/cardimage/${c.cardId}.jpg';
            final cardImgPathPng = 'assets/cardimage/${c.cardId}.png';
            final cardKey = GlobalKey();

            return GestureDetector(
              key: cardKey,
              onTap: () => _tryAddCard(ctx, c, cardKey),
              onLongPress: () => _showCardDetail(c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 3)
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    children: [
                      // ===== 背景圖 or 顏色 =====
                      hasImage
                          ? Image.asset(
                              cardImgPathJpg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Image.asset(
                                cardImgPathPng,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    Container(color: bgColor),
                              ),
                            )
                          : Container(color: bgColor),

                      // ===== 黑漸層遮罩（柔和版）=====
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black26,      // 原本黑54 → 改更淡
                              Colors.transparent,  // 中間透明
                              Colors.black45,      // 原本黑87 → 改中等透明
                            ],
                            stops: [0.0, 0.5, 1.0], // 拉長漸層範圍
                          ),
                        ),
                      ),

                      // ===== 文字層 =====
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // 🔝 上方：卡名 + 費用
                              Column(
                                children: [
                                  Text(
                                    c.name,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: seasonColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      shadows: const [
                                        Shadow(
                                            color: Colors.black87,
                                            offset: Offset(0, 1),
                                            blurRadius: 3)
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '費用：${c.cost}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      shadows: [
                                        Shadow(
                                            color: Colors.black,
                                            offset: Offset(0, 1),
                                            blurRadius: 3)
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              // 🔸 中間：效果文字
                              if (c.ability.isNotEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4.0),
                                  child: Text(
                                    c.ability,
                                    textAlign: TextAlign.center,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                      height: 1.2,
                                      shadows: [
                                        Shadow(
                                            color: Colors.black54,
                                            offset: Offset(0, 1),
                                            blurRadius: 2)
                                      ],
                                    ),
                                  ),
                                ),

                              const Spacer(),

                              // 🔻 下方：數量
                              Text(
                                '×$cnt',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                        color: Colors.black,
                                        offset: Offset(0, 1),
                                        blurRadius: 3)
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ✅ 點擊時播放放大閃爍動畫
  void _playAddAnimation(BuildContext context) {
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Center(
        child: AnimatedScale(
          duration: const Duration(milliseconds: 400),
          scale: 1.3,
          curve: Curves.easeOutBack,
          child: const Icon(Icons.add_circle, color: Colors.amber, size: 80),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 500), entry.remove);
  }

  // 卡片達上限時顯示灰色遮罩 + 提示文字
  void _flashLimitEffect(BuildContext context, GlobalKey cardKey) {
    final overlay = Overlay.of(context);
    final renderBox = cardKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: position.dx,
        top: position.dy,
        width: size.width,
        height: size.height,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 150),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.6), // ✅ 半透明遮罩
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '已達上限',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  shadows: [
                    Shadow(color: Colors.black54, offset: Offset(1, 1), blurRadius: 3),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);

    // 🔁 動畫淡出 + 自動移除
    Future.delayed(const Duration(milliseconds: 600), () {
      entry.markNeedsBuild();
    });
    Future.delayed(const Duration(milliseconds: 1000), entry.remove);
  }

  // ===== 詳細資料彈窗 =====
  void _showCardDetail(TcgCard c) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${c.name}（${c.cardId}）'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FutureBuilder<bool>(
                future: _hasCardImage(c.cardId),
                builder: (context, snap) {
                  if (snap.data == true) {
                    return Center(
                      child: Image.asset(
                        'assets/cardimage/${c.cardId}.jpg',
                        width: 200,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/cardimage/${c.cardId}.png',
                          width: 200,
                          fit: BoxFit.contain,
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              const SizedBox(height: 12),
              Text('卡包：${c.packZh}'),
              Text('類型：${c.type}'),
              Text('費用：${c.cost}'),
              Text('季節：${c.season}'),
              const Divider(),
              Text(c.ability.isEmpty ? '（無效果文字）' : c.ability),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('關閉'),
          )
        ],
      ),
    );
  }

  // ===== 卡包下拉 =====
  Widget _packDropdown() {
    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String?>(
        value: _pack,
        isDense: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: '卡包',
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('全部')),
          ...kPackNameZh.entries.map(
            (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
          ),
        ],
        onChanged: (v) {
          setState(() => _pack = v);
          _apply();
          _updateFilterSummary();
        },
      ),
    );
  }

  // ===== 類型下拉 =====
  Widget _typeDropdown() {
    const typeOptions = [
      '場所',
      '怪異',
      '道具',
      '季節',
    ];

    const typeColorsMap = {
      '場所': Color(0xFFFFCCCC),
      '怪異': Color(0xFFE6CCFF),
      '道具': Color(0xFFEEEEEE),
      '季節': Color(0xFFFFFFCC),
    };

    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String?>(
        value: _type,
        isDense: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: '類型',
        ),
        dropdownColor: Colors.white, // 預設背景
        items: [
          const DropdownMenuItem(
            value: null,
            child: Text('全部'),
          ),
          ...typeOptions.map(
            (e) => DropdownMenuItem(
              value: e,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                decoration: BoxDecoration(
                  color: typeColorsMap[e],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  e,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
          ),
        ],
        onChanged: (v) {
          setState(() => _type = v);
          _apply();
          _updateFilterSummary();
        },
      ),
    );
  }


  // ===== 費用下拉 =====
  Widget _costDropdown() {
    const costOptions = [
      '0', '1', '2', '3', '4', '5',
      '6', '7', '8', '9', '10+',
    ];

    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String?>(
        value: _costCtl.text.isEmpty ? null : _costCtl.text,
        isDense: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: '費用',
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('全部')),
          ...costOptions.map((e) => DropdownMenuItem(value: e, child: Text(e))),
        ],
        onChanged: (v) {
          setState(() => _costCtl.text = v ?? '');
          _apply();
          _updateFilterSummary();
        },
      ),
    );
  }

  // ===== 季節下拉 =====
  Widget _seasonDropdown() {
    const seasonOptions = ['春', '夏', '秋', '冬'];

    const seasonColorsMap = {
      '春': Color(0xFFFF77AA), // 粉紅
      '夏': Color(0xFF33AA33), // 綠
      '秋': Color(0xFFAA7733), // 棕
      '冬': Color(0xFF3399FF), // 淺藍
    };

    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String?>(
        value: _seasonCtl.text.isEmpty ? null : _seasonCtl.text,
        isDense: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: '季節',
        ),
        dropdownColor: Colors.white,
        items: [
          const DropdownMenuItem(value: null, child: Text('全部')),
          ...seasonOptions.map(
            (e) => DropdownMenuItem(
              value: e,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                decoration: BoxDecoration(
                  color: seasonColorsMap[e]?.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  e,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: seasonColorsMap[e],
                  ),
                ),
              ),
            ),
          ),
        ],
        onChanged: (v) {
          setState(() => _seasonCtl.text = v ?? '');
          _apply();
          _updateFilterSummary();

        },
      ),
    );
  }



  // ====== 搜尋欄位 ======
  Widget _boxField(
    String label,
    TextEditingController ctl, {
    TextInputType? keyboard,
    required void Function() onGo,
  }) {
    return SizedBox(
      width: 160,
      child: TextField(
        controller: ctl,
        keyboardType: keyboard,
        onSubmitted: (_) => onGo(),
        onChanged: (_) => _updateFilterSummary(),
        onTap: () => setState(() => _filterExpanded = true),
        decoration: InputDecoration(
          isDense: true,
          border: const OutlineInputBorder(),
          labelText: label,
        ),
      ),
    );
  }

  // ====== 卡包圖示 ======
  Widget _packIcon(TcgCard c) {
    if (c.packIcon == null) return const SizedBox(width: 32);
    return Image.asset(
      c.packIcon!,
      width: 32,
      height: 32,
      errorBuilder: (_, __, ___) => const SizedBox(width: 32),
    );
  }

  String _currentFilterSummary() {
    final parts = <String>[];

    if (_nameCtl.text.isNotEmpty) parts.add('名稱：${_nameCtl.text}');
    if (_type != null && _type!.isNotEmpty) parts.add('類型：$_type');
    if (_costCtl.text.isNotEmpty) parts.add('費用：${_costCtl.text}');
    if (_seasonCtl.text.isNotEmpty) parts.add('季節：${_seasonCtl.text}');
    if (_pack != null && _pack!.isNotEmpty) parts.add('卡包：$_pack');
    if (_attrCtl.text.isNotEmpty) parts.add('屬性：${_attrCtl.text}');
    if (_abilityCtl.text.isNotEmpty) parts.add('效果：${_abilityCtl.text}');

    if (parts.isEmpty) return '（未設定篩選條件）';
    return parts.join(' / ');
  }

  // 刷新篩選文字敘述
  void _updateFilterSummary() {
    setState(() {}); // ✅ 重新觸發 build()，即時刷新顯示的篩選摘要
  }

  void _collapseFilters() {
    // 收起鍵盤
    FocusScope.of(context).unfocus();

    // 收起篩選列
    if (_filterExpanded) {
      setState(() => _filterExpanded = false);
    }
  }

  void _clearFilters() {
    _idCtl.clear();
    _nameCtl.clear();
    _costCtl.clear();
    _seasonCtl.clear();
    _attrCtl.clear();
    _abilityCtl.clear();
    setState(() {
      _pack = null;
      _type = null;
    });

    _apply();
    _updateFilterSummary();
    FocusScope.of(context).unfocus(); // ✅ 關閉鍵盤
  }

  void _tryAddCard(BuildContext ctx, TcgCard c, GlobalKey cardKey) {
    final current = widget.deckCounts[c.cardId] ?? 0;

    if (current >= c.limit) {
      _flashLimitEffect(ctx, cardKey); // ✅ 改成紅框提示
      return;
    }

    widget.onChangeCount(c.cardId, 1);
    _playAddAnimation(ctx);
  }

}
