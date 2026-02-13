import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:games_services/games_services.dart' as gs;
import 'package:sliding_puzzle/cus_widget/cus_widget.dart';
import 'package:sliding_puzzle/tools/db_tools/db_tools.dart';

import '../../cus_widget/sliding_puzzle/sliding_puzzle_controller.dart';
import '../../tools/game_achievements.dart';

class SkyLadderPage extends StatefulWidget {
  const SkyLadderPage({super.key, required this.skyLadderCount});

  final int skyLadderCount;

  @override
  State<SkyLadderPage> createState() => _SkyLadderPageState();
}

class _SkyLadderPageState extends State<SkyLadderPage> with SingleTickerProviderStateMixin {
  late int skyLadderCount = widget.skyLadderCount;
  late final PageController _controller = PageController(initialPage: skyLadderCount - 1);

  SlidingPuzzleController? _slidingPuzzleController;

  late final AnimationController _animationController = AnimationController(vsync: this, duration: Duration(seconds: 50));

  void _onCompletedCallback() {
    _controller.nextPage(duration: Duration(milliseconds: 500), curve: Curves.easeInOut);
    setState(() {
      () async {
        await gs.Leaderboards.submitScore(
          score: gs.Score(androidLeaderboardID: 'CgkI6bD4m_odEAIQAQ', iOSLeaderboardID: 'sky_ladder', value: skyLadderCount),
        );
        GameAchievements.skyLeaderboardAchievements(skyLadderCount);
      }();
      skyLadderCount++;
    });
    DBTools.setSkyLadderCount(skyLadderCount);
  }

  @override
  void initState() {
    super.initState();
    _animationController.repeat(reverse: false);
  }

  final _colors2 = [
    const Color(0x00000000),
    const Color(0xe82bffd5),
    const Color(0x00000000),
    const Color(0xe800d0ff),
    const Color(0x00000000),
    // Color(0x00000000),
  ];

  final _colors = [
    const Color(0x00000000),
    const Color(0xe8ff1164),
    const Color(0x00000000),
    const Color(0xe8ff1616),
    const Color(0x00000000),
    // Color(0x00000000),
  ];

  late final animate = Tween<double>(begin: 0, end: 6.1).animate(_animationController);

