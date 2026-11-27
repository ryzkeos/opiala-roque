import 'package:flutter/material.dart';

class LabelText extends StatelessWidget {
  const LabelText(
    this.text, {
    super.key,
    this.style,
    this.text_align,
    this.max_lines = 1,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? text_align;
  final int max_lines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: style,
      textAlign: text_align,
      maxLines: max_lines,
      softWrap: max_lines > 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
