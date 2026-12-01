import 'dart:io';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'label_text.dart';

class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.item,
    required this.side,
    this.height = 200,
    this.width = double.infinity,
    this.radius = 16,
    this.show_label = true,
  });

  final Item item;
  final PhotoSide side;
  final double height;
  final double width;
  final double radius;
  final bool show_label;

  @override
  Widget build(BuildContext context) {
    if (!item.has_photo(side)) return _placeholder(context, null);
    final state = AppScope.read(context);
    return FutureBuilder<String?>(
      future: state.client.photo_path(state.token, item.id, side),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _placeholder(context, null, loading: true);
        }
        final path = snapshot.data;
        if (path == null) return _placeholder(context, 'Photo Unavailable');
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: width,
            height: height,
            child: Image.file(
              File(path),
              fit: BoxFit.cover,
              cacheWidth: width.isFinite ? (width * 2).round() : 900,
              errorBuilder: (_, __, ___) =>
                  _placeholder(context, 'Photo Unavailable'),
            ),
          ),
        );
      },
    );
  }

  Widget _placeholder(BuildContext context, String? message, {bool loading = false}) {
    final color = AppColors.for_denomination(item.denomination);
    final lighter = Color.lerp(color, Colors.white, 0.35)!;
    final darker = Color.lerp(color, Colors.black, 0.25)!;
    final text =
        message ?? (side == PhotoSide.front ? 'No Front Photo' : 'No Back Photo');
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lighter, color, darker],
          stops: const [0, 0.55, 1],
        ),
      ),
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.payments_outlined,
                  color: Colors.white,
                  size: (height * 0.3).clamp(18, 56).toDouble(),
                ),
                if (show_label && height >= 90) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: LabelText(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
