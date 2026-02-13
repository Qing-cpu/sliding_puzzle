import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sliding_puzzle/cus_widget/float_widget_can_tap.dart';
import 'package:sliding_puzzle/cus_widget/glass_card.dart';
import 'package:sliding_puzzle/tools/game_achievements.dart';
import '../../cus_widget/sliding_puzzle/sliding_puzzle_controller.dart';
import 'image_help_page.dart';
import 'time_out_failure_page.dart';
import 'package:sliding_puzzle/cus_widget/cus_widget.dart';
import 'package:sliding_puzzle/tools/tools.dart';
import 'final_completion_page.dart';
import 'level_complete_page.dart';
class JellyCurve extends Curve {
  final double period; // 周期：数值越小，震动次数越多 (建议 0.1 - 0.5)
  final double damping; // 阻尼：数值越小，衰减越慢（弹得越久）(建议 5 - 15)

  const JellyCurve({this.period = 0.4, this.damping = 10.0});

  @override
  double transformInternal(double t) {
    // 基础公式：一个衰减的正弦波
    // 1.0 + (衰减系数 * sin(频率))
    // 我们希望 t=0 时为 0，t=1 时为 1

    // 这是一个标准的弹簧震荡公式简化版
    return 1.0 + pow(2, -damping * t) * sin((t / period) * 2 * pi);
  }
}
class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.levelInfoIndex});

  final int levelInfoIndex;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  final DBTools dbTools = DBTools();
  OverlayEntry? overlayEntry;

  late final TimeProgressController _timeProgressController = TimeProgressController(_onTimeOutFailure, vsync: this);
  late int _levelInfoIndex = widget.levelInfoIndex;

  late final SlidingPuzzleController _slidingPuzzleController = SlidingPuzzleController(
    buildDefSquareWidgetCallback: _buildSquareWidget,
    buildFind: _buildFindSquareWidget,
    buildOnIsOK: _buildSquareWidget,
    buildOnMove: _buildSquareWidget,
    buildOnStart: _buildSquareWidget,
    onStartCallback: _timeProgressController.start,
    width: _isBig ? 600 : 288,
    levelIndex: _levelInfoIndex,
    onCompletedCallback: _onCompletedCallback,
  );

  LevelData? get _data => DBTools.getLevelDataByLeveId(_levelInfo.id);

  LevelInfo get _levelInfo => Levels.levelInfos[_levelInfoIndex];

  // typedef BuildSquareWidgetCallback = Widget Function({required int id, Duration? time, VoidCallback? onAnimatorEnd});

  Widget _buildSquareWidget({required int id, Duration? time, VoidCallback? onAnimatorEnd}) =>
      Image.asset(_levelInfo.squareImageAssets[id]);
  Widget _buildFindSquareWidget({required int id, Duration? time, VoidCallback? onAnimatorEnd}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.8, end: 1.0),
      // 动画时间建议稍微长一点，比如 800ms，否则震动太快看不清
      duration: time ?? const Duration(milliseconds: 5000),

      // --- 使用自定义 Curve ---
      // period: 0.2 表示震动频率很高（来回很多次）
      // damping: 10.0 表示慢慢停下来
      curve: const JellyCurve(period: 0.1, damping: 10.0),

      onEnd: onAnimatorEnd,
      builder: (context, scaleValue, child) {
        return Transform.scale(
          scale: scaleValue,
          child: child, // 你的 Image
        );
      },
      child: Image.asset(_levelInfo.squareImageAssets[id]),
    );
  }

  @override
  void initState() {
    super.initState();
  }

  late final lodeNextLevelImage = () {
    if (_levelInfoIndex + 1 < Levels.levelInfos.length) {
      for (final asset in Levels.levelInfos[_levelInfoIndex + 1].squareImageAssets) {
        precacheImage(AssetImage(asset), context);
      }
    }
  }();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    lodeNextLevelImage;
  }

  @override
  void dispose() {
    overlayEntry?.remove();
    overlayEntry = null;
    _timeProgressController.dispose();
    _slidingPuzzleController.dispose();
    super.dispose();
  }

  void showGameCompletedDialog(LevelData? newData, LevelData? oldData) {
    final overlay = Overlay.of(context);
    overlayEntry?.remove();
    overlayEntry = null;
    if (newData != null) {
      overlayEntry = OverlayEntry(
        builder:
            (BuildContext context) => LevelCompletePage(
              oldDMil: oldData?.timeMil,
              newDMil: newData.timeMil,
              starCount: newData.starCount,
              playAgain: _playAgain,
              next: _next,
            ),
      );
    } else {
      overlayEntry = OverlayEntry(
        builder:
            (BuildContext context) =>
                TimeOutFailurePage(retry: _playAgain, exit: _back, maxDMil: _levelInfo.starCountTimes.first.inMilliseconds),
      );
    }
    overlay.insert(overlayEntry!);
  }

  void _back() {
    overlayEntry?.remove();
    overlayEntry = null;
    _slidingPuzzleController.s.value = 0;
    Navigator.of(context).pop(_levelInfoIndex);
  }

  void _next() {
    overlayEntry?.remove();
    overlayEntry = null;
    _timeProgressController.value = 0;
    GameAchievements.gameCompleted(DBTools.maxLevelId + 1);
    if (_levelInfoIndex + 1 < Levels.levelInfos.length) {
      setState(() {
        _levelInfoIndex++;
      });
      _slidingPuzzleController.s.value = 0;
      _slidingPuzzleController.s.value = 3;
      _timeProgressController.duration = _levelInfo.starCountTimes.first;
      _slidingPuzzleController.next();
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (BuildContext context) => FinalCompletionPage()));
    }
  }

  void _playAgain() {
    overlayEntry?.remove();
    overlayEntry = null;
    _timeProgressController.value = 0;
    _slidingPuzzleController.s.value = 3;
    _slidingPuzzleController.reSet();
  }

  _onCompletedCallback() {
    final Duration duration = Tween<Duration>(
      begin: const Duration(),
      end: _levelInfo.starCountTimes.first,
    ).evaluate(_timeProgressController);

    _timeProgressController.stop();

    final LevelData newData = _levelInfo.getLevelData(duration.inMilliseconds);
    showGameCompletedDialog(newData, _data);
    DBTools.setLevelDataByLeveData(newData.smaller(_data));
    GameAchievements.allLevels3Starred(DBTools.allStarCount);
  }

  _onTimeOutFailure() {
    showGameCompletedDialog(null, _data);
  }

  // 1. 添加 async 关键字
  void _showHelp() async {
    // 2. 使用 await 等待结果，并指定泛型 <int>
    final int? result = await Navigator.push<int>(context, MaterialPageRoute(builder: (context) => ImageHelpPage(levelInfo: _levelInfo)));

    // 3. 检查返回值是否为空 (用户可能直接按了返回键，没有点格子)
    if (result != null) {
      // print("接收到的 ID: $result");
      _slidingPuzzleController.showFind(result);
      // 4. 在这里处理业务逻辑，比如移动拼图或高亮显示
      // setState(() {
      //   targetId = result;
      // });
    } else {
      // print("用户未选择任何格子直接返回");
    }
  }

  final box8H = SizedBox(height: 8);
  final box16H = SizedBox(height: 16);

  bool get _isBig => MediaQuery.of(context).size.width > 630 && MediaQuery.of(context).size.height > 900;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _slidingPuzzleController.s.value = 0;
        Navigator.of(context).pop(_levelInfoIndex);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          actions: [
            PopupMenuButton(
              itemBuilder: (BuildContext context) {
                return [
                  if (_levelInfoIndex != Levels.levelInfos.length - 1 && _levelInfo.id <= DBTools.maxLevelId)
                    PopupMenuItem(onTap: _next, child: Text('Next')),
                  PopupMenuItem(onTap: _playAgain, child: Text('Restart')),
                ];
              },
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              box8H,
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Opacity(opacity: 0, child: IconButton(onPressed: null, icon: Icon(Icons.question_mark, size: 40))),
                  FloatWidgetCanTap(child: Hero(tag: _levelInfo.id, child: PhotoFrame(image: Image.asset(_levelInfo.imageAssets)))),
                  IconButton(onPressed: _showHelp, icon: Icon(Icons.question_mark, size: 40)),
                ],
              ),
              Expanded(flex: 1, child: Center(child: SizedBox(width: 1, height: 1))),
              TimeProgress(
                key: Key(_levelInfo.imageAssets),
                width: MediaQuery.of(context).size.width > 630 ? 600 : 288,
                times: _levelInfo.starCountTimes,
                timeProgressController: _timeProgressController,
              ),
              box8H,
              LayoutBuilder(
                builder: (context, c) {
                  double size = 291;
                  if (_isBig) {
                    size = 603;
                    _slidingPuzzleController.width = 600;
                  }
                  return AnimatedContainer(
                    width: size,
                    height: size,
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      image: DecorationImage(image: AssetImage(_levelInfo.imageAssets)),
                      borderRadius: BorderRadius.circular(16), // 圆角
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black54, // 深棕色阴影
                          blurRadius: 12, // 阴影模糊半径
                          offset: Offset(1, 1), // 阴影偏移
                        ),
                      ],
                    ),
                    duration: Duration(milliseconds: 320),
                    curve: Curves.easeInOut,
                    child: GlassCard(
                      sigma: 30,
                      radius: Radius.circular(16),
                      child: SlidingPuzzle(width: size - 3, height: size - 3, slidingPuzzleController: _slidingPuzzleController),
                    ),
                  );
                },
              ),
              Expanded(flex: 3, child: Center(child: SizedBox(width: 1, height: 1))),
            ],
          ),
        ),
      ),
    );
  }
}
