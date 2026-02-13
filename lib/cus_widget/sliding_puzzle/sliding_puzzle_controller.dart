import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

// 请确保以下路径与你的项目结构一致，或者使用你的实际路径
import 'package:sliding_puzzle/cus_widget/sliding_puzzle/square_model.dart';
import 'package:sliding_puzzle/tools/levels/level_info.dart';
import 'package:sliding_puzzle/tools/levels/levels.dart';
import 'package:sliding_puzzle/tools/sound/sound_tools.dart'; // 假设你已有此工具类

typedef BuildSquareWidgetCallback = Widget Function({required int id, VoidCallback? onAnimatorEnd});

class SlidingPuzzleController extends ChangeNotifier {
  SlidingPuzzleController({
    this.levelIndex,
    this.size,
    required this.buildDefSquareWidgetCallback,
    required this.buildOnStart,
    required this.buildOnMove,
    required this.buildOnIsOK,
    required this.onCompletedCallback,
    required this.buildFind,
    required this.onStartCallback,
    this.enableShowOk = true, // 【新增】默认为 true (兼容 Sky 模式)
    required this.width,
  });

  // Sky 模式传 true，极速模式传 false
  final bool enableShowOk;

  // 外部传入的回调构建器
  final BuildSquareWidgetCallback buildDefSquareWidgetCallback;
  final BuildSquareWidgetCallback buildOnStart;
  final BuildSquareWidgetCallback buildOnMove;
  final BuildSquareWidgetCallback buildOnIsOK;
  final BuildSquareWidgetCallback buildFind;
  final VoidCallback? onCompletedCallback;
  final VoidCallback onStartCallback;

  // 状态控制
  final ValueNotifier<int> reSetTag = ValueNotifier(0);
  final ValueNotifier<int> s = ValueNotifier(3); // 倒计时数值
  final ValueNotifier<bool> needFind = ValueNotifier(false);

  // 核心数据
  int? levelIndex;
  double width;
  int? size;
  Timer? _timer;

  // 缓存方块列表和位置映射
  List<SquareModel>? _allSquaresList;
  final Map<int, SquareModel> gridMap = {};

  // 关卡管理 (移除 static)
  int _currentLevel = 1;

  int get level => _currentLevel;

  set level(int l) => _currentLevel = l;

  SquareModel get nullSquareModel => allSquaresList.last;

  // 获取当前关卡信息
  LevelInfo? get levelInfo => levelIndex == null ? null : Levels.levelInfos[levelIndex!];

  List<String>? get imageAssetsList => levelInfo?.squareImageAssets;

  int get _size => size ?? levelInfo?.size ?? 3; // 默认 3x3

  double get squareWidth => width / _size;

  bool isNullSquare(SquareModel model) {
    return model.id == nullSquareModel.id;
  }

  // 懒加载初始化方块
  List<SquareModel> get allSquaresList {
    if (_allSquaresList == null) {
      _allSquaresList = List<SquareModel>.generate(
        _size * _size,
        (i) => SquareModel(
          squareImageAsset: imageAssetsList != null && i < imageAssetsList!.length ? imageAssetsList![i] : null,
          id: i,
          slidingPuzzleController: this,
        ),
      );
      // 初始化 Map
      gridMap.clear();
      for (var square in _allSquaresList!) {
        gridMap[square.locationID] = square;
      }
    }
    return _allSquaresList!;
  }

  bool _isInBounds((int, int) o) {
    return o.$1 >= 0 && o.$1 < _size && o.$2 >= 0 && o.$2 < _size;
  }

  Point<int> getSquarePointByID(int id) => Point(id % _size, id ~/ _size);

  int getLocationIDByPoint(Point<int> point) => point.y * _size + point.x;

  /// 判断是否成功复原
  bool isCompleted() => allSquaresList.every((square) => square.isOk);

  Offset getOffset(SquareModel model) {
    final dx = model.locationPoint.x * squareWidth;
    final dy = model.locationPoint.y * squareWidth;
    return Offset(dx, dy);
  }

