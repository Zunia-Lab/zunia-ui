import 'package:flutter/material.dart';
import 'package:zunia_ui/src/theme/zunia_semantics_ext.dart';

import 'activity_icons.dart';

/// Structured history kinds shared with the React `@zunialab/ui` activity table.
enum ZuniaActivityKind {
  sent,
  received,
  ibc,
  swap,
  staking,
  claim,
  governance,

  /// A smart contract: a call, a payout from one, code uploaded or upgraded.
  contract,
  other,
}

/// Icon + colour tone for one activity kind.
class ZuniaActivityPresentation {
  const ZuniaActivityPresentation({
    required this.kind,
    required this.label,
    required this.iconName,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.border,
  });

  final ZuniaActivityKind kind;
  final String label;

  /// The icon inside the circular badge, drawn by [ZuniaActivityIcon].
  final ZuniaActivityIconName iconName;

  /// A text character from before the badges drew icons. Draw [iconName]
  /// with [ZuniaActivityIcon] instead.
  final String icon;
  final Color fg;
  final Color bg;
  final Color border;
}

/// Resolve badge colours + icon. Failed txs always use danger styling.
ZuniaActivityPresentation zuniaActivityPresentation(
  BuildContext context, {
  ZuniaActivityKind? kind,
  String? kindName,
  bool success = true,
}) {
  final s = ZuniaSemanticsExt.of(context);
  final resolved = kind ?? _parseKind(kindName);

  if (!success) {
    return ZuniaActivityPresentation(
      kind: resolved,
      label: 'Failed',
      iconName: ZuniaActivityIconName.xCircle,
      icon: '✕',
      fg: s.danger,
      bg: s.dangerFill,
      border: s.dangerLine,
    );
  }

  switch (resolved) {
    case ZuniaActivityKind.sent:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Send',
        iconName: ZuniaActivityIconName.arrowUpRight,
        icon: '↑',
        fg: s.danger,
        bg: s.dangerFill,
        border: s.dangerLine,
      );
    case ZuniaActivityKind.received:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Receive',
        iconName: ZuniaActivityIconName.arrowDownLeft,
        icon: '↓',
        fg: s.success,
        bg: s.successFill,
        border: s.successLine,
      );
    case ZuniaActivityKind.ibc:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'IBC',
        iconName: ZuniaActivityIconName.arrowsLeftRight,
        icon: '⇄',
        fg: s.info,
        bg: s.infoFill,
        border: s.infoLine,
      );
    case ZuniaActivityKind.swap:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Swap',
        iconName: ZuniaActivityIconName.arrowsDownUp,
        icon: '⇅',
        fg: s.accent,
        bg: s.accent.withValues(alpha: 0.16),
        border: s.accent.withValues(alpha: 0.45),
      );
    case ZuniaActivityKind.staking:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Stake',
        iconName: ZuniaActivityIconName.piggyBank,
        icon: '◆',
        fg: s.info,
        bg: s.infoFill,
        border: s.infoLine,
      );
    case ZuniaActivityKind.claim:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Claim',
        iconName: ZuniaActivityIconName.gift,
        icon: '✦',
        fg: s.success,
        bg: s.successFill,
        border: s.successLine,
      );
    case ZuniaActivityKind.governance:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Vote',
        iconName: ZuniaActivityIconName.checkSquareOffset,
        icon: '✓',
        fg: s.info,
        bg: s.infoFill,
        border: s.infoLine,
      );
    // A contract shares the swap's accent: both are dApp activity. The icon
    // tells them apart.
    case ZuniaActivityKind.contract:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Contract',
        iconName: ZuniaActivityIconName.fileCode,
        icon: '{}',
        fg: s.accent,
        bg: s.accent.withValues(alpha: 0.16),
        border: s.accent.withValues(alpha: 0.45),
      );
    case ZuniaActivityKind.other:
      return ZuniaActivityPresentation(
        kind: resolved,
        label: 'Other',
        iconName: ZuniaActivityIconName.dotsThree,
        icon: '·',
        fg: s.fgMuted,
        bg: s.glass2,
        border: s.line,
      );
  }
}

/// Amount colour: money in is green, money out is the foreground colour, a
/// failed transaction is danger. What reaches the account reads green whatever
/// brought it there: a transfer, an IBC receipt, a claim, a contract payout,
/// what a swap or a liquidity withdrawal paid out. Anything signed `-` left
/// the account. A row whose kind moves nothing to the account (staking, votes,
/// other) stays in the foreground colour.
Color zuniaActivityAmountColor(
  BuildContext context, {
  ZuniaActivityKind? kind,
  String? kindName,
  bool success = true,
  String? amount,
}) {
  final s = ZuniaSemanticsExt.of(context);
  if (!success) return s.danger;
  if (amount == null || amount.trim().isEmpty) return s.fg;
  if (amount.trim().startsWith('-')) return s.fg;
  final resolved = kind ?? _parseKind(kindName);
  return _inboundKinds.contains(resolved) ? s.success : s.fg;
}

/// Kinds whose unsigned or `+` amount is what reached the account.
const Set<ZuniaActivityKind> _inboundKinds = {
  ZuniaActivityKind.received,
  ZuniaActivityKind.ibc,
  ZuniaActivityKind.claim,
  ZuniaActivityKind.contract,
  ZuniaActivityKind.swap,
};

