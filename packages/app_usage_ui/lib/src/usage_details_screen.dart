import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/usage_localizations.dart';
import 'usage_bindings.dart';

/// Illustrative: the real one carries the installed versions.
const _exampleSystem = 'Android 15, 1.2.0, en_US';
const _exampleDay = '2026-12-09';

/// What the usage statistics contain, in the order a reader asks: what is sent,
/// what is not, and last an example, so the list of what is *not* sent stays on
/// the first screen at a large text size.
class UsageDetailsScreen extends ConsumerWidget {
  const UsageDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = UsageLocalizations.of(context);
    final bindings = ref.watch(usageBindingsProvider);
    final texts = bindings.texts(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.usageDetailsTitle),
        body: MaxContentWidth(
          maxWidth: bindings.maxContentWidth,
          child: ListView(
            padding: screenListPadding(context),
            children: [
              SettingsSectionHeader(l10n.usageSentHeader),
              SettingsCard(
                rows: [
                  _Item(l10n.usageSentScreens, example: texts.screensExample),
                  _Item(l10n.usageSentTaps, example: texts.tapsExample),
                  _Item(l10n.usageSentWrites, example: texts.writesExample),
                  _Item(texts.sentServer),
                  _Item(l10n.usageSentSystem),
                ],
              ),
              _Note(l10n.usageSentNote),
              const SizedBox(height: DashSpace.xl),
              SettingsSectionHeader(l10n.usageNotSentHeader),
              SettingsCard(
                rows: [
                  _Item(texts.notSentNames),
                  _Item(texts.notSentSecrets),
                  _Item(l10n.usageNotSentDevice),
                ],
              ),
              // Named outright, below the list of what is not sent, so a large
              // text size never pushes that list off the first screen.
              _Note(l10n.usageServerNote),
              const SizedBox(height: DashSpace.xl),
              SettingsSectionHeader(l10n.usageExampleHeader),
              SettingsCard(rows: [_Example(bindings.exampleIds)]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: Text(text, style: t.labelSoft.copyWith(color: t.textSecondary)),
    );
  }
}

/// The lines of one row, from its left edge: the card centres a row that is
/// narrower than itself.
class _Row extends StatelessWidget {
  const _Row({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(
      horizontal: DashSpace.lg,
      vertical: DashSpace.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.title, {this.example});

  final String title;
  final String? example;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return _Row(
      children: [
        Text(title, style: t.titleSm),
        if (example != null)
          Text(example!, style: t.labelSoft.copyWith(color: t.textSecondary)),
      ],
    );
  }
}

class _Example extends StatelessWidget {
  const _Example(this.ids);

  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final mono = t.labelSoft.copyWith(
      fontFamily: DashTokens.fontMono,
      color: t.textPrimary,
    );
    final faint = mono.copyWith(color: t.textSecondary);
    return _Row(
      children: [
        Text('day: $_exampleDay', style: faint),
        const SizedBox(height: DashSpace.sm),
        for (final id in ids) Text(id, style: mono),
        const SizedBox(height: DashSpace.sm),
        Text(_exampleSystem, style: faint),
      ],
    );
  }
}
