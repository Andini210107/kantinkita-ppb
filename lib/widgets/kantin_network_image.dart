import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class KantinNetworkImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;

  const KantinNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.fastfood_outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) {
      return _fallback();
    }

    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: width,
          height: height,
          color: AppTheme.surfaceSubtle,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.primary,
            ),
          ),
        );
      },
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: AppTheme.surfaceSubtle,
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        size: 32,
        color: AppTheme.textMuted,
      ),
    );
  }
}
