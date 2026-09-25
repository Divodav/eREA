import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

class ReaLogo extends StatelessWidget {
  final double fontSize;
  final bool inverted;

  const ReaLogo({
    super.key,
    this.fontSize = 32,
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'R',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: inverted ? ReaColors.white : ReaColors.black,
            ),
          ),
          TextSpan(
            text: 'E',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: inverted ? ReaColors.white : ReaColors.black,
            ),
          ),
          TextSpan(
            text: 'A',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: ReaColors.yellow,
            ),
          ),
        ],
      ),
    );
  }
}
