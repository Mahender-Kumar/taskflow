import 'package:flutter/material.dart';

import '../errors/exceptions.dart';

/// Shows [error] as a snackbar: an [AppException]'s own message when that's
/// what was thrown, otherwise a generic fallback. Using a single catch-all
/// with this helper (instead of only `on AppException catch`) means a truly
/// unexpected exception — a bug, not a simulated error condition — still
/// surfaces to the user instead of failing silently.
void showErrorSnackBar(BuildContext context, Object error) {
  final message = error is AppException ? error.message : 'Something went wrong. Please try again.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
