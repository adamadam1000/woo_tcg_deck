import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class LifeCounterPage extends StatefulWidget {
  const LifeCounterPage({super.key});

  @override
  State<LifeCounterPage> createState() => _LifeCounterPageState();
}

class _LifeCounterPageState extends State<LifeCounterPage> {
  int lifeA = 30;
  int lifeB = 30;
  String firstPlayer = "?";

  // Timer
  int totalSeconds = 30 * 60;
  int remainSeconds = 30 * 60;
  bool isRunning = false;
  Timer? timer;
  bool flash = false;
  bool timeUp = false;

  // Highlight 狀態
  bool highlightA = false;
  bool highlightB = false;

  bool isRandomizing = false; // 🔸 抽籤中
  bool flashOverlay = false;  // 🔸 閃爍控制

  // ✅ 音效播放器
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _bgPlayer = AudioPlayer();
  bool isBgPlaying = false;

  @override
  void dispose() {
    timer?.cancel();
    _player.dispose();
    _bgPlayer.dispose();
    super.dispose();
  }

  // ===== Timer 控制 =====
  void _toggleTimer() {
    if (isRunning) {
      timer?.cancel();
      _pauseCountdownMusic();
    } else {
      timer = Timer.periodic(const Duration(seconds: 1), (t) async {
        if (remainSeconds > 0) {
          setState(() => remainSeconds--);

          if (remainSeconds == 15 && !isBgPlaying) {
            await _playCountdownMusic();
          }
        } else {
          t.cancel();
          _stopCountdownMusic();
          setState(() {
            flash = true;
            timeUp = true;
          });
          _playTimeUpSound();
          _startFlashEffect();
        }
      });
      _resumeCountdownMusic();
    }
    setState(() => isRunning = !isRunning);
  }

  void _resetTimer() {
    if (isRunning) return;
    timer?.cancel();
    _stopCountdownMusic();
    setState(() {
      remainSeconds = totalSeconds;
      isRunning = false;
      flash = false;
      timeUp = false;
    });
  }

