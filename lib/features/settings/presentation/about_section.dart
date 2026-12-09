import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Version, source link, and third-party notices for store reviewers.
class AboutSection extends StatefulWidget {
  const AboutSection({super.key});

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  static final _sourceUri = Uri.parse('https://github.com/involvex/nice-tw-tv');

  PackageInfo? _info;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _info = info);
    });
  }

  Future<void> _openSource() async {
    final ok = await launchUrl(
      _sourceUri,
      mode: LaunchMode.externalApplication,
    );
    if (ok || !mounted) return;
    await Clipboard.setData(ClipboardData(text: _sourceUri.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Source URL copied to clipboard')),
    );
  }

  Future<void> _showNotices() async {
    final notices = await rootBundle.loadString('THIRD_PARTY_NOTICES.md');
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Open-source notices'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: SelectableText(notices)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final version = _info == null
        ? '…'
        : '${_info!.version}+${_info!.buildNumber}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: const Text('Version'),
          subtitle: Text(version),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.code),
          title: const Text('Source code'),
          subtitle: const Text('github.com/involvex/nice-tw-tv'),
          onTap: _openSource,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.gavel_outlined),
          title: const Text('Licenses & notices'),
          subtitle: const Text('MIT app license · LGPL libmpv'),
          onTap: _showNotices,
        ),
        Text(
          'Nice TV is free software (MIT). Native HLS ships LGPL libmpv; '
          'see THIRD_PARTY_NOTICES.md. No analytics or ad SDKs.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
