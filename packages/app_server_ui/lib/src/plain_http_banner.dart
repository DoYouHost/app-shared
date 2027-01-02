import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/server_localizations.dart';

/// Says that the sign-in goes to an `http://` address unencrypted. It stops
/// nothing. Not for a local address, where plain http is what people have.
class PlainHttpBanner extends StatelessWidget {
  const PlainHttpBanner({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final l10n = ServerLocalizations.of(context);
    return DashBanner(
      id: id,
      tone: DashBannerTone.warning,
      icon: Icons.lock_open_outlined,
      title: l10n.serverPlainHttpTitle,
      subtitle: l10n.serverPlainHttpBody,
      announce: true,
    );
  }
}
