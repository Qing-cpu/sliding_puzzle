import 'package:flutter/material.dart';
import 'package:sliding_puzzle/cus_widget/sliding_puzzle/sliding_puzzle_controller.dart';
import 'package:sliding_puzzle/cus_widget/sliding_puzzle/square_model.dart';

import '../countdown.dart';

class SlidingPuzzle extends StatefulWidget {
  const SlidingPuzzle({
    super.key,
    required this.slidingPuzzleController,
    required this.width,
    required this.height,
  });

  final SlidingPuzzleController slidingPuzzleController;
  final double width;
  final double height;

  @override
  State<SlidingPuzzle> createState() => _SlidingPuzzleState();
}

class _SlidingPuzzleState extends State<SlidingPuzzle> with SingleTickerProviderStateMixin {
  SlidingPuzzleController get controller => widget.slidingPuzzleController;
  OverlayEntry? _overlayEntry;
  double fontSize = 50;

  @override
  void initState() {
    super.initState();
    // 1. 初始化尺寸
    controller.updateSize(widget.width);

    // 2. 只有在第一次没有数据时才重置，避免热重载丢失进度
    // 如果你需要每次进入都重置，保留 controller.reSet();
    controller.reSet();

    // 3. 监听倒计时和重置信号
    controller.s.addListener(_handleReSetTagChange);

    // 4. 如果有倒计时，显示倒计时
    if (controller.s.value > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showCountdown(fontSize));
    }
  }

  @override
  void didUpdateWidget(SlidingPuzzle oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 处理窗口大小变化或父组件约束变化
    if (widget.width != oldWidget.width) {
      controller.updateSize(widget.width);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 简单的屏幕适配逻辑
    if (MediaQuery.of(context).size.width > 600) {
      fontSize = 100;
    }
  }

  @override
  void dispose() {
    _removeOverlayEntry();
    controller.s.removeListener(_handleReSetTagChange);
    super.dispose();
  }

  void _removeOverlayEntry() {
    if (_overlayEntry != null && _overlayEntry!.mounted) {
      _overlayEntry?.remove();
      _overlayEntry = null;
    }
  }

  void _handleReSetTagChange() {
    // 倒计时结束，移除遮罩
    if (controller.s.value == 0) {
      _removeOverlayEntry();
    }
    // 开始倒计时
    if (controller.s.value > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showCountdown(fontSize));
    }
  }

  void _showCountdown(double fontSize) {
    _removeOverlayEntry();
    if (controller.s.value > 0) {
      final overlay = Overlay.of(context);
      _overlayEntry = OverlayEntry(
        builder: (BuildContext context) => Material(
          color: Colors.transparent,
          child: Container(
            color: Colors.black54, // 半透明背景，防止点击穿透
            alignment: Alignment.center,
            child: LayoutBuilder(
              builder: (context, c) {
                double size = c.maxWidth > 600 ? 160 : 80;
                return SizedBox(
                  width: size,
                  height: size,
                  child: Countdown(
                    fontSize: fontSize,
                    count: controller.s.value,
                    overCallback: () {
                      _removeOverlayEntry();
                      controller.s.value = 0;
                      controller.onStartCallback();
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );
      overlay.insert(_overlayEntry!);
    }
  }

  /// 构建单个滑块 Widget
  Widget buildPuzzleSquare(SquareModel square) {
    // 使用 AnimatedPositioned 自动处理位置变化的动画
    // 它是 Stack 的直接子组件
    return AnimatedPositioned(
      key: ValueKey(square.id), // 重要：保持 Key 一致，Flutter 才能识别是同一个组件在移动
      duration: const Duration(milliseconds: 80), // 移动动画时长
      curve: Curves.easeInOut,
      left: square.offset.dx,
      top: square.offset.dy,
      child: GestureDetector(
        onTap: () => controller.onTap(square),
        child: square.isNullSquare
            ? SizedBox(
          width: controller.squareWidth,
          height: controller.squareWidth,
          // 空块通常不可见，或者显示为背景
        )
            : SizedBox(
          width: controller.squareWidth,
          height: controller.squareWidth,
          child: ValueListenableBuilder<SquareWidgetState>(
            valueListenable: square.squareWidgetState,
            builder: (context, state, _) {
              // 根据状态构建不同的外观 (普通, 移动中, 完成, 提示等)
              return switch (state) {
                SquareWidgetState.def => controller.buildDefSquareWidgetCallback(id: square.id),
                SquareWidgetState.move => controller.buildOnMove(
                  id: square.id,
                  onAnimatorEnd: () => square.squareWidgetState.value = SquareWidgetState.def,
                ),
                SquareWidgetState.start => controller.buildOnStart(
                  id: square.id,
                  onAnimatorEnd: () => square.squareWidgetState.value = SquareWidgetState.def,
                ),
                SquareWidgetState.ok => controller.buildOnIsOK(id: square.id),
                SquareWidgetState.find => controller.buildFind(
                  id: square.id,
                  onAnimatorEnd: () => square.squareWidgetState.value = SquareWidgetState.def,
                ),
              };
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        // color: Colors.grey[200], // 可选：添加背景色方便调试
      ),
      // 监听重置信号 (reSetTag)，重置时重建整个 Stack
      child: ValueListenableBuilder<int>(
        valueListenable: controller.reSetTag,
        builder: (_, __, ___) {
          // 监听 controller 自身的变化 (notifyListeners)，移动时重建 Stack 里的 Positioned
          return ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return Stack(
                children: [
                  // 1. 生成所有方块
                  ...controller.allSquaresList.map(buildPuzzleSquare),

                  // 2. 游戏未开始时的遮罩层 (倒计时期间)
                  ValueListenableBuilder<int>(
                    valueListenable: controller.s,
                    builder: (context, s, _) {
                      if (s > 0) {
                        return Positioned.fill(
                          child: Container(color: Colors.transparent), // 占位，防止点击
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  )
                ],
              );
            },
          );
        },
      ),
    );
  }
}