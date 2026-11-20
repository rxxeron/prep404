import 'package:flutter/material.dart';
import 'prep404_logo.dart';

/// Brand-wordmark wrapper with a single stable API for app screens.
class Prep404Wordmark extends StatelessWidget {
  final double height;
  final double? width;
  final bool square;

  const Prep404Wordmark(
      {super.key, this.height = 32, this.width, this.square = false});

  @override
  Widget build(BuildContext context) =>
      Prep404Logo(height: height, width: width, isSquare: square);
}
