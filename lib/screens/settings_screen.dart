import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// UI-15 Settings (v3): every row works.
/// Shop profile (email, logo, shop name, nickname, categories),
/// Appearance (light / dark / match device), Security (Face ID, password),
/// Data (sync, sample data) and Log out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _syncing = false;
  String _synced = '2 min ago';

  // ---------------- helpers ----------------

  Future<T?> _sheet<T>(Widget Function(BuildContext ctx, StateSetter set) b) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 10, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(top: false, child: b(ctx, set)),
        ),
      ),
    );
  }

  Widget _handle() => Center(
        child: Container(
          width: 40,
          height: 5,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
              color: AppColors.line, borderRadius: BorderRadius.circular(3)),
        ),
      );

  Widget _buttons(BuildContext ctx, String save, VoidCallback onSave,
          {Color? saveColour}) =>
      Row(children: [
        Expanded(
          child: SecondaryButton('Cancel', onPressed: () => Navigator.pop(ctx)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: saveColour ?? AppColors.solid,
                foregroundColor: AppColors.onSolid,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                textStyle: AppText.body(16, weight: FontWeight.w700),
              ),
              onPressed: onSave,
              child: Text(save),
            ),
          ),
        ),
      ]);

  Widget _error(String e) => e.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(e,
              style: AppText.body(13,
                  color: AppColors.pinkText, weight: FontWeight.w600)),
        );

  // ---------------- shop profile ----------------

  /// Email, shop name or nickname.
  void _editText(String title, String hint, String current,
      void Function(String) onSave,
      {bool email = false}) {
    final c = TextEditingController(text: current);
    var err = '';
    _sheet((ctx, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _handle(),
              Text(title, style: AppText.heading(21)),
              const SizedBox(height: 6),
              Text(hint, style: AppText.body(13, color: AppColors.muted)),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                autofocus: true,
                maxLength: email ? 60 : 30,
                keyboardType:
                    email ? TextInputType.emailAddress : TextInputType.text,
                onChanged: (_) => set(() => err = ''),
              ),
              _error(err),
              const SizedBox(height: 12),
              _buttons(ctx, 'Save', () {
                final v = c.text.trim();
                if (v.isEmpty) {
                  set(() => err = email
                      ? 'Please type your email first.'
                      : 'Please type a name first.');
                  return;
                }
                if (email &&
                    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)) {
                  set(() => err =
                      'That does not look like an email, e.g. name@gmail.com');
                  return;
                }
                if (email && v.toLowerCase() == current.toLowerCase()) {
                  set(() => err = 'That is already your email.');
                  return;
                }
                onSave(email ? v.toLowerCase() : v);
                Navigator.pop(ctx);
                if (email) {
                  _emailSent(v.toLowerCase(), current);
                } else {
                  showToast(context, '$title saved');
                }
              }),
            ]));
  }

  /// Shown after a new email is saved: it only changes once confirmed.
  void _emailSent(String newMail, String oldMail) {
    _sheet((ctx, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _handle(),
              Text('Check your email', style: AppText.heading(21)),
              const SizedBox(height: 14),
              Center(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.lavenderTint,
                  child: Icon(Icons.mark_email_unread_outlined,
                      color: AppColors.purple, size: 26),
                ),
              ),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                    style: AppText.body(15).copyWith(height: 1.5),
                    children: [
                      const TextSpan(text: 'We sent a confirmation link to '),
                      TextSpan(
                          text: newMail,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const TextSpan(text: '. We also sent a notice to '),
                      TextSpan(
                          text: oldMail,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const TextSpan(text: ' in case this wasn’t you.'),
                    ]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text('Your email only changes after you tap the link. The link works for 24 hours.',
                  textAlign: TextAlign.center,
                  style: AppText.body(13, color: AppColors.muted)),
              const SizedBox(height: 16),
              PrimaryButton('OK', onPressed: () => Navigator.pop(ctx)),
            ]));
  }

  Widget _pendingBanner(AppState s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.orange.withAlpha(110)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.notifications_active_outlined,
              size: 20, color: AppColors.orangeText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Email change waiting for confirmation',
                      style: AppText.body(14, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                      'Tap the link we sent to ${s.emailPending}. Until then you still log in with ${s.email}.',
                      style: AppText.body(13, color: AppColors.muted)),
                ]),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(left: 26),
          child: Wrap(spacing: 4, children: [
            TextButton(
              onPressed: () => showToast(
                  context, 'Confirmation link sent again to ${s.emailPending}'),
              child: Text('Resend link',
                  style: AppText.body(13, weight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: () {
                s.cancelEmailChange();
                showToast(context, 'Email change cancelled');
              },
              child: Text('Cancel',
                  style: AppText.body(13,
                      color: AppColors.pinkText, weight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: () {
                final m = s.emailPending;
                s.confirmEmailChange();
                showToast(context, 'Email changed to $m');
              },
              child: Text('Link tapped (demo)',
                  style: AppText.body(13,
                      color: AppColors.purple, weight: FontWeight.w600)),
            ),
          ]),
        ),
      ]),
    );
  }

  void _editLogo(AppState s) {
    var removed = s.logoRemoved;
    _sheet((ctx, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _handle(),
              Text('Change logo', style: AppText.heading(21)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(children: [
                  removed
                      ? _Initials(name: s.shopName, size: 64)
                      : const LogoAvatar(size: 64),
                  const SizedBox(height: 8),
                  Text(removed ? 'No photo · shows your initials' : 'Current logo',
                      style: AppText.body(12,
                          color: AppColors.muted, weight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: SecondaryButton('Choose from gallery',
                      height: 48, onPressed: () {
                    set(() => removed = false);
                    showToast(
                        context, 'On a real phone this opens your gallery');
                  }),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.pinkText,
                        backgroundColor: AppColors.white,
                        side: BorderSide(color: AppColors.pinkSoft, width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        textStyle: AppText.body(14, weight: FontWeight.w700),
                      ),
                      onPressed: () => set(() => removed = true),
                      child: const Text('Remove photo'),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _buttons(ctx, 'Save', () {
                s.setLogoRemoved(removed);
                Navigator.pop(ctx);
                showToast(context, removed ? 'Logo removed' : 'Logo updated');
              }),
            ]));
  }

  void _editCategories(AppState s) {
    final c = TextEditingController();
    var err = '';
    _sheet((ctx, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _handle(),
              Text('Categories', style: AppText.heading(21)),
              const SizedBox(height: 4),
              Text('These show as filters in Stock and Booth sale.',
                  style: AppText.body(13, color: AppColors.muted)),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 300),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListView(shrinkWrap: true, children: [
                  for (final cat in s.categories)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(color: AppColors.line))),
                      child: Row(children: [
                        Expanded(
                          child: Text(cat,
                              style: AppText.body(15,
                                  weight: FontWeight.w600)),
                        ),
                        Text('${s.designsIn(cat).length} designs',
                            style: AppText.body(12, color: AppColors.muted)),
                        const SizedBox(width: 8),
                        Material(
                          color: AppColors.pinkSoft,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              if (s.removeCategory(cat)) {
                                set(() => err = '');
                                showToast(context, '$cat removed');
                              } else {
                                set(() => err = s.categories.length <= 1
                                    ? 'Keep at least one category.'
                                    : '$cat still has designs. Move or delete them in Stock first.');
                              }
                            },
                            child: SizedBox(
                              width: 30,
                              height: 30,
                              child: Icon(Icons.close_rounded,
                                  size: 16, color: AppColors.pinkText),
                            ),
                          ),
                        ),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: c,
                    decoration: const InputDecoration(
                        hintText: 'New category, e.g. Rings'),
                    onChanged: (_) => set(() => err = ''),
                  ),
                ),
                const SizedBox(width: 8),
                SecondaryButton('Add', height: 48, onPressed: () {
                  final n = c.text.trim();
                  if (n.isEmpty) {
                    set(() => err = 'Type a category name first.');
                  } else if (!s.addCategory(n)) {
                    set(() => err = '$n is already in the list.');
                  } else {
                    c.clear();
                    set(() => err = '');
                    showToast(context, '$n added');
                  }
                }),
              ]),
              _error(err),
              const SizedBox(height: 12),
              PrimaryButton('Done', onPressed: () => Navigator.pop(ctx)),
            ]));
  }

  // ---------------- security ----------------

  void _changePassword() {
    final cur = TextEditingController();
    final p1 = TextEditingController();
    final p2 = TextEditingController();
    var err = '';
    Widget field(String label, TextEditingController c, StateSetter set) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FieldLabel(label,
              child: TextField(
                  controller: c,
                  obscureText: true,
                  onChanged: (_) => set(() => err = ''))),
        );
    _sheet((ctx, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _handle(),
              Text('Change password', style: AppText.heading(21)),
              const SizedBox(height: 12),
              field('Current password', cur, set),
              field('New password', p1, set),
              field('Type new password again', p2, set),
              Text('At least 8 characters with one number.',
                  style: AppText.body(12, color: AppColors.muted)),
              _error(err),
              const SizedBox(height: 12),
              _buttons(ctx, 'Change', () {
                String e = '';
                if (cur.text.isEmpty) {
                  e = 'Type your current password.';
                } else if (p1.text.length < 8 ||
                    !RegExp(r'[0-9]').hasMatch(p1.text)) {
                  e = 'New password needs 8 characters and one number.';
                } else if (p1.text == cur.text) {
                  e = 'New password must be different.';
                } else if (p1.text != p2.text) {
                  e = 'The two new passwords do not match.';
                }
                if (e.isNotEmpty) {
                  set(() => err = e);
                  return;
                }
                Navigator.pop(ctx);
                showToast(context, 'Password changed');
              }),
            ]));
  }

  // ---------------- data ----------------

  Future<void> _sync(AppState s) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    s.setOnline(true);
    setState(() {
      _syncing = false;
      _synced = 'just now';
    });
    showToast(context, 'Stock, sales and orders are up to date');
  }

  void _logOut(AppState s) {
    _sheet((ctx, set) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _handle(),
              Text('Log out?', style: AppText.heading(21)),
              const SizedBox(height: 8),
              Text(
                  _syncing
                      ? 'Still syncing. Wait a moment so nothing is lost.'
                      : 'Your stock, sales and orders stay saved on this phone. '
                          'You will need your password or Face ID to come back in.',
                  style: AppText.body(15, color: AppColors.muted)),
              const SizedBox(height: 16),
              _buttons(ctx, 'Log out', () {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                    context, Routes.login, (_) => false);
              }, saveColour: AppColors.pinkText),
            ]));
  }

  // ---------------- page ----------------

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    const modes = ['Light', 'Dark', 'Match device'];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const AppHeader(
                title: 'Settings', backLabel: 'Back', onSettingsPage: true),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CardBox(
                      child: Row(children: [
                        s.logoRemoved
                            ? _Initials(name: s.shopName, size: 52)
                            : const LogoAvatar(size: 52),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.shopName, style: AppText.heading(18)),
                                Text('Owner · ${s.nickname}',
                                    style: AppText.body(13,
                                        color: AppColors.muted)),
                              ]),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    const SectionLabel('Shop profile'),
                    const SizedBox(height: 8),
                    if (s.emailPending.isNotEmpty) _pendingBanner(s),
                    _Group(children: [
                      _Row(
                          icon: Icons.mail_outline_rounded,
                          title: 'Email',
                          value: s.email,
                          tag: s.emailPending.isNotEmpty ? 'Pending' : null,
                          onTap: () => _editText(
                              'Email',
                              'Used to log in and to get your password back',
                              s.email,
                              (v) => s.requestEmailChange(v),
                              email: true)),
                      _Row(
                          icon: Icons.image_outlined,
                          title: 'Logo',
                          value: 'Change',
                          onTap: () => _editLogo(s)),
                      _Row(
                          icon: Icons.storefront_outlined,
                          title: 'Shop name',
                          value: s.shopName,
                          onTap: () => _editText(
                              'Shop name',
                              'Shown on your receipts and captions',
                              s.shopName,
                              (v) => s.updateProfile(shop: v))),
                      _Row(
                          icon: Icons.person_outline_rounded,
                          title: 'Nickname',
                          value: s.nickname,
                          onTap: () => _editText(
                              'Nickname',
                              'What the app calls you, e.g. "Hi, Faith"',
                              s.nickname,
                              (v) => s.updateProfile(nick: v))),
                      _Row(
                          icon: Icons.sell_outlined,
                          title: 'Categories',
                          value: '${s.categories.length} · edit',
                          last: true,
                          onTap: () => _editCategories(s)),
                    ]),
                    const SizedBox(height: 18),
                    const SectionLabel('Appearance'),
                    const SizedBox(height: 8),
                    _Group(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                        child: Column(children: [
                          SwitchRow(
                            title: 'Dark mode',
                            value: s.themeMode == 'Dark',
                            onChanged: (v) =>
                                s.setThemeMode(v ? 'Dark' : 'Light'),
                          ),
                          const SizedBox(height: 8),
                          Segmented(
                            options: modes,
                            index: modes.indexOf(s.themeMode).clamp(0, 2),
                            onChanged: (i) => s.setThemeMode(modes[i]),
                          ),
                          if (s.themeMode == 'Match device')
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                  'Follows your iPhone or iPad: light in the day, dark at night.',
                                  style: AppText.body(12,
                                      color: AppColors.muted)),
                            ),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    const SectionLabel('Security'),
                    const SizedBox(height: 8),
                    _Group(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        child: SwitchRow(
                            title: 'Unlock with Face ID',
                            value: s.faceId,
                            onChanged: (v) {
                              s.setFaceId(v);
                              showToast(
                                  context,
                                  v
                                      ? 'Face ID unlock turned on'
                                      : 'Face ID unlock turned off');
                            }),
                      ),
                      _Row(
                          icon: Icons.lock_outline_rounded,
                          title: 'Change password',
                          last: true,
                          onTap: _changePassword),
                    ]),
                    const SizedBox(height: 18),
                    const SectionLabel('Data'),
                    const SizedBox(height: 8),
                    _Group(children: [
                      _Row(
                          icon: Icons.cloud_done_outlined,
                          title: 'Sync',
                          value: _syncing ? 'Syncing…' : 'Synced $_synced',
                          onTap: () => _sync(s)),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        child: SwitchRow(
                          title: 'Online (demo)',
                          subtitle: s.online
                              ? 'Synced ${s.lastSynced}'
                              : 'Offline · ${s.pendingSync} changes saved on this phone',
                          value: s.online,
                          onChanged: s.setOnline,
                        ),
                      ),
                      _Row(
                          icon: Icons.restart_alt_rounded,
                          title: 'Start again with sample data',
                          last: true,
                          onTap: () async {
                            final ok = await confirmDelete(
                                context,
                                'Start again?',
                                'Everything you added or changed on this phone is removed and the sample designs, sales, orders and events come back.');
                            if (!ok || !mounted) return;
                            await s.resetToSample();
                            if (mounted) {
                              showToast(context, 'Sample data is back');
                            }
                          }),
                    ]),
                    const SizedBox(height: 18),
                    _Group(children: [
                      _Row(
                          icon: Icons.logout_rounded,
                          title: 'Log out',
                          danger: true,
                          last: true,
                          onTap: () => _logOut(s)),
                    ]),
                  ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round initials shown when the logo photo is removed.
class _Initials extends StatelessWidget {
  const _Initials({required this.name, required this.size});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = name
        .replaceAll('.', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();
    final letters = words.isEmpty
        ? '?'
        : words.take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration:
          BoxDecoration(color: AppColors.lavenderTint, shape: BoxShape.circle),
      child: Text(letters,
          style: AppText.heading(size * 0.36, color: AppColors.purple)),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    this.value,
    required this.onTap,
    this.icon,
    this.last = false,
    this.danger = false,
    this.tag,
  });
  final String? tag;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final IconData? icon;
  final bool last;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.pinkText : AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 12),
          ],
          Expanded(
              child: Text(title,
                  style: AppText.body(15, color: fg, weight: FontWeight.w600))),
          if (tag != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.orangeSoft,
                  borderRadius: BorderRadius.circular(6)),
              child: Text(tag!,
                  style: AppText.body(11,
                      color: AppColors.orangeText, weight: FontWeight.w700)),
            ),
            const SizedBox(width: 6),
          ],
          if (value != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(value!,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(14, color: AppColors.muted)),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ]),
      ),
    );
  }
}