  void _startFlashEffect() {
    Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (t.tick > 10) {
        t.cancel();
        setState(() => flash = false);
      } else {
        setState(() => flash = !flash);
      }
    });
  }

  // ===== 修改時間功能 =====
  Future<void> _editTimeDialog() async {
    if (isRunning) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("請先暫停計時再修改時間")),
      );
      return;
    }

    final controller = TextEditingController(
      text: (totalSeconds ~/ 60).toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("設定倒數時間（分鐘）"),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "例如：15",
            suffixText: "分鐘",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("取消"),
          ),
          TextButton(
            onPressed: () {
              final min = int.tryParse(controller.text);
              if (min == null || min <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("請輸入有效的分鐘數")),
                );
                return;
              }
              Navigator.pop(context, min);
            },
            child: const Text("確定"),
          ),
        ],
      ),
    );

    if (result != null) _setTime(result);
  }

  // ===== 賭狗模式 =====
  Future<void> _randomFirst() async {
    if (isRandomizing) return; // 防止連點
    setState(() {
      firstPlayer = "？？？";
      isRandomizing = true;
    });

    // 啟動閃爍效果
    _startFlashOverlay();

    // 模擬抽籤等待
    final rnd = Random().nextBool();
    await Future.delayed(const Duration(seconds: 2));

    // 結果出爐
    setState(() {
      firstPlayer = rnd ? "藍方先手" : "紅方先手";
      isRandomizing = false;
    });

    _highlightArea(rnd);
  }

  void _startFlashOverlay() {
    flashOverlay = true;
    int tick = 0;
    const maxTick = 8; // 閃爍次數（4 秒）
    Timer.periodic(const Duration(milliseconds: 250), (t) {
      if (!isRandomizing || tick >= maxTick) {
        t.cancel();
        setState(() => flashOverlay = false);
      } else {
        tick++;
        setState(() => flashOverlay = !flashOverlay);
      }
    });
  }

  Future<void> _highlightArea(bool isA) async {
    const duration = Duration(milliseconds: 300);
    for (int i = 0; i < 6; i++) {
      setState(() {
        highlightA = isA ? !highlightA : false;
        highlightB = isA ? false : !highlightB;
      });
      await Future.delayed(duration);
    }
    setState(() {
      highlightA = false;
      highlightB = false;
    });
  }

  // ===== 血量變更 =====
  void _changeLife(bool isA, int delta) {
    _playClickSound();
    setState(() {
      if (isA) {
        final prev = lifeA;
        lifeA += delta;
        if (lifeA < 0) lifeA = 0;
        if (prev > 0 && lifeA == 0) _showZeroDialog('藍方玩家');
      } else {
        final prev = lifeB;
        lifeB += delta;
        if (lifeB < 0) lifeB = 0;
        if (prev > 0 && lifeB == 0) _showZeroDialog('紅方玩家');
      }
    });
  }

  // ===== 音效播放 =====
  Future<void> _playClickSound() async {
    try {
      await _player.stop(); // ⛔ 先強制中斷前一個音效
      await _player.play(AssetSource('sounds/click.mp3')); // ▶️ 重新播放
    } catch (e) {
      debugPrint('Click sound error: $e');
    }
  }

  Future<void> _playTimeUpSound() async {
    try {
      await _player.play(AssetSource('sounds/time_up.mp3'));
    } catch (_) {}
  }

  Future<void> _playCountdownMusic() async {
    try {
      await _bgPlayer.play(AssetSource('sounds/countdown.mp3'));
      isBgPlaying = true;
    } catch (_) {}
  }

  Future<void> _pauseCountdownMusic() async {
    try {
      await _bgPlayer.pause();
    } catch (_) {}
  }

  Future<void> _resumeCountdownMusic() async {
    if (remainSeconds <= 15 && !isBgPlaying) {
      await _playCountdownMusic();
    } else {
      try {
        await _bgPlayer.resume();
      } catch (_) {}
    }
  }

  Future<void> _stopCountdownMusic() async {
    try {
      await _bgPlayer.stop();
      isBgPlaying = false;
    } catch (_) {}
  }

  void _showZeroDialog(String player) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("⚠️ 血量歸零"),
        content: Text("$player 血量歸零！"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("確定"),
          ),
        ],
      ),
    );
  }

  void _setTime(int minutes) {
    if (isRunning) return;
    timer?.cancel();
    _stopCountdownMusic();
    setState(() {
      totalSeconds = minutes * 60;
      remainSeconds = totalSeconds;
      isRunning = false;
      flash = false;
      timeUp = false;
    });
  }

  Future<void> _editLifeDialog(bool isA, int currentLife) async {
    final controller = TextEditingController(text: currentLife.toString());

    final result = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isA ? "設定藍方血量" : "設定紅方血量"),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "輸入血量數值",
            suffixText: "HP",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("取消"),
          ),
          TextButton(
            onPressed: () {
              final val = int.tryParse(controller.text);
              if (val == null || val < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("請輸入有效的血量數值")),
                );
                return;
              }
              Navigator.pop(context, val);
            },
            child: const Text("確定"),
          ),
        ],
      ),
    );

    if (result != null) {
      setState(() {
        if (isA) {
          lifeA = result;
          if (lifeA <= 0) _showZeroDialog('藍方玩家');
        } else {
          lifeB = result;
          if (lifeB <= 0) _showZeroDialog('紅方玩家');
        }
      });
    }
  }



  String get timeText {
    if (timeUp) return "時間到";
    final m = (remainSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (remainSeconds % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  // ===== 長按持續變動 =====
  Timer? holdTimer;
  void _startHold(bool isA, int delta) {
    holdTimer?.cancel();
    holdTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      _changeLife(isA, delta);
    });
  }

  void _stopHold() {
    holdTimer?.cancel();
  }



///////////////////////////////////////////////////////////////////////////////
///
///
///
///
  @override
  Widget build(BuildContext context) {
    final flashColor = flash ? Colors.redAccent : Colors.transparent;
    final highlightColor = Colors.yellowAccent.withOpacity(0.6);

    Color? firstColor;
    if (firstPlayer.contains("藍")) firstColor = Colors.blueAccent;
    if (firstPlayer.contains("紅")) firstColor = Colors.redAccent;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(0),
        child: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      ),
      body: SizedBox.expand( // ✅ 強制填滿螢幕
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 4,
              child: _buildLifeArea(
                true,
                Colors.blue.shade100,
                Colors.blueAccent,
                highlightA,
                Colors.yellowAccent.withOpacity(0.6),
              ),
            ),
            SizedBox(
              height: 160,
              child: _buildControlPanel(),
            ),
            Expanded(
              flex: 4,
              child: _buildLifeArea(
                false,
                Colors.red.shade100,
                Colors.redAccent,
                highlightB,
                Colors.yellowAccent.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),

    );
  }

  Widget _buildControlPanel() {
    final flashColor = flash ? Colors.redAccent : Colors.transparent;
    Color? firstColor;
    if (firstPlayer.contains("藍")) firstColor = Colors.blueAccent;
    if (firstPlayer.contains("紅")) firstColor = Colors.redAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      color: flashColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 左：倒數計時器
          GestureDetector(
            onTap: _toggleTimer,
            onLongPress: _resetTimer,
            child: Transform.rotate(
              angle: -pi / 2,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        timeText,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: _editTimeDialog,
                        icon: const Icon(Icons.timer, size: 24),
                      ),
                    ],
                  ),
                  Text(
                    isRunning ? "點擊暫停" : "點擊開始 / 長按重置",
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

          // 中間：賭狗按鈕
          ElevatedButton(
            onPressed: _randomFirst,
            style: ElevatedButton.styleFrom(
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(28),
              backgroundColor: Colors.grey.shade200,
            ),
            child: const Text(
              '賭狗按鈕',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),

          // 右：顯示結果
          SizedBox(
            width: 140,
            child: Text(
              firstPlayer,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: firstColor ?? Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLifeArea(
    bool isA,
    Color baseColor,
    Color textColor,
    bool highlight,
    Color highlightColor,
  ) {
    final life = isA ? lifeA : lifeB;

    // 🔹 內部主要內容（共用）
    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      height: double.infinity, // 撐滿區域
      color: life <= 0
          ? Colors.grey.shade400
          : (highlight ? highlightColor : baseColor),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => _changeLife(isA, -1),
            onLongPressStart: (_) => _startHold(isA, -1),
            onLongPressEnd: (_) => _stopHold(),
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: Icon(Icons.remove_circle_outline, size: 48),
            ),
          ),
          GestureDetector(
            onTap: () => _editLifeDialog(isA, life),
            onLongPress: () =>
                setState(() => isA ? lifeA = 30 : lifeB = 30),
            child: FittedBox(
              child: Text(
                '$life',
                style: TextStyle(
                  fontFamily: 'RobotoSlab',
                  fontSize: 100,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: life <= 0 ? Colors.grey.shade700 : textColor,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _changeLife(isA, 1),
            onLongPressStart: (_) => _startHold(isA, 1),
            onLongPressEnd: (_) => _stopHold(),
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: Icon(Icons.add_circle_outline, size: 48),
            ),
          ),
        ],
      ),
    );

    // 🔸 若是藍方（上方），整區旋轉180度
    final rotatedContent = isA
        ? Transform.rotate(
            angle: pi,
            alignment: Alignment.center,
            child: content,
          )
        : content;

    // 🔸 灰色遮罩
    return Stack(
      children: [
        rotatedContent,
        if (isRandomizing)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: flashOverlay ? 0.35 : 0.05,
                duration: const Duration(milliseconds: 200),
                child: Container(color: Colors.grey.shade400),
              ),
            ),
          ),
      ],
    );
  }



}
