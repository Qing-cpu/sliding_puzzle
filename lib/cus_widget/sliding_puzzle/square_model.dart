import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:sliding_puzzle/cus_widget/sliding_puzzle/sliding_puzzle_controller.dart';

enum SquareWidgetState { def, move, start, find, ok }

class SquareModel {
  SquareModel({required this.squareImageAsset, required this.id, required this.slidingPuzzleController}) {
    // 【修复点 2】初始化时如果位置正确，直接显示 OK 状态
    if (isOk) {
      squareWidgetState.value = SquareWidgetState.ok;
    } else {
      squareWidgetState.value = SquareWidgetState.def;
    }
  }

  final int id;
  final String? squareImageAsset;
  final SlidingPuzzleController slidingPuzzleController;

  // 内部维护逻辑坐标
  late Point<int> _locationPoint = slidingPuzzleController.getSquarePointByID(id);

  Point<int> get locationPoint => _locationPoint;

  // 获取当前的 ID (基于位置)
  int get locationID => slidingPuzzleController.getLocationIDByPoint(_locationPoint);

  // 获取 UI 偏移量 (UI 直接读取此属性)
  Offset get offset => slidingPuzzleController.getOffset(this);

  // 设置新的位置 ID
  set locationID(int newLocationID) {
    final newPoint = slidingPuzzleController.getSquarePointByID(newLocationID);
    if (_locationPoint == newPoint) return;

    _locationPoint = newPoint;
    slidingPuzzleController.gridMap[newLocationID] = this;
    slidingPuzzleController.notifyListeners();

    // 移动后的状态检查逻辑
    if (isOk) {
      // 延迟一点显示成功状态，增加视觉节奏感
      Future.delayed(const Duration(milliseconds: 200)).then((_) {
        // 再次检查确认（防止快速移动后又移走了）
        if (isOk) squareWidgetState.value = SquareWidgetState.ok;
      });
    } else {
      // 移出正确位置，恢复默认状态
      squareWidgetState.value = SquareWidgetState.def;
    }
  }
  /// 仅更新数据不通知 UI (用于洗牌)
  void updateLocationIDWithoutNotify(int newLocationID) {
    final newPoint = slidingPuzzleController.getSquarePointByID(newLocationID);
    _locationPoint = newPoint;
    slidingPuzzleController.gridMap[newLocationID] = this;
  }

  Point<int> get nullLocationPoint => slidingPuzzleController.nullSquareModel.locationPoint;

  // 判断是否在正确位置
  bool get isOk => slidingPuzzleController.getLocationIDByPoint(_locationPoint) == id;

  // 判断是否可移动 (与空块同行或同列)
  bool get canMove => _locationPoint.x == nullLocationPoint.x || _locationPoint.y == nullLocationPoint.y;

  final ValueNotifier<SquareWidgetState> squareWidgetState = ValueNotifier(SquareWidgetState.start);

  bool get isNullSquare => slidingPuzzleController.isNullSquare(this);
}
