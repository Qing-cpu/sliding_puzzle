import 'package:flutter/material.dart';

class ShakeScaleWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final bool isPlaying; // 控制是否播放

  const ShakeScaleWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1000), // 动画总时长 1秒
    this.isPlaying = true,
  });

  @override
  State<ShakeScaleWidget> createState() => _ShakeScaleWidgetState();
}

class _ShakeScaleWidgetState extends State<ShakeScaleWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    // 1. 定义缩放剧本：多次放大缩小
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 20), // 放大
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.9), weight: 20), // 缩小
      TweenSequenceItem(tween: Tween(begin: 0.9, end: 1.1), weight: 20), // 再放大
      TweenSequenceItem(tween: Tween(begin: 1.1, end: 0.95), weight: 20), // 再缩小
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.0), weight: 20), // 恢复
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    // 2. 定义旋转剧本：左右抖动
    // 0.05 弧度大约是 3度
    _rotateAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.05), weight: 10), // 左歪
      TweenSequenceItem(tween: Tween(begin: -0.05, end: 0.05), weight: 20), // 右歪
      TweenSequenceItem(tween: Tween(begin: 0.05, end: -0.05), weight: 20), // 左歪
      TweenSequenceItem(tween: Tween(begin: -0.05, end: 0.05), weight: 20), // 右歪
      TweenSequenceItem(tween: Tween(begin: 0.05, end: 0.0), weight: 10), // 回正
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    if (widget.isPlaying) {
      _startAnim();
    }
  }

  void _startAnim() {
    // repeat(reverse: false) 会一直循环播放
    // forward() 只播放一次
    _controller.repeat(reverse: false);
  }

  @override
  void didUpdateWidget(covariant ShakeScaleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
        _controller.reset(); // 停止时重置回原样
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.rotate(
          angle: _rotateAnimation.value, // 应用旋转
          child: Transform.scale(
            scale: _scaleAnimation.value, // 应用缩放
            child: widget.child,
          ),
        );
      },
    );
  }
}
