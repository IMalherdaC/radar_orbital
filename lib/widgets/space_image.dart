import 'package:flutter/material.dart';

import '../main.dart';

/// Image.network com indicador de carregamento e erro amigável.
/// [fallbackUrl] é tentada se a [url] principal falhar
/// (ex.: versão "~medium" inexistente -> volta para a miniatura).
class SpaceImage extends StatelessWidget {
  const SpaceImage({
    super.key,
    required this.url,
    this.fallbackUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.compact = false,
  });

  final String url;
  final String? fallbackUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _error();
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        final total = progress.expectedTotalBytes;
        return _box(
          Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: total == null
                  ? null
                  : progress.cumulativeBytesLoaded / total,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stack) {
        final fb = fallbackUrl;
        if (fb != null && fb.isNotEmpty && fb != url) {
          return SpaceImage(
            url: fb,
            width: width,
            height: height,
            fit: fit,
            compact: compact,
          );
        }
        return _error();
      },
    );
  }

  Widget _box(Widget child) => Container(
    width: width,
    height: height,
    color: const Color(0xFF1C2542),
    child: child,
  );

  Widget _error() => _box(
    Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.image_not_supported_outlined,
            color: SpaceColors.muted,
          ),
          if (!compact) ...[
            const SizedBox(height: 6),
            const Text(
              'Imagem indisponível',
              style: TextStyle(color: SpaceColors.muted),
            ),
          ],
        ],
      ),
    ),
  );
}
