import 'package:flutter/material.dart';
import 'package:sliding_puzzle/cus_widget/glass_card.dart';
import '/l10n/app_localizations.dart';

class GameOverDialog extends StatelessWidget {
  const GameOverDialog({
    super.key,
    this.oldScore,
    required this.newScore,
    required this.onPlayAgain,
    required this.onExit,
  });

  final int? oldScore;
  final int newScore;
  final VoidCallback onPlayAgain;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    // 使用 WillPopScope (或 PopScope) 拦截返回键，防止误触退出
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.transparent, // 背景透明
        body: Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: const BoxConstraints(maxWidth: 500), // 限制最大宽度
            child: GlassCard(
              colorT1: const Color(0x244A0000),
              colorB1: const Color(0x52000000),
              radius: const Radius.circular(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 24),
                  Text(
                    AppLocalizations.of(context)!.game_over,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white38,
                      shadows: [
                        Shadow(
                          color: Colors.white12,
                          blurRadius: 6,
                          offset: Offset(0.5, 0.5),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '${AppLocalizations.of(context)!.score}：$newScore',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 25,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    oldScore == null || newScore > oldScore!
                        ? AppLocalizations.of(context)!.new_record
                        : '${AppLocalizations.of(context)!.record}：$oldScore',
                    style: const TextStyle(fontSize: 20, color: Color(0xFF606060)),
                  ),
                  const SizedBox(height: 56),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      TextButton(
                        onPressed: onPlayAgain,
                        child: Text(AppLocalizations.of(context)!.play_again),
                      ),
                      TextButton(
                        onPressed: onExit,
                        child: Text(AppLocalizations.of(context)!.exit),
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}