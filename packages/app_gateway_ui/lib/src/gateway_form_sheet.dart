import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gateway_localizations.dart';

/// Why a credential that was tried is not kept.
enum GatewayFormProblem {
  /// The gateway did not accept it.
  refused,

  /// The server could not be asked.
  noAnswer,
}

/// Asks for the fixed credential of the gateway in front of [host], tries it
/// with [check] and keeps it with [save]. True when it was saved, also if the
/// sheet was dragged away while [save] ran.
Future<bool> showGatewayFormSheet(
  BuildContext context, {
  required String host,
  required String area,
  required Future<GatewayFormProblem?> Function(GatewayCredential credential)
  check,
  required Future<void> Function(GatewayCredential credential) save,
  GatewayCredential? current,
  GatewayPreset? detected,
  bool passwordSignIn = false,
}) async {
  // Per navigator, not a global flag: a sheet torn down with its app never
  // completes and would block the next one for good.
  final navigator = Navigator.of(context, rootNavigator: true);
  if (_open[navigator] ?? false) return false;
  _open[navigator] = true;
  try {
    Future<void>? write;
    await dashSheet<void>(
      context,
      builder: (_) => _GatewayForm(
        host: host,
        area: area,
        check: check,
        save: save,
        current: current,
        detected: detected,
        passwordSignIn: passwordSignIn,
        onWrite: (started) => write = started,
      ),
    );
    try {
      await write;
    } on Object {
      // The sheet rethrows it, so it reaches the report; it did not save.
      return false;
    }
    return write != null;
  } finally {
    _open[navigator] = false;
  }
}

final _open = Expando<bool>('gatewayFormSheetOpen');

class _GatewayForm extends StatefulWidget {
  const _GatewayForm({
    required this.host,
    required this.area,
    required this.check,
    required this.save,
    required this.current,
    required this.detected,
    required this.passwordSignIn,
    required this.onWrite,
  });

  final String host;
  final String area;
  final Future<GatewayFormProblem?> Function(GatewayCredential) check;
  final Future<void> Function(GatewayCredential) save;
  final GatewayCredential? current;
  final GatewayPreset? detected;
  final bool passwordSignIn;
  final void Function(Future<void> write) onWrite;

  @override
  State<_GatewayForm> createState() => _GatewayFormState();
}

