import 'package:flutter/material.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // TODO: 將 Icon 換成您的嘎爪圖片
            // Example: Image.asset('assets/gajiao.png', width: 100),
            Icon(Icons.pets, size: 100, color: Colors.brown),
            SizedBox(height: 20),
            Text(
              '巫巫巫巫',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
