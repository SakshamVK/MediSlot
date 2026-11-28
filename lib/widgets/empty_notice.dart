import 'package:flutter/material.dart';

import '../core/theme/app_text.dart';

/// Empty and error states: say what happened and what to do next.
class EmptyNotice extends StatelessWidget {
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool filledAction;

  const EmptyNotice({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.filledAction = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, textAlign: TextAlign.center, style: AppText.title),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: AppText.bodySoft),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              if (filledAction)
                FilledButton(onPressed: onAction, child: Text(actionLabel!))
              else
                OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
