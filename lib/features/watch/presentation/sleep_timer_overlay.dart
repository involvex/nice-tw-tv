import 'package:material_ui/material_ui.dart';

class SleepTimerOverlay extends StatelessWidget {
  const SleepTimerOverlay({
    super.key,
    required this.label,
    required this.onCancel,
  });

  final String label;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sleep timer, $label',
      container: true,
      child: Material(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.only(left: 10, right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bedtime_outlined, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              IconButton(
                tooltip: 'Cancel sleep timer',
                visualDensity: VisualDensity.compact,
                onPressed: onCancel,
                icon: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
