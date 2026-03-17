import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class BattlePage extends StatefulWidget {
  const BattlePage({super.key});

  @override
  State<BattlePage> createState() => _BattlePageState();
}

class _BattlePageState extends State<BattlePage> {
  int _playerHp = 30;
  int _opponentHp = 30;

  bool _gameStarted = false;
  bool _isPlayerFirst = false;
  bool _showArtisticText = false;
  bool _isFlashing = false;
  bool _showFirstPlayerIndicator = false;

  void _adjustHp(bool isPlayer, int delta) {
    setState(() {
      if (isPlayer) {
        _playerHp = max(0, _playerHp + delta);
      } else {
        _opponentHp = max(0, _opponentHp + delta);
      }
    });
  }

  void _resetGame() {
    setState(() {
      _playerHp = 30;
      _opponentHp = 30;
      _gameStarted = false;
      _isPlayerFirst = false;
      _showArtisticText = false;
      _isFlashing = false;
      _showFirstPlayerIndicator = false;
    });
  }

  void _startGame() {
    setState(() {
      _gameStarted = true;
      _showArtisticText = true;
      _isPlayerFirst = Random().nextBool();
    });

    // 顯示藝術字後，開始閃爍流程
    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _showArtisticText = false;
      });
      _startFlashing();
    });
  }

  void _startFlashing() {
    int flashCount = 0;
    // 閃爍 3 秒 (6 次半秒切換)
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted || flashCount >= 6) {
        timer.cancel();
        if (mounted) {
          setState(() {
            _isFlashing = false;
            // 閃爍結束後，顯示先手提示
            if (_isPlayerFirst) {
              _showFirstPlayerIndicator = true;
            }
          });
        }
        return;
      }

      setState(() {
        _isFlashing = !_isFlashing;
      });
      flashCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('戰鬥'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetGame,
            tooltip: '重置',
          )
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // 對手區域 (上, 紅)
              Expanded(
                child: _buildPlayerArea(
                  isPlayer: false,
                  hp: _opponentHp,
                  color: Colors.red.shade100,
                  isFirst: _gameStarted && !_isPlayerFirst,
                ),
              ),
              // 玩家區域 (下, 藍)
              Expanded(
                child: _buildPlayerArea(
                  isPlayer: true,
                  hp: _playerHp,
                  color: Colors.blue.shade100,
                  isFirst: _gameStarted && _isPlayerFirst,
                ),
              ),
            ],
          ),
          // 中央按鈕或藝術字
          if (!_gameStarted)
            Center(
              child: ElevatedButton(
                onPressed: _startGame,
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                child: const Text('開門', style: TextStyle(fontSize: 24)),
              ),
            ),
          if (_showArtisticText)
            Center(
              child: IgnorePointer(
                child: Text(
                  '開門',
                  style: TextStyle(
                    fontSize: 100,
                    fontWeight: FontWeight.bold,
                    color: Colors.yellow.withOpacity(0.9),
                    shadows: const [
                      Shadow(blurRadius: 10.0, color: Colors.black, offset: Offset(5.0, 5.0)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlayerArea({
    required bool isPlayer,
    required int hp,
    required Color color,
    required bool isFirst,
  }) {
    final isGrayedOut = hp <= 0;
    final shouldFlash = isFirst && _isFlashing;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: shouldFlash ? Colors.yellow.shade300 : color,
      child: Opacity(
        opacity: isGrayedOut ? 0.4 : 1.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: hp > 0 ? () => _adjustHp(isPlayer, -1) : null,
                  iconSize: 40,
                ),
                Text(
                  hp.toString(),
                  style: const TextStyle(fontSize: 80, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: hp > 0 ? () => _adjustHp(isPlayer, 1) : null,
                  iconSize: 40,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // 只在玩家是先手時顯示提示
            if (isPlayer && isFirst && _showFirstPlayerIndicator)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '你是先手玩家',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              )
            else
              const SizedBox(height: 34), // 佔位，避免UI跳動
          ],
        ),
      ),
    );
  }
}