  /// 更新控制器尺寸（当屏幕旋转或 Widget 大小改变时调用）
  void updateSize(double newWidth) {
    if (width == newWidth) return;
    width = newWidth;
    notifyListeners(); // 通知 UI 重新计算 Offset
  }

  // 增强版洗牌逻辑
  void shuffle() {
    // 确保数据已存在
    if (_allSquaresList == null) return;

    final r = Random();
    // 增加洗牌次数，确保彻底打乱
    final int steps = _size * _size * 15 * level;

    // 记录上一次移动的位置，避免立刻移回去（类似抖动）
    int lastMovedId = -1;

    for (int i = 0; i < steps; i++) {
      final nullPoint = nullSquareModel.locationPoint;

      // 获取所有可能的移动方向 (上、下、左、右)
      final candidates =
          [
            (nullPoint.x, nullPoint.y - 1),
            (nullPoint.x, nullPoint.y + 1),
            (nullPoint.x - 1, nullPoint.y),
            (nullPoint.x + 1, nullPoint.y),
          ].where((pos) => _isInBounds(pos)).toList();

      if (candidates.isEmpty) continue;

      // 随机选择一个方向
      final targetPos = candidates[r.nextInt(candidates.length)];
      final targetLocID = targetPos.$2 * _size + targetPos.$1;
      final targetSquare = gridMap[targetLocID]!;

      // 避免来回无效移动 (简单优化)
      if (targetSquare.id == lastMovedId && candidates.length > 1) {
        // 如果随机到了上一步移动的块，且还有其他选择，就重试一次
        i--;
        continue;
      }

      // 交换逻辑 (不通知 UI，只改数据)
      final nullLocID = nullSquareModel.locationID;

      // 1. 将空块移到目标位置
      nullSquareModel.updateLocationIDWithoutNotify(targetLocID);
      // 2. 将目标块移到空块原来的位置
      targetSquare.updateLocationIDWithoutNotify(nullLocID);

      lastMovedId = targetSquare.id;
    }

    // 洗牌完成后，更新所有方块的正确状态显示
    for (var square in allSquaresList) {
      if (square.isOk) {
        square.squareWidgetState.value = SquareWidgetState.ok;
      } else {
        square.squareWidgetState.value = SquareWidgetState.def;
      }
    }

    notifyListeners(); // 刷新 UI
  }

  @override
  void dispose() {
    s.value = 0;
    _timer?.cancel();
    reSetTag.dispose();
    super.dispose();
  }

  void reSet() {
    // 1. 强制清空旧数据
    _allSquaresList = null;
    gridMap.clear();

    // 2. 访问 getter 触发重新生成数据 (初始化为默认顺序)
    // 使用 _ 表示我们不需要使用返回值，仅仅是为了触发 getter 的副作用
    final _ = allSquaresList;

    // 3. 执行洗牌
    shuffle();

    // 4. 重置计数器和状态
    reSetTag.value++;

    // 5. 如果没有倒计时，直接回调开始；如果有倒计时，倒计时结束后会在 UI 层回调
    if (s.value <= 0) {
      onStartCallback();
    }
  }
  void next() {
    levelIndex = (levelIndex ?? 0) + 1;
    reSet();
  }

  void showFind(int id) {
    // 查找逻辑：仅高亮，不移动
    allSquaresList.firstWhere((e) => e.id == id).squareWidgetState.value = SquareWidgetState.find;
  }

