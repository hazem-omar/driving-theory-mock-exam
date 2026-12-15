import 'package:material_ui/material_ui.dart';

/// One reusable widget for loading, empty and error messages.
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool showSpinner;

  const StateMessage({
    super.key,
    required this.icon,
    required this.text,
    this.showSpinner = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            showSpinner
                ? const CircularProgressIndicator()
                : Icon(icon,
                    size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
