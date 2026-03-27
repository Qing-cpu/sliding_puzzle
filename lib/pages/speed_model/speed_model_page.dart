import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:games_services/games_services.dart' as gs;
import 'package:sliding_puzzle/cus_widget/cus_widget.dart';
import 'package:sliding_puzzle/cus_widget/glass_card.dart';
import 'package:sliding_puzzle/tools/tools.dart';

// 假设这是你的 SlidingPuzzle 组件路径
import '../../cus_widget/sliding_puzzle/sliding_puzzle_controller.dart';
import '../../tools/game_achievements.dart';

// 引用上面优化后的 Dialog
import 'game_over_page.dart';

class SpeedModelPage extends StatefulWidget {
  const SpeedModelPage({super.key});

  @override
  State<SpeedModelPage> createState() => _SpeedModelPageState();
}

class _SpeedModelPageState extends State<SpeedModelPage> with SingleTickerProviderStateMixin {
  int levelCount = 0;
  int? oldScore;
  int mil = 23000;
  int score = 0;

  late final TimeProgressController _timeProgressController;
  late final SlidingPuzzleController _slidingPuzzleController;

  // 将颜色列表提取为静态常量，节省内存
  static const List<Color> _colors = [
    Color(0x3DFF0365),
    Color(0x66672B00),
    Color(0x1B00FFEE),
    Color(0x3C00FFEA),
    Color(0x52FF00C2),
    Color(0x529900FF),
    Color(0x3DFF004D),
    Color(0x520800FF),
    Color(0x3D005A80),
    Color(0x3DD69300),
    Color(0x3DD67200),
    Color(0x3DEC7513),
    Color(0x3DFF0365),
    Color(0x3DFF0365),
    Color(0x3DBC0000),
    Color(0x3D470068),
    Color(0x3D27004C),
    Color(0x3D6E6E6E),
    Color(0xFF000000),
  ];

  @override
  void initState() {
    super.initState();
    // 异步加载最高分
    DBTools.getSpeedModelScore().then((v) {
      if (mounted) setState(() => oldScore = v);
    });

    _timeProgressController = TimeProgressController(_onGameOver, vsync: this);

    // 初始化 Controller，但此时不设置依赖 Context 的 width，稍后设置
    _slidingPuzzleController = SlidingPuzzleController(
      onStartCallback: _timeProgressController.start,
      width: 0,
      // 初始占位，didChangeDependencies 会更新
      buildDefSquareWidgetCallback: _buildDefNumWidget,
      buildOnStart: _buildDefNumWidget,
      buildOnMove: _buildNumWidget,
      buildOnIsOK: _buildNumWidget,
      buildFind: _buildNumWidget,
      onCompletedCallback: _onCompletion,
      size: 3,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 在这里安全地获取屏幕宽度并更新控制器
    final screenSize = MediaQuery.of(context).size;
    // 简单的响应式逻辑
    final puzzleSize = screenSize.width > 600 && screenSize.height > 900 ? 550.0 : 288.0;

    // 假设你的 Controller 有 updateSize 方法 (参考上一个问题的修复)
    // 如果没有，直接赋值 _slidingPuzzleController.width = puzzleSize;
    _slidingPuzzleController.updateSize(puzzleSize);
  }

  @override
  void dispose() {
    _slidingPuzzleController.dispose();
    _timeProgressController.dispose();
    super.dispose();
  }

  void _next() {
    // 难度递增逻辑
    _timeProgressController.duration = Duration(milliseconds: mil);
    _timeProgressController.value = 0;

    if (mil > 17000)
      mil -= 1600;
    else if (mil > 12000)
      mil -= 800;
    else if (mil > 9000)
      mil -= 400;
    else if (mil > 6000)
      mil -= 100;
    else
      mil -= 10;

    _slidingPuzzleController.reSet();
  }

  void _onCompletion() {
    // 避免超时后调用 _next
    if (_timeProgressController.status == AnimationStatus.completed) return;

    setState(() {
      levelCount++;
      // 计算分数：基数 * 关卡 * 剩余时间比例
      score += (1230 * levelCount * (1 - _timeProgressController.value)).toInt();
    });
    _next();
  }

  Future<void> _onGameOver() async {
    // 1. 提交排行榜 (Fire and forget)
    unawaited(_submitScores());

    // 2. 本地存储最高分
    if (score > (oldScore ?? 0)) {
      DBTools.setSpeedModelScore(score);
      setState(() => oldScore = score); // 更新当前显示的最高分
    }

    // 3. 显示游戏结束对话框 (替代 Overlay)
    // barrierDismissible: false 防止点击背景关闭
    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder:
          (context) => GameOverDialog(
            newScore: score,
            oldScore: oldScore,
            onPlayAgain: () {
              Navigator.of(context).pop(); // 关闭弹窗
              _restartGame();
            },
            onExit: () {
              Navigator.of(context).pop(); // 关闭弹窗
              Navigator.of(context).pop(); // 退出页面
            },
          ),
    );
  }

