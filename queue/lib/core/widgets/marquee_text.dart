import 'package:flutter/material.dart';

class MarqueeText extends StatefulWidget {
  const MarqueeText(
    this.text, {
    super.key,
    this.style,
    this.text_align = TextAlign.start,
    this.pause = const Duration(milliseconds: 1400),
    this.speed = 38,
  });

  final String text;
  final TextStyle? style;
  final TextAlign text_align;
  final Duration pause;
  final double speed;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  double _slide_ms = 0;
  double _pause_ms = 0;
  double _applied_overflow = -1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _configure(double overflow) {
    if ((overflow - _applied_overflow).abs() < 0.5) return;
    _applied_overflow = overflow;
    _slide_ms = (overflow / widget.speed * 1000).clamp(700, 60000).toDouble();
    _pause_ms = widget.pause.inMilliseconds.toDouble();
    final total = _slide_ms * 2 + _pause_ms * 2;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.duration = Duration(milliseconds: total.round());
      _controller.repeat();
    });
  }

  void _stop() {
    if (_applied_overflow == -1) return;
    _applied_overflow = -1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.stop();
    });
  }

  double _progress(double value) {
    final total = _slide_ms * 2 + _pause_ms * 2;
    final at = value * total;
    if (at < _slide_ms) return Curves.easeInOut.transform(at / _slide_ms);
    if (at < _slide_ms + _pause_ms) return 1;
    if (at < _slide_ms * 2 + _pause_ms) {
      final back = (at - _slide_ms - _pause_ms) / _slide_ms;
      return 1 - Curves.easeInOut.transform(back);
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final scaler = MediaQuery.textScalerOf(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        final overflow = painter.width - constraints.maxWidth;
        final height = painter.height;
        painter.dispose();
        if (overflow <= 0.5 || !constraints.hasBoundedWidth) {
          _stop();
          return Text(
            widget.text,
            style: widget.style,
            maxLines: 1,
            softWrap: false,
            textAlign: widget.text_align,
            overflow: TextOverflow.clip,
          );
        }
        if (!animate) {
          _stop();
          return Text(
            widget.text,
            style: widget.style,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          );
        }
        _configure(overflow);
        return ClipRect(
          child: SizedBox(
            width: constraints.maxWidth,
            height: height,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final shift = -overflow * _progress(_controller.value);
                return Transform.translate(
                  offset: Offset(shift, 0),
                  child: child,
                );
              },
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: 0,
                maxWidth: double.infinity,
                child: Text(
                  widget.text,
                  style: widget.style,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
