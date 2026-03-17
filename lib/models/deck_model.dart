class Deck {
  String name;                         // 🔹 改可寫，使 rename 不需生成新 Deck
  final Map<String, int> counts;       // cid → 數量

  /// 建構
  Deck({
    required this.name,
    Map<String, int>? counts,
  }) : counts = Map<String, int>.from(counts ?? {});

  /// 總張數
  int get total => counts.values.fold(0, (a, b) => a + b);

  Deck copyWith({
    String? name,
    Map<String, int>? counts,
  }) {
    return Deck(
      name: name ?? this.name,
      counts: counts ?? Map<String, int>.from(this.counts),
    );
  }

  /// ✅ 修改數量（delta 支援 +1 / -1）
  void add(String cid, int delta) {
    final now = counts[cid] ?? 0;
    final next = now + delta;
    if (next <= 0) {
      counts.remove(cid);
    } else {
      counts[cid] = next;
    }
  }

  /// ✅ 設定數量
  void setCount(String cid, int n) {
    if (n <= 0) {
      counts.remove(cid);
    } else {
      counts[cid] = n;
    }
  }

  /// ✅ 移除
  void remove(String cid) {
    counts.remove(cid);
  }

  /// ✅ 複製
  Deck clone({String? newName}) {
    return Deck(
      name: newName ?? name,
      counts: Map<String, int>.from(counts),
    );
  }

  /// ✅ 改名
  void rename(String newName) {
    name = newName;
  }

  /// ✅ 判定是否合法（>= 40）
  bool get isLegal => total >= 40;

  /// ✅ JSON 轉出
  Map<String, dynamic> toJson() => {
        'name': name,
        'counts': counts,
      };

  /// ✅ JSON 匯入
  factory Deck.fromJson(Map<String, dynamic> j) {
    final raw = (j['counts'] as Map?) ?? {};
    final parsed = raw.map(
      (k, v) => MapEntry(k.toString(), int.tryParse(v.toString()) ?? 0),
    );
    return Deck(
      name: j['name'] ?? 'Default',
      counts: parsed,
    );
  }
}

