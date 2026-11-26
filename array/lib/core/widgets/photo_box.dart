import 'package:flutter/material.dart';

import '../storage/photo_store.dart';

class PhotoBox extends StatelessWidget {
  const PhotoBox({
    super.key,
    required this.color,
    this.width,
    this.height,
    this.radius = 12,
    this.label,
    this.glyph_size = 28,
    this.show_glyph = true,
    this.photo,
  });

  final Color color;
  final double? width;
  final double? height;
  final double radius;
  final String? label;
  final double glyph_size;
  final bool show_glyph;
  final String? photo;

  @override
  Widget build(BuildContext context) {
    final file = PhotoStore.file_for(photo);
    if (file == null) return _placeholder();
    final w = width;
    final cache = (w != null && w.isFinite) ? (w * 2).round() : 900;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: Image.file(
          file,
          fit: BoxFit.cover,
          cacheWidth: cache,
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      ),
    );
  }

  Widget _placeholder() {
    final lighter = Color.lerp(color, Colors.white, 0.35)!;
    final darker = Color.lerp(color, Colors.black, 0.25)!;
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              right: -glyph_size * 0.5,
              bottom: -glyph_size * 0.6,
              child: Container(
                width: glyph_size * 3,
                height: glyph_size * 3,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(30),
                ),
              ),
            ),
            if (show_glyph)
              Center(
                child: Text(
                  '₱',
                  style: TextStyle(
                    fontSize: glyph_size,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withAlpha(220),
                  ),
                ),
              ),
            if (label != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
