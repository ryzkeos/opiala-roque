import 'package:flutter/material.dart';

import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import 'app_icon.dart';

class PhotoView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final api = AppScope.of(context).api;
    final colors = AppColors.of(context);
    Widget placeholder() => Center(
      child: AppIcon('camera', size: Sizes.ICON_LARGE, color: colors.muted),
    );
    return Semantics(
      image: true,
      label: label,
      child: Container(
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(Radii.MEDIUM),
        ),
        child: upload_id == null
            ? placeholder()
            : Image.network(
                api.upload_url(upload_id!),
                headers: api.auth_headers,
                fit: BoxFit.contain,
                cacheHeight: (height * 3).round(),
                errorBuilder: (_, __, ___) => placeholder(),
              ),
      ),
    );
  }
}
