import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../updates/release_version.dart';

/// Every web address Envelo opens, in one place (ADR 0012). They point to
/// the project on GitHub; the only value Envelo adds is the app version.
/// Never an amount, a name, an envelope, a payee, a date of the budget or a
/// device identifier.
abstract final class EnveloLinks {
  static const repository = 'https://github.com/FlorianRuen/Envelo';

  /// The repository page, where the star button is (spec 0014, R12, R16).
  static final Uri repositoryPage = Uri.parse(repository);

  /// The bug report form with its "Envelo version" field filled in: GitHub
  /// fills issue form fields from query parameters named by their id
  /// (spec 0014, R13). A development build sends `dev`.
  static Uri bugReport(String version) => Uri.parse('$repository/issues/new')
      .replace(
        queryParameters: {'template': 'bug_report.yml', 'version': version},
      );

  /// The feature request form (spec 0014, R12).
  static final Uri featureRequest = Uri.parse(
    '$repository/issues/new?template=feature_request.yml',
  );

  /// The user guide in [languageCode], at the tag of [version] so that it
  /// describes the installed version; `main` for a development build (spec
  /// 0014, R12).
  static Uri userGuide(String version, String languageCode) {
    final release = ReleaseVersion.tryParse(version);
    final ref = release == null ? 'main' : 'v$release';
    final file = languageCode == 'fr' ? 'USER_GUIDE.fr.md' : 'USER_GUIDE.md';
    return Uri.parse('$repository/blob/$ref/docs/$file');
  }
}

/// Hands a web address to another app: the browser, or the GitHub app
/// (ADR 0012). Behind an interface so that tests record the addresses.
abstract interface class LinkOpener {
  /// Whether an app opened [uri].
  Future<bool> open(Uri uri);
}

/// The signature of `url_launcher`'s [launchUrl], for tests.
typedef LaunchUrl = Future<bool> Function(
  Uri url, {
  LaunchMode mode,
  WebViewConfiguration webViewConfiguration,
  BrowserConfiguration browserConfiguration,
  String? webOnlyWindowName,
});

/// Opens links with `url_launcher`, always in another app: never in a
/// WebView or a Custom Tab, which would look like part of Envelo (ADR
/// 0012).
class UrlLauncherLinkOpener implements LinkOpener {
  /// [launch] is `url_launcher`'s, or a test's.
  const UrlLauncherLinkOpener({this._launch = launchUrl});

  final LaunchUrl _launch;

  @override
  Future<bool> open(Uri uri) async {
    try {
      return await _launch(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      // No app for it, blocked by a work profile, or no plugin on this
      // platform: the caller says so.
      return false;
    }
  }
}

final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => const UrlLauncherLinkOpener(),
);

/// Opens [uri] when the person taps a link (spec 0014, R14, R15). If no app
/// can open it, a message says so, with an action that copies the address.
Future<void> openLink(BuildContext context, WidgetRef ref, Uri uri) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (await ref.read(linkOpenerProvider).open(uri)) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.linkOpenFailed),
      action: SnackBarAction(
        label: l10n.linkCopy,
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: uri.toString()));
          messenger.showSnackBar(SnackBar(content: Text(l10n.linkCopied)));
        },
      ),
    ),
  );
}