  Future<void> _submitScores() async {
    try {
      await gs.Leaderboards.submitScore(
        score: gs.Score(androidLeaderboardID: 'CgkI6bD4m_odEAIQAA', iOSLeaderboardID: 'speed_model', value: score),
      );
      GameAchievements.speedLeaderboardAchievements(score.toDouble());
    } catch (e) {
      debugPrint('Score submission failed: $e');
    }
  }

  // 辅助函数：避免引入 package:async 库，也可以直接忽略返回值
  void unawaited(Future<void> future) {}

  void _restartGame() {
    setState(() {
      score = 0;
      levelCount = 0;
      mil = 23000;
      // 重置时间条
      _timeProgressController.duration = Duration(milliseconds: mil);
      _timeProgressController.value = 0;
    });
    // 重新开始拼图
    _slidingPuzzleController.reSet();
  }

  // 构建滑块的 Widget 方法
  Widget _buildNumWidget({required int id, VoidCallback? onAnimatorEnd}) {
    // 注意：ColorTween 可能会有些重，但在小网格中还可以接受
    return TweenAnimationBuilder<Color?>(
      duration: const Duration(seconds: 1),
      onEnd: onAnimatorEnd,
      tween: ColorTween(begin: const Color(0xffffffff), end: _colors[levelCount % _colors.length]),
      builder: (context, color, child) => Container(color: color, alignment: Alignment.center, child: child),
      child: _buildText(id),
    );
  }

  Widget _buildDefNumWidget({required int id, VoidCallback? onAnimatorEnd}) {
    return Container(color: _colors[levelCount % _colors.length], alignment: Alignment.center, child: _buildText(id));
  }

  Widget _buildText(int id) {
    return LayoutBuilder(
      builder: (context, c) {
        return Text(
          '$id',
          textAlign: TextAlign.center,
          style: TextStyle(
            shadows: const [Shadow(color: Colors.black87, offset: Offset(1, 1), blurRadius: 12)],
            fontWeight: FontWeight.bold,
            fontSize: c.maxWidth / 2,
            color: Colors.white,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isLargeScreen = screenSize.width > 600;

    // 动态计算一些布局参数
    final headerHeight = (isLargeScreen && screenSize.height > 930) ? 300.0 : 180.0;
    final puzzleSize = _slidingPuzzleController.width; // 使用 Controller 中已同步的宽度

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (_, __) {
        // 退出页面时确保 Controller 停止
        _slidingPuzzleController.s.value = 0;
      },
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            // 背景图
            Container(
              width: screenSize.width,
              height: screenSize.height,
              decoration: const BoxDecoration(image: DecorationImage(image: AssetImage('assets/images/bg3.webp'), fit: BoxFit.cover)),
            ),

            // 主体内容
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 顶部区域 (带模糊效果)
                AnimatedContainer(
                  height: headerHeight,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeInOut,
                  clipBehavior: Clip.hardEdge,
                  padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
                  decoration: const BoxDecoration(color: Colors.black12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        // 顶部导航栏
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.arrow_back, color: Color(0xFFF8F3F3), size: 32),
                              ),
                              Score(
                                score: score,
                                textStyle: TextStyle(
                                  fontSize: (isLargeScreen ? 84 : 42) + levelCount * 2.0, // 防止字体无限变大，可加 .clamp
                                  fontWeight: FontWeight.bold,
                                  color: Colors.pinkAccent.shade200,
                                  shadows: const [Shadow(color: Colors.black54, offset: Offset(2, 4), blurRadius: 10)],
                                ),
                              ),
                              const SizedBox(width: 48), // 占位，保持 Score 居中
                            ],
                          ),
                        ),
                        // 倒计时条
                        TimeProgress(
                          key: ValueKey('tp_$levelCount'), // 使用 ValueKey 确保重建
                          width: isLargeScreen ? 600 : 288,
                          times: [Duration(milliseconds: mil)],
                          timeProgressController: _timeProgressController,
                        ),
                      ],
                    ),
                  ),
                ),

                const Expanded(child: SizedBox(height: 1)),

                // 拼图区域
                GlassCard(
                  colorB1: Colors.transparent,
                  colorT1: Colors.transparent,
                  radius: const Radius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SlidingPuzzle(width: puzzleSize, height: puzzleSize, slidingPuzzleController: _slidingPuzzleController),
                  ),
                ),

                const Expanded(child: SizedBox(height: 1)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
