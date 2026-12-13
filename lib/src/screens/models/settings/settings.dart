import 'package:gugu/src/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:gugu/src/utils/routes/route-names.dart';
import 'package:gugu/src/widgets/app_card.dart';
import 'package:gugu/src/widgets/app_detail_card.dart';
import 'package:gugu/src/widgets/app_listTile.dart';
import 'package:gugu/src/widgets/app_snackbar.dart';

class Settings extends StatefulWidget {
  final String title;
  const Settings({super.key, this.title = 'Settings'});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  Map<String, dynamic>? _user;
  bool _signingOut = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _error = null;
        _user = {
          'name': prefs.getString('name'),
          'email': prefs.getString('email'),
          'phone': prefs.getString('phone'),
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not load account information.';
        });
      }
    }
  }

  Future<void> _open(Uri uri) async {
    try {
      if (!await launchUrl(uri)) throw Exception('Cannot open link');
    } catch (_) {
      if (mounted) {
        AppSnackbar(
          isError: true,
          response: 'Could not open this link. Please try again.',
        ).show(context);
      }
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() {
      _signingOut = true;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final language = prefs.getString(AppLanguage.preferenceKey);
      await prefs.clear();
      if (language != null)
        await prefs.setString(AppLanguage.preferenceKey, language);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        RouteNames.login,
        (_) => false,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _signingOut = false;
          _error = 'Could not sign out. Please retry.';
        });
      }
    }
  }

  String _value(String field) {
    final value = _user?[field]?.toString().trim();
    return value == null || value.isEmpty ? 'Not provided' : value;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      title: Text(context.tr(widget.title)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const LanguagePicker(),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Colors.red)),
            TextButton(onPressed: _load, child: Text(context.tr('Retry'))),
          ],
          if (_user == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            AppDetailCard(
              title: context.tr('Account information'),
              data: _user,
              columns: [
                AppDetailColumn(
                  header: context.tr('Full name'),
                  value: _value('name'),
                ),
                AppDetailColumn(
                  header: context.tr('Email'),
                  value: _value('email'),
                ),
                AppDetailColumn(
                  header: context.tr('Phone'),
                  value: _value('phone'),
                ),
              ],
            ),
          const SizedBox(height: 24),
          Text(
            context.tr('Help and account'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                AppListTile(
                  leading: Icon(
                    Icons.support_agent,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(context.tr('Contact Support')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(Uri(scheme: 'tel', path: '0762996305')),
                ),
                AppListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: Text(
                    _signingOut
                        ? context.tr('Signing out…')
                        : context.tr('Sign Out'),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: _signingOut ? null : _signOut,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () => _open(Uri.parse('https://aurorawavelabs.com')),
            child: const Text(
              'Designed and maintained by Aurorawave Labs',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
}
