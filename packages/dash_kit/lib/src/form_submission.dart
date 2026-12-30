import 'package:material_ui/material_ui.dart';

import 'dash_snack.dart';
import 'own_route.dart';

/// What every form that writes to a server keeps while it does: whether a write
/// is out, and why the last one was refused.
mixin FormSubmission<T extends StatefulWidget> on State<T> {
  bool submitting = false;
  String? error;

  /// Says [message] in the form, or on [messenger] when the user has left it:
  /// a refused save nobody is told about reads as a saved one. Take the
  /// messenger before the request goes out.
  void refuse(ScaffoldMessengerState messenger, String message) {
    if (mounted) {
      setState(() {
        submitting = false;
        error = message;
      });
      // Mounted is not enough: a dismissed sheet stays so while it slides away.
      if (ownRouteShown(context)) return;
    }
    messenger.snack(message);
  }
}
