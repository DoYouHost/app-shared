import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';

/// Why an address that was tried is not kept on the first attempt.
enum AddressCheckProblem { noAnswer, certificate, gateway, notServer }

/// Reading an oversized port throws rather than answers.
bool _hasValidPort(Uri uri) {
  try {
    return uri.port <= 65535;
  } on FormatException {
    return false;
  }
}

/// [text] as a base URL (trimmed, no trailing slash), or null when it is not an
/// http(s) address with a host.
String? serverUrlOf(String text) {
  final url = text.trim().replaceFirst(RegExp(r'/+$'), '');
  final uri = Uri.tryParse(url);
  if (uri == null ||
      !(uri.isScheme('http') || uri.isScheme('https')) ||
      uri.host.isEmpty ||
      !_hasValidPort(uri) ||
      url.contains(RegExp(r'\s'))) {
    return null;
  }
  return url;
}

/// An address field that tries the address before keeping it. A failed try keeps
/// nothing; saving again without changing anything keeps it as it is, except where
/// something else answers: the sign-in would be sent to it.
mixin CheckedUrl<W extends StatefulWidget> on State<W> {
  final url = TextEditingController();
  AddressCheckProblem? problem;
  bool get _mayKeepAnyway =>
      problem != null && problem != AddressCheckProblem.notServer;
  bool invalid = false;
  bool busy = false;

  /// True from the moment the write starts: back is held until it ends.
  bool writing = false;

  @override
  void dispose() {
    url.dispose();
    super.dispose();
  }

  void edited() {
    if (busy) return;
    setState(() {
      problem = null;
      invalid = false;
    });
  }

  /// What the check depends on stays as it was checked until the save.
  Widget whileIdle(Widget child) => IgnorePointer(
    ignoring: busy,
    child: ExcludeFocus(excluding: busy, child: child),
  );

  Future<void> submit({
    required Future<AddressCheckProblem?> Function(String url) check,
    required Future<void> Function(String url) save,
    required VoidCallback done,
  }) async {
    // Two taps can arrive before the button is rebuilt disabled.
    if (busy) return;
    final address = serverUrlOf(url.text);
    if (address == null) {
      setState(() => invalid = true);
      return;
    }
    final route = ModalRoute.of(context)!;
    setState(() => busy = true);
    try {
      if (!_mayKeepAnyway) {
        final found = await check(address);
        // Left meanwhile: nothing is saved behind the person's back.
        if (!mounted || !route.isActive) return;
        if (found != null) {
          setState(() {
            busy = false;
            problem = found;
          });
          return;
        }
      }
      setState(() => writing = true);
      await save(address);
      if (!mounted) return;
      done();
    } finally {
      // An error is rethrown to reach the report; the form stays usable.
      if (mounted) {
        setState(() {
          busy = false;
          writing = false;
        });
      }
    }
  }

  Widget urlField(String id, {required VoidCallback onSubmitted}) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    return TextField(
      controller: url,
      enabled: !busy,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.url,
      style: t.bodyStrong,
      onChanged: (_) => edited(),
      onSubmitted: (_) => onSubmitted(),
      decoration: dashDecoration(
        t,
        labelText: l10n.serverUrlLabel,
        hintText: 'http://192.168.1.20:8000',
        errorText: invalid ? l10n.serverUrlInvalid : null,
      ).copyWith(errorMaxLines: 5),
    ).tagged(id);
  }

  Widget? get problemNote {
    final l10n = ServerLocalizations.of(context);
    return inlineNote(
      switch (problem) {
        null => null,
        AddressCheckProblem.noAnswer => l10n.serverProblemNoAnswer,
        AddressCheckProblem.certificate => l10n.serverProblemCertificate,
        AddressCheckProblem.gateway => l10n.serverProblemGateway,
        AddressCheckProblem.notServer => l10n.serverProblemNotServer,
      },
      urgent: true,
      announce: true,
    );
  }

  Widget saveButton(String id, VoidCallback? onPressed) {
    final t = DashTokens.of(context);
    final l10n = ServerLocalizations.of(context);
    return FilledButton(
      style: dashPrimaryButtonStyle(t),
      onPressed: busy ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            DashSpinner(color: t.textPrimary),
            const SizedBox(width: DashSpace.sm),
          ],
          Flexible(
            child: Text(
              _mayKeepAnyway ? l10n.serverSaveAnyway : l10n.serverSave,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ).tagged(id);
  }
}
