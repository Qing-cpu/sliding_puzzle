import 'package:flutter/material.dart';
import 'package:sliding_puzzle/cus_widget/float_widget.dart';
import 'package:sliding_puzzle/cus_widget/photo_frame_has_dividing_line.dart';
import 'package:sliding_puzzle/tools/levels/level_info.dart';

class ImageHelpPage extends StatelessWidget {
  const ImageHelpPage({super.key, required this.levelInfo});

  final LevelInfo levelInfo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FloatWidget(
          child: Hero(
            tag: levelInfo.id,
            child: PhotoFrameHasDivingLine(
              count: levelInfo.size,
              onTap: (int id) {
                Navigator.of(context).pop(id);
              },
              size: 300,
              image: Image.asset(levelInfo.imageAssets),
            ),
          ),
        ),
      ),
    );
  }
}
