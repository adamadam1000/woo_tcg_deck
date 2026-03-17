import 'package:flutter/material.dart';
import '../../models/card_model.dart';
import '../../models/pack_defs.dart';   // ✅ 中文 & icon 定義
import '../../services/card_repository.dart';

class PoolPage extends StatefulWidget {
  final CardRepository repo;
  final Map<String,int> deckCounts;           // 參考目前 deck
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
  final _abilityCtl = TextEditingController(); // 效果文搜尋

  // ✅ 新增打包分類
  String? _pack;

  List<TcgCard> _view = [];

  @override
  void initState() {
    super.initState();
    _apply();
  }

  void _apply() {
    int? cost;
    if (_costCtl.text.trim().isNotEmpty) {
      cost = int.tryParse(_costCtl.text.trim());
    }
    final r = widget.repo.filter(
      id: _idCtl.text.trim(),
      name: _nameCtl.text.trim(),
      season: _seasonCtl.text.trim(),
      attribute: _attrCtl.text.trim(),
      ability: _abilityCtl.text.trim(),   // ✅
      exactCost: cost,
      pack: _pack,     // ✅ 傳入
    );
    setState(()=> _view = r);
  }

  @override
  Widget build(BuildContext context) {
    final small = const TextStyle(fontSize: 12);

    return Column(
      children: [
        // ======= 搜尋列 =======
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _boxField('CardID', _idCtl, onGo: _apply),
              _boxField('名稱', _nameCtl, onGo: _apply),
              _boxField('Cost', _costCtl, keyboard: TextInputType.number, onGo: _apply),
              _boxField('Season', _seasonCtl, onGo: _apply),
              _boxField('Attribute', _attrCtl, onGo: _apply),
              _boxField('Ability', _abilityCtl, onGo: _apply),
              _packDropdown(),   // ✅ 卡包下拉
              FilledButton(onPressed: _apply, child: const Text('搜尋')),
            ],
          ),
        ),

        // ======= 卡片列表 =======
        Expanded(
          child: ListView.separated(
            itemCount: _view.length,
            separatorBuilder: (_, __)=> const Divider(height:1),
            itemBuilder: (ctx, i) {
              final c = _view[i];
              final color = typeColors[c.type] ?? 0xFFFFFFFF;
              final cnt = widget.deckCounts[c.cardId] ?? 0;

              return Container(
                color: Color(color),
                child: ListTile(
                  dense: true,
                  leading: _packIcon(c),

                  title: Text('${c.cardId} — ${c.name}', style: small),

                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '卡包:${c.packZh}　費用:${c.cost}　季節:${c.season}　屬性:${c.attribute}　Limit:${c.limit}',
                        style: small,
                      ),
                      if (c.ability.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          c.ability,
                          style: small,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),

                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: '－1',
                        onPressed: ()=> widget.onChangeCount(c.cardId, -1),
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                      ),
                      Text('$cnt', style: small),
                      IconButton(
                        tooltip: '＋1',
                        onPressed: ()=> widget.onChangeCount(c.cardId, 1),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                      ),
                    ],
                  ),

                  onLongPress: () {
                    showDialog(
                      context: context,
                      builder: (_)=> AlertDialog(
                        title: Text(c.name),
                        content: Text(c.ability),
                      ));
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ✅ pack dropdown（中文）
  Widget _packDropdown() {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<String>(
        value: _pack,
        isDense: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: '卡包',
        ),
        items: [
          const DropdownMenuItem(
            value: null,
            child: Text('全部'),
          ),
          ...kPackNameZh.entries.map((e) => DropdownMenuItem(
            value: e.key,
            child: Text(e.value),
            )
          ),
        ],
        onChanged: (v) {
          setState(()=> _pack = v);
          _apply();
        },
      ),
    );
  }

  Widget _boxField(
    String label,
    TextEditingController ctl,
    {
      TextInputType? keyboard,
      required void Function() onGo
    }
  ) {
    return SizedBox(
      width: 160,
      child: TextField(
        controller: ctl,
        keyboardType: keyboard,
        onSubmitted: (_)=> onGo(),
        decoration: InputDecoration(
          isDense: true,
          border: const OutlineInputBorder(),
          labelText: label,
        ),
      ),
    );
  }

  // ✅ pack icon（若不存在→安全 fallback）
  Widget _packIcon(TcgCard c) {
    if (c.packIcon == null) return const SizedBox(width: 30);
    return Image.asset(
      c.packIcon!,
      width: 30,
      height: 30,
      errorBuilder: (_, __, ___) => const SizedBox(width:30),
    );
  }
}