  void onTap(SquareModel square) {
    // 1. 查找模式逻辑 (保持不变)
    if (needFind.value) {
      square.squareWidgetState.value = SquareWidgetState.find;
      needFind.value = false;
      // 1秒后自动取消高亮
      Future.delayed(const Duration(seconds: 1), () {
        // 只有当前还是 find 状态才重置，防止覆盖了后续的操作
        if (square.squareWidgetState.value == SquareWidgetState.find) {
          square.squareWidgetState.value = SquareWidgetState.def;
        }
      });
      return;
    }

    // 2. 预判：检查是否可移动 (必须同行或同列)
    final tapPoint = square.locationPoint;
    final nullPoint = nullSquareModel.locationPoint;

    if (tapPoint.x != nullPoint.x && tapPoint.y != nullPoint.y) {
      SoundTools.playDeep(); // 播放禁止移动音效
      return;
    }

    // 如果点击的是空块自己，直接返回
    if (tapPoint == nullPoint) return;

    // 3. 收集所有需要移动的方块
    // 我们需要从靠近空块的那一端开始查找，直到点击的位置
    List<SquareModel> movingSquares = [];

    if (tapPoint.x == nullPoint.x) {
      // --- 同列移动 (Y轴变化) ---
      // 判断移动方向：如果点击点在空块下方(y大)，方块要向上移；反之向下
      int step = (tapPoint.y > nullPoint.y) ? 1 : -1;

      // 从空块的下一个位置开始，一直遍历到点击的位置
      int currentY = nullPoint.y + step;
      while ((step > 0 && currentY <= tapPoint.y) || (step < 0 && currentY >= tapPoint.y)) {
        final id = getLocationIDByPoint(Point(tapPoint.x, currentY));
        final s = gridMap[id];
        if (s != null && !s.isNullSquare) movingSquares.add(s);
        currentY += step;
      }
    } else {
      // --- 同行移动 (X轴变化) ---
      int step = (tapPoint.x > nullPoint.x) ? 1 : -1;

      int currentX = nullPoint.x + step;
      while ((step > 0 && currentX <= tapPoint.x) || (step < 0 && currentX >= tapPoint.x)) {
        final id = getLocationIDByPoint(Point(currentX, tapPoint.y));
        final s = gridMap[id];
        if (s != null && !s.isNullSquare) movingSquares.add(s);
        currentX += step;
      }
    }

    // 4. 执行移动
    if (movingSquares.isNotEmpty) {
      for (var s in movingSquares) {
        // A. 视觉状态：立即设置为移动状态 (显示高亮/阴影等)
        s.squareWidgetState.value = SquareWidgetState.move;

        // B. 数据状态：计算新位置 (向空块方向移动一格)
        // 简单算法：直接交换到前一个方块(或空块)留下的位置
        // 但最简单的数学逻辑是：根据它和空块的相对位置，坐标 +/- 1
        Point<int> p = s.locationPoint;
        Point<int> newP;

        if (p.x == nullPoint.x) {
          // 同列，y 向空块方向靠近
          newP = Point(p.x, p.y + (p.y > nullPoint.y ? -1 : 1));
        } else {
          // 同行，x 向空块方向靠近
          newP = Point(p.x + (p.x > nullPoint.x ? -1 : 1), p.y);
        }

        // 更新 ID 会触发 notifyListeners -> AnimatedPositioned 动画开始
        s.locationID = getLocationIDByPoint(newP);
      }

      // C. 更新空块位置
      // 空块瞬移到点击的位置 (逻辑上交换)
      final tapLocID = getLocationIDByPoint(tapPoint);
      nullSquareModel.updateLocationIDWithoutNotify(tapLocID);

      SoundTools.playPop2();

      // D.  动画结束后重置状态
      Future.delayed(const Duration(milliseconds: 240), () {
        for (var s in movingSquares) {
          // 逻辑分支：
          // 1. 如果开启了 OK 显示，并且方块已归位 -> 设为 OK
          if (enableShowOk && s.isOk) {
            s.squareWidgetState.value = SquareWidgetState.ok;
          }
          // 2. 否则 -> 设为默认 Def
          else {
            s.squareWidgetState.value = SquareWidgetState.def;
          }
        }
      });

      // 5. 检查是否通关
      if (isCompleted()) {
        onCompletedCallback?.call();
      }
    }
  }

  void refresh() {
    notifyListeners();
  }
}
