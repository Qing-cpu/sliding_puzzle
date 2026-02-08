import 'package:flutter/material.dart';

class DividingLineWidget extends StatelessWidget {
  const DividingLineWidget({
    super.key,
    required this.child,
    this.count = 3,
    this.lineColor = Colors.grey,
    this.strokeWidth = 1.0,
    this.radius = 0.0, // 新增：支持自定义圆角半径
    this.onTap,
  });

  final Widget child;
  final int count;
  final Color lineColor;
  final double strokeWidth;
  final double radius; // 保存圆角值
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    // 1. 使用 ClipRRect 裁剪整个组件（包括子组件和网格线）
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          // 底层内容
          child,

          // 中层：网格绘制
          if (count > 0)
            Positioned.fill(
              child: CustomPaint(
                // 传入 radius 给画笔
                painter: _GridPainter(count, lineColor, strokeWidth, radius),
              ),
            ),

          // 顶层：手势检测
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _handleTap(details, constraints),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _handleTap(TapUpDetails details, BoxConstraints constraints) {
    if (onTap == null) return;
    if (count <= 0) {
      onTap!(0);
      return;
    }

    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final double cellW = width / count;
    final double cellH = height / count;

    int col = (details.localPosition.dx / cellW).floor().clamp(0, count - 1);
    int row = (details.localPosition.dy / cellH).floor().clamp(0, count - 1);

    onTap!(row * count + col);
  }
}

class _GridPainter extends CustomPainter {
  final int count;
  final Color lineColor;
  final double strokeWidth;
  final double radius; // 接收圆角

  _GridPainter(this.count, this.lineColor, this.strokeWidth, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke; // 空心线

    final double stepX = size.width / count;
    final double stepY = size.height / count;

    // 1. 绘制内部垂直线
    for (int i = 1; i < count; i++) {
      double x = stepX * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // 2. 绘制内部水平线
    for (int i = 1; i < count; i++) {
      double y = stepY * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // 3. 绘制外边框 (关键修改：使用 drawRRect 绘制圆角矩形边框)
    if (radius > 0) {
      final rect = Offset.zero & size;
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
      canvas.drawRRect(rrect, paint);
    } else {
      // 如果没有圆角，才画普通矩形
      canvas.drawRect(Offset.zero & size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.count != count ||
          oldDelegate.lineColor != lineColor ||
          oldDelegate.radius != radius;
}