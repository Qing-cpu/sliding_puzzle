import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

// Please ensure these paths match your project structure
import 'package:sliding_puzzle/cus_widget/sliding_puzzle/square_model.dart';
import 'package:sliding_puzzle/tools/levels/level_info.dart';
import 'package:sliding_puzzle/tools/levels/levels.dart';
import 'package:sliding_puzzle/tools/sound/sound_tools.dart';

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
    this.enableShowOk = true,
    required this.width,
  });

  final bool enableShowOk;

  final BuildSquareWidgetCallback buildDefSquareWidgetCallback;
  final BuildSquareWidgetCallback buildOnStart;
  final BuildSquareWidgetCallback buildOnMove;
  final BuildSquareWidgetCallback buildOnIsOK;
  final BuildSquareWidgetCallback buildFind;
  final VoidCallback? onCompletedCallback;
  final VoidCallback onStartCallback;

  final ValueNotifier<int> reSetTag = ValueNotifier(0);
  final ValueNotifier<int> s = ValueNotifier(3);
  final ValueNotifier<bool> needFind = ValueNotifier(false);

  int? levelIndex;
  double width;
  int? size;
  Timer? _timer;

  List<SquareModel>? _allSquaresList;
  final Map<int, SquareModel> gridMap = {};

  // FIX 2: Simplified level variable (removed unnecessary getter/setter)
  int level = 1;

  SquareModel get nullSquareModel => allSquaresList.last;

  LevelInfo? get levelInfo => levelIndex == null ? null : Levels.levelInfos[levelIndex!];

  List<String>? get imageAssetsList => levelInfo?.squareImageAssets;

  int get _size => size ?? levelInfo?.size ?? 3;

  double get squareWidth => width / _size;

  bool isNullSquare(SquareModel model) {
    return model.id == nullSquareModel.id;
  }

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

  bool isCompleted() => allSquaresList.every((square) => square.isOk);

  Offset getOffset(SquareModel model) {
    final dx = model.locationPoint.x * squareWidth;
    final dy = model.locationPoint.y * squareWidth;
    return Offset(dx, dy);
  }

  void updateSize(double newWidth) {
    if (width == newWidth) return;
    width = newWidth;
    notifyListeners();
  }

  void shuffle() {
    if (_allSquaresList == null) return;

    final r = Random();
    final int steps = _size * _size * 15 * level;

    int lastMovedId = -1;

    for (int i = 0; i < steps; i++) {
      final nullPoint = nullSquareModel.locationPoint;

      final candidates =
      [
        (nullPoint.x, nullPoint.y - 1),
        (nullPoint.x, nullPoint.y + 1),
        (nullPoint.x - 1, nullPoint.y),
        (nullPoint.x + 1, nullPoint.y),
      ].where((pos) => _isInBounds(pos)).toList();

      if (candidates.isEmpty) continue;

      final targetPos = candidates[r.nextInt(candidates.length)];
      final targetLocID = targetPos.$2 * _size + targetPos.$1;
      final targetSquare = gridMap[targetLocID]!;

      if (targetSquare.id == lastMovedId && candidates.length > 1) {
        i--;
        continue;
      }

      final nullLocID = nullSquareModel.locationID;

      nullSquareModel.updateLocationIDWithoutNotify(targetLocID);
      targetSquare.updateLocationIDWithoutNotify(nullLocID);

      lastMovedId = targetSquare.id;
    }

    for (var square in allSquaresList) {
      if (square.isOk) {
        square.squareWidgetState.value = SquareWidgetState.ok;
      } else {
        square.squareWidgetState.value = SquareWidgetState.def;
      }
    }

    notifyListeners();
  }

  @override
  void dispose() {
    s.value = 0;
    _timer?.cancel();
    reSetTag.dispose();
    super.dispose();
  }

  void reSet() {
    _allSquaresList = null;
    gridMap.clear();

    // FIX 1: Use wildcard _ to ignore return value but trigger getter
    final _ = allSquaresList;

    shuffle();

    reSetTag.value++;

    if (s.value <= 0) {
      onStartCallback();
    }
  }

  void next() {
    levelIndex = (levelIndex ?? 0) + 1;
    reSet();
  }

  void showFind(int id) {
    allSquaresList.firstWhere((e) => e.id == id).squareWidgetState.value = SquareWidgetState.find;
  }

  void onTap(SquareModel square) {
    if (needFind.value) {
      square.squareWidgetState.value = SquareWidgetState.find;
      needFind.value = false;
      Future.delayed(const Duration(seconds: 1), () {
        if (square.squareWidgetState.value == SquareWidgetState.find) {
          square.squareWidgetState.value = SquareWidgetState.def;
        }
      });
      return;
    }

    final tapPoint = square.locationPoint;
    final nullPoint = nullSquareModel.locationPoint;

    if (tapPoint.x != nullPoint.x && tapPoint.y != nullPoint.y) {
      SoundTools.playDeep();
      return;
    }

    if (tapPoint == nullPoint) return;

    List<SquareModel> movingSquares = [];

    if (tapPoint.x == nullPoint.x) {
      int step = (tapPoint.y > nullPoint.y) ? 1 : -1;
      int currentY = nullPoint.y + step;
      while ((step > 0 && currentY <= tapPoint.y) || (step < 0 && currentY >= tapPoint.y)) {
        final id = getLocationIDByPoint(Point(tapPoint.x, currentY));
        final s = gridMap[id];
        if (s != null && !s.isNullSquare) movingSquares.add(s);
        currentY += step;
      }
    } else {
      int step = (tapPoint.x > nullPoint.x) ? 1 : -1;
      int currentX = nullPoint.x + step;
      while ((step > 0 && currentX <= tapPoint.x) || (step < 0 && currentX >= tapPoint.x)) {
        final id = getLocationIDByPoint(Point(currentX, tapPoint.y));
        final s = gridMap[id];
        if (s != null && !s.isNullSquare) movingSquares.add(s);
        currentX += step;
      }
    }

    if (movingSquares.isNotEmpty) {
      for (var s in movingSquares) {
        s.squareWidgetState.value = SquareWidgetState.move;

        Point<int> p = s.locationPoint;
        Point<int> newP;

        if (p.x == nullPoint.x) {
          newP = Point(p.x, p.y + (p.y > nullPoint.y ? -1 : 1));
        } else {
          newP = Point(p.x + (p.x > nullPoint.x ? -1 : 1), p.y);
        }

        s.locationID = getLocationIDByPoint(newP);
      }

      final tapLocID = getLocationIDByPoint(tapPoint);
      nullSquareModel.updateLocationIDWithoutNotify(tapLocID);

      SoundTools.playPop2();

      Future.delayed(const Duration(milliseconds: 240), () {
        for (var s in movingSquares) {
          if (enableShowOk && s.isOk) {
            s.squareWidgetState.value = SquareWidgetState.ok;
          }
          else {
            s.squareWidgetState.value = SquareWidgetState.def;
          }
        }
      });

      if (isCompleted()) {
        onCompletedCallback?.call();
      }
    }
  }

  void refresh() {
    notifyListeners();
  }
}