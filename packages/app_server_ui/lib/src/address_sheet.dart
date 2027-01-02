import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';
import 'checked_url.dart';
import 'plain_http_banner.dart';

/// The sheet behind one address row. [rows] are the application's certificate
/// and gateway rows, given the typed address (null while it is not one).
/// [remove] is offered for a local address only. An `http://` default address is
/// warned about unless [warnPlainHttp] is off, for one nothing is sent to. True when the address was
/// saved or removed.
Future<bool> showServerAddressSheet(
  BuildContext context, {
  required String area,
  required bool local,
  required Future<AddressCheckProblem?> Function(String url) check,
  required Future<void> Function(String url) save,
  String? initialUrl,
  List<Widget> Function(BuildContext context, String? url)? rows,
  Future<void> Function()? remove,
  bool warnPlainHttp = true,
}) async =>
    await dashSheet<bool>(
      context,
      builder: (_) => _AddressForm(
        area: area,
        local: local,
        check: check,
        save: save,
        initialUrl: initialUrl,
        rows: rows,
        remove: local ? remove : null,
        warnPlainHttp: warnPlainHttp && !local,
      ),
    ) ??
    false;

class _AddressForm extends StatefulWidget {
  const _AddressForm({
    required this.area,
    required this.local,
    required this.check,
    required this.save,
    required this.initialUrl,
    required this.rows,
    required this.remove,
    required this.warnPlainHttp,
  });

  final String area;
  final bool local;
  final Future<AddressCheckProblem?> Function(String url) check;
  final Future<void> Function(String url) save;
  final String? initialUrl;
  final List<Widget> Function(BuildContext, String?)? rows;
  final Future<void> Function()? remove;
  final bool warnPlainHttp;

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> with CheckedUrl {
  @override
  void initState() {
    super.initState();
    url.text = widget.initialUrl ?? '';
  }

  void _close() {
    final route = ModalRoute.of(context)!;
    // Popping while covered would take the route above.
    if (route.isCurrent) {
      Navigator.of(context).pop(true);
    } else if (route.isActive) {
      Navigator.of(context).removeRoute(route, true);
    }
  }

  void _save() => submit(check: widget.check, save: widget.save, done: _close);

  Future<void> _remove() async {
    if (busy) return;
    setState(() => busy = writing = true);
    try {
      await widget.remove!();
      if (mounted) _close();
    } finally {
      if (mounted) setState(() => busy = writing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ServerLocalizations.of(context);
    final t = DashTokens.of(context);
    final typed = serverUrlOf(url.text);
    final rows = widget.rows?.call(context, typed);
    return PopScope(
      canPop: !writing,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            DashSpace.lg,
            0,
            DashSpace.lg,
            DashSpace.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  widget.local
                      ? l10n.serverLocalTitle
                      : l10n.serverDefaultTitle,
                  style: t.titleLg,
                ),
              ),
              const SizedBox(height: DashSpace.lg),
              urlField('${widget.area}.address_url', onSubmitted: _save),
              if (widget.warnPlainHttp &&
                  typed != null &&
                  Uri.parse(typed).isScheme('http')) ...[
                const SizedBox(height: DashSpace.md),
                PlainHttpBanner(id: '${widget.area}.plain_http'),
              ],
              if (rows != null && rows.isNotEmpty) ...[
                const SizedBox(height: DashSpace.md),
                // A certificate or credential changed after a failed try is
                // tried again rather than saved unseen.
                whileIdle(
                  Listener(
                    onPointerDown: (_) => edited(),
                    child: SettingsCard(rows: rows),
                  ),
                ),
              ],
              ?problemNote,
              const SizedBox(height: DashSpace.lg),
              saveButton('${widget.area}.address_save', _save),
              if (widget.remove != null) ...[
                const SizedBox(height: DashSpace.xs),
                TextButton(
                  onPressed: busy ? null : _remove,
                  style: TextButton.styleFrom(
                    foregroundColor: t.dangerInk,
                    minimumSize: const Size(DashSize.d48, DashSize.d48),
                  ),
                  child: Text(
                    l10n.serverRemoveLocal,
                    textAlign: TextAlign.center,
                  ),
                ).tagged('${widget.area}.address_remove'),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
