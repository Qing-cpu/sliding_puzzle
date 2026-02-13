import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:sliding_puzzle/cus_widget/sliding_puzzle/sliding_puzzle_controller.dart';

enum SquareWidgetState { def, move, start, find, ok }

class SquareModel {
  SquareModel({required this.squareImageAsset, required this.id, required this.slidingPuzzleController}); // 移除构造函数中的状态初始化逻辑，默认为 def 即可

  final int id;
  final String? squareImageAsset;
  final SlidingPuzzleController slidingPuzzleController;

  late Point<int> _locationPoint = slidingPuzzleController.getSquarePointByID(id);

  Point<int> get locationPoint => _locationPoint;

  int get locationID => slidingPuzzleController.getLocationIDByPoint(_locationPoint);

  Offset get offset => slidingPuzzleController.getOffset(this);

  // 状态默认为 def
  final ValueNotifier<SquareWidgetState> squareWidgetState = ValueNotifier(SquareWidgetState.def);

  // 【优化点 1】Setter 只负责更新数据和通知位移，不负责状态逻辑
  set locationID(int newLocationID) {
    if (locationID == newLocationID) return;

    // 更新坐标
    final newPoint = slidingPuzzleController.getSquarePointByID(newLocationID);
    _locationPoint = newPoint;
    slidingPuzzleController.gridMap[newLocationID] = this;

    // 通知 UI 刷新位置 (AnimatedPositioned 会处理动画)
    slidingPuzzleController.refresh();
  }

  // 仅在 Controller 检查游戏结束时使用
  bool get isOk => slidingPuzzleController.getLocationIDByPoint(_locationPoint) == id;

  // 用于辅助判断
  void updateLocationIDWithoutNotify(int newLocationID) {
    final newPoint = slidingPuzzleController.getSquarePointByID(newLocationID);
    _locationPoint = newPoint;
    slidingPuzzleController.gridMap[newLocationID] = this;
  }

  Point<int> get nullLocationPoint => slidingPuzzleController.nullSquareModel.locationPoint;

  bool get canMove => _locationPoint.x == nullLocationPoint.x || _locationPoint.y == nullLocationPoint.y;

  bool get isNullSquare => slidingPuzzleController.isNullSquare(this);
}
