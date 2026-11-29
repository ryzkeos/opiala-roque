import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import 'app_icon.dart';

class PhotoView extends StatefulWidget {
  const PhotoView(
    this.upload_id, {
    super.key,
    required this.label,
    this.height = 180,
  });
  final int? upload_id;
  final String label;
  final double height;

  @override
  State<PhotoView> createState() => _PhotoViewState();
}

class _PhotoViewState extends State<PhotoView> {
  Future<Uint8List>? _bytes;
  int? _loaded_id;

  @override
  Widget build(BuildContext context) {
    final id = widget.upload_id;
    if (id != null && id != _loaded_id) {
      _loaded_id = id;
      _bytes = AppScope.of(context).api.photo(id);
    }
    final colors = AppColors.of(context);
    Widget placeholder() => Center(
      child: AppIcon('camera', size: Sizes.ICON_LARGE, color: colors.muted),
    );
    return Semantics(
      image: true,
      label: widget.label,
      child: Container(
        height: widget.height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(Radii.MEDIUM),
        ),
        child: id == null
            ? placeholder()
            : FutureBuilder<Uint8List>(
                future: _bytes,
                builder: (context, snapshot) => snapshot.hasData
                    ? Image.memory(
                        snapshot.data!,
                        fit: BoxFit.contain,
                        cacheHeight: (widget.height * 3).round(),
                        errorBuilder: (_, __, ___) => placeholder(),
                      )
                    : placeholder(),
              ),
      ),
    );
  }
}