class _GatewayFormState extends State<_GatewayForm> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  GatewayPreset? _preset;
  GatewayFormProblem? _problem;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final current = widget.current;
    // A credential of another host has nothing to say about this one.
    final saved = current?.host == widget.host.toLowerCase()
        ? gatewayFieldsOf(current)
        : null;
    _preset = saved?.preset ?? widget.detected;
    _first.text = saved?.first ?? '';
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  String get _firstValue => _first.text.trim();

  /// A Basic password may begin or end with a space.
  String get _secondValue => _preset?.fields == GatewayFields.basic
      ? _second.text
      : _second.text.trim();

  GatewayCredential? get _credential => _preset == null
      ? null
      : buildGatewayCredential(
          preset: _preset!,
          host: widget.host,
          first: _firstValue,
          second: _secondValue,
        );

  /// Whether it would take the header the server's password sign-in needs.
  bool get _blocked =>
      widget.passwordSignIn &&
      switch (_preset?.fields) {
        GatewayFields.basic => true,
        GatewayFields.header => _firstValue.toLowerCase() == 'authorization',
        _ => false,
      };

  void _pick(GatewayPreset? preset) {
    if (preset == null || preset == _preset || _busy) return;
    // The two token gateways ask for different tokens.
    if (preset.fields != _preset?.fields ||
        preset.fields == GatewayFields.token) {
      _first.clear();
      _second.clear();
    }
    setState(() {
      _preset = preset;
      _problem = null;
    });
  }

  Future<void> _submit() async {
    final credential = _credential;
    // Two taps can arrive before the button is rebuilt disabled.
    if (_busy || _blocked || credential == null) return;
    final route = ModalRoute.of(context)!;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final problem = await widget.check(credential);
      // Dragged away: nothing is saved behind the person's back.
      if (!mounted || !route.isActive) return;
      if (problem != null) {
        setState(() {
          _busy = false;
          _problem = problem;
        });
        return;
      }
      final write = widget.save(credential);
      widget.onWrite(write);
      await write;
      if (!mounted) return;
      // Popping while covered would take the route above; one that is on its way
      // out is no longer active.
      if (route.isCurrent) {
        Navigator.of(context).pop();
      } else if (route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = GatewayLocalizations.of(context);
    final t = DashTokens.of(context);
    final preset = _preset;
    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              DashSpace.gutter,
              0,
              DashSpace.gutter,
              DashSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(l10n.gatewayFormTitle, style: t.titleMd),
                ),
                const SizedBox(height: DashSpace.xs),
                Text(widget.host, style: t.monoMicro),
                const SizedBox(height: DashSpace.lg),
                _kind(context, l10n),
                if (preset != null) ..._fields(t, l10n, preset),
                if (_blocked)
                  InlineNote(
                    l10n.gatewayFormPasswordSignIn,
                    urgent: true,
                    announce: true,
                  ),
                if (_problem case final problem?)
                  InlineNote(
                    switch (problem) {
                      GatewayFormProblem.refused => l10n.gatewayFormRefused,
                      GatewayFormProblem.noAnswer => l10n.gatewayFormNoAnswer,
                    },
                    urgent: true,
                    announce: true,
                  ),
                const SizedBox(height: DashSpace.lg),
                FilledButton(
                  style: dashPrimaryButtonStyle(t),
                  onPressed: _busy || _blocked || _credential == null
                      ? null
                      : _submit,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_busy) ...[
                        DashSpinner(color: t.textPrimary),
                        const SizedBox(width: DashSpace.sm),
                      ],
                      Flexible(
                        child: Text(
                          l10n.gatewayFormSave,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ).tagged('${widget.area}.gateway_save'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kind(BuildContext context, GatewayLocalizations l10n) {
    final id = '${widget.area}.gateway_kind';
    return dashCombo<GatewayPreset>(
      context,
      id: id,
      label: Text(l10n.gatewayFormKind),
      initialSelection: _preset,
      enabled: !_busy,
      onSelected: _pick,
      entries: [
        for (final preset in GatewayPreset.values)
          DropdownMenuEntry(
            value: preset,
            label: _name(l10n, preset),
            labelWidget: logTag('$id.${preset.id}', Text(_name(l10n, preset))),
          ),
      ],
    );
  }

  List<Widget> _fields(
    DashTokens t,
    GatewayLocalizations l10n,
    GatewayPreset preset,
  ) {
    final wrong = checkGatewayFields(preset.fields, _firstValue, _secondValue);
    final (first, second) = switch (preset.fields) {
      GatewayFields.basic => (
        l10n.gatewayFormUserName,
        preset == GatewayPreset.authentik
            ? l10n.gatewayFormAppPassword
            : l10n.gatewayFormPassword,
      ),
      GatewayFields.token when preset == GatewayPreset.cloudflare => (
        l10n.gatewayFormClientId,
        l10n.gatewayFormClientSecret,
      ),
      GatewayFields.token => (l10n.gatewayFormTokenId, l10n.gatewayFormToken),
      GatewayFields.header => (
        l10n.gatewayFormHeaderName,
        l10n.gatewayFormHeaderValue,
      ),
    };
    String? message(GatewayFieldError? error) => switch (error) {
      null => null,
      GatewayFieldError.name => l10n.gatewayFormErrorName,
      GatewayFieldError.reserved => l10n.gatewayFormErrorReserved,
      GatewayFieldError.value => l10n.gatewayFormErrorValue,
      GatewayFieldError.colon => l10n.gatewayFormErrorColon,
    };
    Widget field(
      String id,
      TextEditingController controller,
      String label,
      GatewayFieldError? error, {
      bool obscure = false,
      TextStyle? style,
    }) => TextField(
      controller: controller,
      enabled: !_busy,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: obscure ? TextInputType.visiblePassword : null,
      style: style ?? t.bodyStrong,
      onChanged: (_) => setState(() => _problem = null),
      decoration: dashFieldDecoration(
        t,
        labelText: label,
        errorText: message(error),
        // One line, cut off, unless told otherwise.
      ).copyWith(errorMaxLines: 5),
    ).tagged('${widget.area}.$id');

    return [
      const SizedBox(height: DashSpace.md),
      field(
        'gateway_first',
        _first,
        first,
        wrong.first,
        style: preset.fields == GatewayFields.header ? t.monoValue : null,
      ),
      const SizedBox(height: DashSpace.md),
      field('gateway_second', _second, second, wrong.second, obscure: true),
      InlineNote(switch (preset) {
        GatewayPreset.cloudflare => l10n.gatewayFormNoteCloudflare,
        GatewayPreset.authentik => l10n.gatewayFormNoteAuthentik,
        GatewayPreset.authelia ||
        GatewayPreset.tinyauth => l10n.gatewayFormNoteSecondFactor,
        GatewayPreset.oauth2Proxy => l10n.gatewayFormNoteOauth2Proxy,
        GatewayPreset.pangolin => l10n.gatewayFormNotePangolin,
        GatewayPreset.other => l10n.gatewayFormNoteOther,
      }, icon: Icons.info_outline),
    ];
  }

  String _name(GatewayLocalizations l10n, GatewayPreset preset) =>
      switch (preset) {
        GatewayPreset.cloudflare => 'Cloudflare Access',
        GatewayPreset.authentik => 'Authentik',
        GatewayPreset.authelia => 'Authelia',
        GatewayPreset.tinyauth => 'Tinyauth',
        GatewayPreset.oauth2Proxy => 'oauth2-proxy',
        GatewayPreset.pangolin => 'Pangolin',
        GatewayPreset.other => l10n.gatewayFormOther,
      };
}
