import 'dart:convert';

import 'package:material_ui/material_ui.dart';

// Category image decoded from Base64 data stored in Firestore.
class CategoryThumbnail extends StatelessWidget {
  const CategoryThumbnail({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget placeholder() {
      return ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    try {
      final base64String = imageUrl.contains(',')
          ? imageUrl.split(',').last
          : imageUrl;

      final imageBytes = base64Decode(base64String);

      return Image.memory(
        imageBytes,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    } catch (_) {
      return placeholder();
    }
  }
}
