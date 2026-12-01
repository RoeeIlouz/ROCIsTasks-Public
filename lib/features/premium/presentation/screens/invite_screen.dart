import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:rocis_tasks/core/services/auth_service.dart';
import 'package:rocis_tasks/core/services/invite_service.dart';
import 'package:rocis_tasks/core/services/subscription_service.dart';
import 'package:rocis_tasks/core/utils/app_date_formats.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';

/// "Invite friends": your code to share, and for a new account a field to
/// enter a friend's code. The server decides every claim.
class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key, this.initialCode, this.service});

  /// A code from an invite link, filled in for the new user.
  final String? initialCode;

  @visibleForTesting
  final InviteService? service;

  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  late final InviteService _service = widget.service ?? InviteService();
  late final TextEditingController _code = TextEditingController(
    text: widget.initialCode ?? '',
  );
  InviteInfo? _invite;
  bool _loading = true;
  bool _claiming = false;
  bool _claimed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final invite = await _service.myInvite();
    if (!mounted) return;
    setState(() {
      _invite = invite;
      _loading = false;
    });
  }

  Future<void> _share(AppLocalizations l10n, String code) async {
    HapticFeedback.lightImpact();
    final text = l10n.inviteShareText(
      code,
      '${InviteService.linkFor(code)}\n${InviteService.playUrl}',
    );
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await _copy(l10n, code);
    }
  }

  Future<void> _copy(AppLocalizations l10n, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.inviteCodeCopied),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static String messageFor(AppLocalizations l10n, InviteClaimResult r) =>
      switch (r) {
        InviteClaimResult.ok => l10n.inviteRedeemed,
        InviteClaimResult.invalidCode => l10n.inviteErrorInvalid,
        InviteClaimResult.self => l10n.inviteErrorSelf,
        InviteClaimResult.alreadyClaimed => l10n.inviteErrorUsed,
        InviteClaimResult.notNew => l10n.inviteErrorNotNew,
        InviteClaimResult.inviterFull => l10n.inviteErrorFull,
        InviteClaimResult.unverified => l10n.inviteErrorUnverified,
        InviteClaimResult.inviterUnverified =>
          l10n.inviteErrorInviterUnverified,
        InviteClaimResult.failed => l10n.inviteErrorFailed,
      };

  Future<void> _claim(AppLocalizations l10n) async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _claiming = true);
    final result = await _service.claim(code);
    if (!mounted) return;
    setState(() {
      _claiming = false;
      _claimed =
          result == InviteClaimResult.ok ||
          result == InviteClaimResult.alreadyClaimed;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(messageFor(l10n, result)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _verificationSent = false;

  /// Invites count only between verified email addresses (the server checks
  /// this too), so unverified accounts get a way to verify here.
  Widget _verifyCard(AppLocalizations l10n, ThemeData theme, User user) {
    return GlassContainer(
      tintColor: theme.colorScheme.tertiary,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mark_email_unread_rounded,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(l10n.inviteVerifyNeeded)),
            ],
          ),
          if (_verificationSent) ...[
            const SizedBox(height: 8),
            Text(l10n.inviteVerificationSent, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () async {
                  try {
                    await user.sendEmailVerification();
                    if (mounted) setState(() => _verificationSent = true);
                  } catch (_) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.inviteErrorFailed)),
                    );
                  }
                },
                child: Text(l10n.inviteSendVerification),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await user.reload();
                  } catch (_) {}
                  if (mounted) setState(() {});
                },
                child: Text(l10n.inviteIVerified),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final User? user = context.read<AuthService?>()?.currentUser;
    final rewardUntil = context.watch<SubscriptionService?>()?.referralProUntil;
    final canClaim = !_claimed && InviteService.isNewAccount(user);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteFriends)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null && !user.emailVerified) ...[
            _verifyCard(l10n, theme, user),
            const SizedBox(height: 16),
          ],
          GlassContainer(
            tintColor: primary,
            borderRadius: BorderRadius.circular(20),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.card_giftcard_rounded, size: 40, color: primary),
                const SizedBox(height: 10),
                Text(
                  l10n.inviteSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.inviteExplain,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                if (user == null)
                  Text(l10n.inviteSignIn, textAlign: TextAlign.center)
                else if (_loading)
                  const CircularProgressIndicator()
                else if (_invite == null)
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _loading = true);
                      _load();
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.inviteErrorFailed),
                  )
                else ...[
                  Text(l10n.inviteYourCode, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _copy(l10n, _invite!.code),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: SelectableText(
                        _invite!.code,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                          color: primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.inviteJoined(_invite!.invited, _invite!.max),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _share(l10n, _invite!.code),
                    icon: const Icon(Icons.share_rounded),
                    label: Text(l10n.inviteShareButton),
                  ),
                ],
                if (rewardUntil != null &&
                    rewardUntil.isAfter(DateTime.now())) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.inviteProUntil(
                      AppDateFormats.pattern(
                        context,
                        'd MMMM y',
                      ).format(rewardUntil),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(color: primary),
                  ),
                ],
              ],
            ),
          ),
          if (user != null && canClaim) ...[
            const SizedBox(height: 16),
            GlassContainer(
              tintColor: primary,
              borderRadius: BorderRadius.circular(20),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.inviteHaveCode,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.inviteHaveCodeHint,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.inviteCodeLabel,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _claim(l10n),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: _claiming ? null : () => _claim(l10n),
                      child: _claiming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.inviteRedeem),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