  @override
  void dispose() {
    _animationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget bgC1(double r) => AnimatedBuilder(
    builder: (BuildContext context, Widget? child) {
      return AnimatedContainer(
        width: r,
        height: r,
        curve: Curves.easeIn,
        duration: const Duration(milliseconds: 2000),
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              _colors[animate.value.toInt() % _colors.length],
              _colors[(animate.value.toInt() + 1) % _colors.length],
              _colors[(animate.value.toInt() + 2) % _colors.length],
              _colors[(animate.value.toInt() + 3) % _colors.length],
              Color(0x00000000),
            ],
          ),
        ),
        child: child,
      );
    },
    animation: _animationController,
  );

  Widget bgC2(double r) => AnimatedBuilder(
    builder:
        (BuildContext context, Widget? child) => AnimatedContainer(
          width: r,
          height: r,
          curve: Curves.easeIn,
          duration: Duration(milliseconds: 2000),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                _colors2[animate.value.toInt() % _colors.length],
                _colors2[(animate.value.toInt() + 1) % _colors.length],
                _colors2[(animate.value.toInt() + 2) % _colors.length],
                _colors2[(animate.value.toInt() + 3) % _colors.length],
                Color(0x00000000),
              ],
            ),
          ),
          child: child,
        ),
    animation: _animationController,
  );

  double diagonal(double width, double height) => math.sqrt(width * width + height * height);

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xe80d003a), Color(0xff000000), Color(0xFF240039)],
        ),
      ),
      child: Builder(
        builder: (context) {
          final size = MediaQuery.of(context).size;
          final x = size.width;
          final y = size.height;
          final double r = diagonal(x, y);
          return Stack(
            children: [
              Positioned(top: -y / 4, left: -x / 4, child: Container(alignment: Alignment.center, child: bgC2(r * 0.5))),
              Positioned(bottom: -y / 2, right: -x / 2, child: Container(alignment: Alignment.center, child: bgC1(r))),
              SafeArea(
                child: Column(
                  children: [
                    Container(
                      alignment: Alignment.center,
                      width: double.infinity,
                      height: 100,
                      color: Colors.black38,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.arrow_back), color: Colors.white38),
                          Score(
                            score: skyLadderCount,
                            textStyle: TextStyle(
                              color: Color(0xCBFFFFFF),
                              fontSize: 60,
                              shadows: [Shadow(color: Colors.greenAccent, blurRadius: 40, offset: Offset(1, 1))],
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 500),
                            child:
                                _slidingPuzzleController == null
                                    ? Opacity(opacity: 0, child: IconButton(onPressed: null, icon: Icon(Icons.eighteen_mp)))
                                    : ValueListenableBuilder(
                                      valueListenable: _slidingPuzzleController!.needFind,
                                      builder:
                                          (_, bool value, _) => IconButton(
                                            onPressed:
                                                () => _slidingPuzzleController!.needFind.value = !_slidingPuzzleController!.needFind.value,
                                            icon: Icon(Icons.remove_red_eye_sharp, color: value ? Colors.amber : Colors.white),
                                          ),
                                    ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        scrollDirection: Axis.vertical,
                        reverse: true,
                        physics: NeverScrollableScrollPhysics(),
                        controller: _controller,
                        itemCount: 100,
                        itemBuilder:
                            (BuildContext context, int index) => PageViewItemWidget(
                              size: math.min(index + 3, 16),
                              onCompletedCallback: _onCompletedCallback,
                              setSlidingController: (controller) => setState(() => _slidingPuzzleController = controller),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class PageViewItemWidget extends StatefulWidget {
  const PageViewItemWidget({super.key, required this.size, required this.onCompletedCallback, required this.setSlidingController});

  final int size;

  final VoidCallback onCompletedCallback;
  final void Function(SlidingPuzzleController controller) setSlidingController;

  @override
  State<PageViewItemWidget> createState() => _PageViewItemWidgetState();
}

class _PageViewItemWidgetState extends State<PageViewItemWidget> {
  late final SlidingPuzzleController _slidingPuzzleController = SlidingPuzzleController(
    buildDefSquareWidgetCallback: buildDefNumWidget,
    enableShowOk: true, // 开启 OK 状态检查
    buildFind: buildFindNumWidget,
    buildOnIsOK: buildIsOkNumWidget,
    buildOnMove: buildMoveNumWidget,
    buildOnStart: buildMoveNumWidget,
    onCompletedCallback: widget.onCompletedCallback,
    onStartCallback: () {},
    width: 300,
    size: widget.size,
  )..s.value = 3;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1)).then((_) {
      widget.setSlidingController(_slidingPuzzleController);
    });
  }

  @override
  void dispose() {
    _slidingPuzzleController.dispose();
    super.dispose(); //
  }


  Widget buildDefNumWidget({required int id, Duration? time, VoidCallback? onAnimatorEnd}) => Container(
    alignment: Alignment.center,
    margin: EdgeInsets.all(1.5),
    decoration: BoxDecoration(
      // color: value,
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x3D09ACAC), Color(0x3D030D57)]),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white12, width: 1.5),
    ),
    child: LayoutBuilder(
      builder: (context, c) {
        final fontSize = id > 99 ? c.maxWidth / 3 : c.maxWidth / 2;
        return Text(
          '$id',
          textAlign: TextAlign.center,
          style: TextStyle(
            shadows: [Shadow(color: Colors.black87, offset: Offset(1, 1), blurRadius: 16)],
            fontWeight: FontWeight.bold,
            fontSize: fontSize,
            color: Colors.white,
          ),
        );
      },
    ),
  );

  Widget buildMoveNumWidget({required int id, Duration? time, VoidCallback? onAnimatorEnd}) => TweenAnimationBuilder(
    duration: Duration(milliseconds: 300),
    curve: Curves.easeInOut,
    onEnd: onAnimatorEnd,
    tween: ColorTween(begin: Color(0xCD70FFFF),
        end: Color(0x3D09ACAC)),
    builder:
        (BuildContext context, Color? value, Widget? child) => Container(
          alignment: Alignment.center,
          margin: EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            // color: value,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [value ?? Color(0x3D09ACAC), Color(0x3D030D57)],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white12, width: 1.5),
          ),
          child: child,
        ),
    child: LayoutBuilder(
      builder: (context, c) {
        final fontSize = id > 99 ? c.maxWidth / 3 : c.maxWidth / 2;
        return Text(
          '$id',
          textAlign: TextAlign.center,
          style: TextStyle(
            shadows: [Shadow(color: Colors.black87, offset: Offset(1, 1), blurRadius: 16)],
            fontWeight: FontWeight.bold,
            fontSize: fontSize,
            color: Colors.white,
          ),
        );
      },
    ),
  );
  Widget buildFindNumWidget({required int id, Duration? time, VoidCallback? onAnimatorEnd}) => TweenAnimationBuilder(
    duration: Duration(milliseconds: 900),
    curve: Curves.easeInOut,
    onEnd: onAnimatorEnd,
    tween: ColorTween(begin: Color(0xFFFF8903),
        end: Color(0xFF673700)),
    builder:
        (BuildContext context, Color? value, Widget? child) => Container(
      alignment: Alignment.center,
      margin: EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        // color: value,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [value ?? Color(0x3D09ACAC), Color(0x3D030D57)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12, width: 1.5),
      ),
      child: child,
    ),
    child: LayoutBuilder(
      builder: (context, c) {
        final fontSize = id > 99 ? c.maxWidth / 3 : c.maxWidth / 2;
        return Text(
          '$id',
          textAlign: TextAlign.center,
          style: TextStyle(
            shadows: [Shadow(color: Colors.black87, offset: Offset(1, 1), blurRadius: 16)],
            fontWeight: FontWeight.bold,
            fontSize: fontSize,
            color: Colors.white,
          ),
        );
      },
    ),
  );

  Widget buildIsOkNumWidget({required int id, Duration? time, VoidCallback? onAnimatorEnd}) => Container(
    alignment: Alignment.center,
    margin: EdgeInsets.all(1.5),
    decoration: BoxDecoration(
      // color: value,
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [ Color(0xDF001C60),
        Color(0xD75A0606)]),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white12, width: 1.5),
    ),
    child: LayoutBuilder(
      builder: (context, c) {
        final fontSize = id > 99 ? c.maxWidth / 3 : c.maxWidth / 2;
        return Text(
          '$id',
          textAlign: TextAlign.center,
          style: TextStyle(
            shadows: [Shadow(color: Color(0xF5FF4470), offset: Offset(1, 1), blurRadius: 16)],
            fontWeight: FontWeight.bold,
            fontSize: fontSize,
            color: Colors.white,
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    return GlassCard2(
      sigma: 16,

      radius: Radius.circular(16),
      child: Container(
        padding: EdgeInsets.all(12), // 内边距
        child: Builder(
          builder: (context) {
            final dw = MediaQuery.of(context).size.width;
            final dy = MediaQuery.of(context).size.height;
            double size = 288;
            if (dw > 600 && dy > 900) {
              size = 550;
            }
            return SlidingPuzzle(width: size, height: size, slidingPuzzleController: _slidingPuzzleController);
          },
        ),
      ),
    );
  }
}

class GlassCard2 extends StatelessWidget {
  const GlassCard2({super.key, required this.child, required this.radius, this.lightColor, this.sigma = 30});

  final Radius radius;

  final double sigma;

  final Widget child;
  final Color? lightColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: double.infinity,
              width: double.infinity,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black54, width: 1.5),
                borderRadius: BorderRadius.all(Radius.elliptical(radius.x + 1, radius.y + 1)),
              ),
              child: BackdropFilter(filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: Container()),
            ),
          ),
          Container(
            clipBehavior: Clip.hardEdge,
            margin: EdgeInsets.all(1.3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(radius),
              gradient: LinearGradient(
                colors: [Color(0x3C272424), Color(0x3C000000)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              // color: Color(0x0fffffff),
              border: Border.all(color: Colors.white54, width: 0.2),
              boxShadow: [if (lightColor != null) BoxShadow(blurRadius: 30, offset: Offset(2, 2), color: lightColor!)],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}