/// Best-effort kind from free-form indexer / API copy.
ZuniaActivityKind zuniaInferActivityKind(String summary) {
  final hay = summary.toLowerCase();
  if (RegExp(r'swap|trade|pool').hasMatch(hay)) {
    return ZuniaActivityKind.swap;
  }
  if (RegExp(r'ibc|channel-').hasMatch(hay)) return ZuniaActivityKind.ibc;
  if (RegExp(r'contract|wasm').hasMatch(hay)) {
    return ZuniaActivityKind.contract;
  }
  if (RegExp(r'claim|reward').hasMatch(hay)) return ZuniaActivityKind.claim;
  if (RegExp(r'vote|proposal|govern').hasMatch(hay)) {
    return ZuniaActivityKind.governance;
  }
  if (RegExp(r'undelegat|unbond|delegat|redelegat|stake').hasMatch(hay)) {
    return ZuniaActivityKind.staking;
  }
  if (RegExp(r'receive|inbound|deposit').hasMatch(hay)) {
    return ZuniaActivityKind.received;
  }
  if (RegExp(r'send|transfer|withdraw').hasMatch(hay)) {
    return ZuniaActivityKind.sent;
  }
  return ZuniaActivityKind.other;
}

/// The colour family of a message icon, as in the React `ActivityTone`.
enum ZuniaActivityTone {
  send,
  receive,
  ibc,
  swap,
  stake,
  claim,
  vote,
  muted,
  danger,
}

/// Icon for a Cosmos message the coarse activity kind does not already draw.
class ZuniaMessageGlyph {
  const ZuniaMessageGlyph({
    required this.iconName,
    required this.tone,
    required this.label,
  });

  final ZuniaActivityIconName iconName;
  final ZuniaActivityTone tone;
  final String label;
}

/// These already have a kind icon. A second icon would replace it.
const Set<String> _kindGlyph = {
  'MsgSend',
  'MsgMultiSend',
  'MsgTransfer',
  'MsgDelegate',
  'MsgUndelegate',
  'MsgBeginRedelegate',
  'MsgWithdrawDelegatorReward',
  'MsgVote',
  'MsgVoteWeighted',
};

/// Icon for one message type, as the React `messageActivityGlyph` draws it.
///
/// [typeName] may be a short name (`MsgUpdateClient`) or a protobuf URL.
/// `null` means the activity kind's own icon is the one to draw.
ZuniaMessageGlyph? zuniaMessageActivityGlyph(String? typeName) {
  final name =
      (typeName ?? '').split('.').last.replaceFirst(RegExp(r'^/+'), '');
  if (name.isEmpty || _kindGlyph.contains(name)) return null;
  if (RegExp(r'Swap|JoinPool|ExitPool|JoinSwap|ExitSwap').hasMatch(name)) {
    return null;
  }
  ZuniaMessageGlyph glyph(
    ZuniaActivityIconName icon,
    ZuniaActivityTone tone,
    String label,
  ) =>
      ZuniaMessageGlyph(iconName: icon, tone: tone, label: label);

  if (name.contains('Client')) {
    return glyph(
        ZuniaActivityIconName.arrowsClockwise, ZuniaActivityTone.ibc, 'Client');
  }
  if (name.contains('Timeout')) {
    return glyph(ZuniaActivityIconName.timer, ZuniaActivityTone.ibc, 'Timeout');
  }
  if (name.contains('Acknowledgement')) {
    return glyph(
        ZuniaActivityIconName.arrowUUpLeft, ZuniaActivityTone.ibc, 'Ack');
  }
  if (RegExp(r'Connection|Channel|Packet').hasMatch(name)) {
    return glyph(
        ZuniaActivityIconName.arrowsLeftRight, ZuniaActivityTone.ibc, 'IBC');
  }
  if (RegExp(r'Contract|StoreCode|Migrate|Wasm|EthereumTx').hasMatch(name)) {
    return glyph(
        ZuniaActivityIconName.fileCode, ZuniaActivityTone.swap, 'Contract');
  }
  if (RegExp(r'Grant|Revoke|Allowance|Authz').hasMatch(name) ||
      name == 'MsgExec') {
    return glyph(ZuniaActivityIconName.key, ZuniaActivityTone.muted, 'Auth');
  }
  if (RegExp(r'Proposal|Deposit').hasMatch(name)) {
    return glyph(
        ZuniaActivityIconName.checkSquareOffset, ZuniaActivityTone.vote, 'Gov');
  }
  if (RegExp(r'Validator|Unjail|Unbonding|Redelegate').hasMatch(name)) {
    return glyph(
        ZuniaActivityIconName.piggyBank, ZuniaActivityTone.stake, 'Stake');
  }
  if (RegExp(r'Reward|Commission|CommunityPool|WithdrawAddress')
      .hasMatch(name)) {
    return glyph(ZuniaActivityIconName.gift, ZuniaActivityTone.claim, 'Claim');
  }
  if (RegExp(r'Lock|Unlock|Superfluid').hasMatch(name)) {
    return glyph(
        ZuniaActivityIconName.lockSimple, ZuniaActivityTone.stake, 'Lock');
  }
  if (RegExp(r'Mint|Burn|Denom').hasMatch(name)) {
    return glyph(ZuniaActivityIconName.coin, ZuniaActivityTone.muted, 'Token');
  }
  if (name.startsWith('Msg')) {
    return glyph(
        ZuniaActivityIconName.dotsThree, ZuniaActivityTone.muted, 'Message');
  }
  return null;
}

ZuniaActivityKind _parseKind(String? name) {
  switch (name) {
    case 'sent':
      return ZuniaActivityKind.sent;
    case 'received':
      return ZuniaActivityKind.received;
    case 'ibc':
      return ZuniaActivityKind.ibc;
    case 'swap':
      return ZuniaActivityKind.swap;
    case 'staking':
      return ZuniaActivityKind.staking;
    case 'claim':
      return ZuniaActivityKind.claim;
    case 'governance':
      return ZuniaActivityKind.governance;
    case 'contract':
      return ZuniaActivityKind.contract;
    default:
      return ZuniaActivityKind.other;
  }
}
