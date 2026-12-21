/**
 * Shared activity presentation: one kind → icon, color tone, and amount sign
 * colour. Used by the extension, dashboard, and any React surface that renders
 * wallet history. The icons are drawn by `ActivityIcon` (./activity-icons).
 */

import type { ActivityIconName } from "./activity-icons";

export type ActivityKind =
  | "sent"
  | "received"
  | "ibc"
  | "swap"
  | "staking"
  | "claim"
  | "governance"
  /** A smart contract: a call, a payout from one, code uploaded or upgraded. */
  | "contract"
  | "other";

export type ActivityTone =
  | "send"
  | "receive"
  | "ibc"
  | "swap"
  | "stake"
  | "claim"
  | "vote"
  | "muted"
  | "danger";

export interface ActivityPresentation {
  kind: ActivityKind;
  /** Short label for filters / legends. */
  label: string;
  /** The icon inside the circular badge, drawn by `ActivityIcon`. */
  iconName: ActivityIconName;
  /**
   * @deprecated A text character from before the badges drew icons. Draw
   * `iconName` with `ActivityIcon` instead.
   */
  icon: string;
  tone: ActivityTone;
  /** Tailwind-friendly CSS variable for the glyph / amount. */
  fg: string;
  /** Soft fill behind the badge. */
  bg: string;
  /** Badge ring. */
  border: string;
}

const ACCENT = {
  tone: "swap",
  fg: "var(--z-accent)",
  bg: "color-mix(in srgb, var(--z-accent) 18%, transparent)",
  border: "color-mix(in srgb, var(--z-accent) 45%, transparent)",
} as const;

const TABLE: Record<ActivityKind, Omit<ActivityPresentation, "kind">> = {
  sent: {
    label: "Send",
    iconName: "arrowUpRight",
    icon: "↑",
    tone: "send",
    fg: "var(--z-danger)",
    bg: "var(--z-danger-fill)",
    border: "color-mix(in srgb, var(--z-danger) 40%, transparent)",
  },
  received: {
    label: "Receive",
    iconName: "arrowDownLeft",
    icon: "↓",
    tone: "receive",
    fg: "var(--z-success)",
    bg: "var(--z-success-fill, color-mix(in srgb, var(--z-success) 16%, transparent))",
    border: "color-mix(in srgb, var(--z-success) 40%, transparent)",
  },
  ibc: {
    label: "IBC",
    iconName: "arrowsLeftRight",
    icon: "⇄",
    tone: "ibc",
    fg: "var(--z-info)",
    bg: "var(--z-info-fill, color-mix(in srgb, var(--z-info) 16%, transparent))",
    border: "color-mix(in srgb, var(--z-info) 40%, transparent)",
  },
  swap: {
    label: "Swap",
    iconName: "arrowsDownUp",
    icon: "⇅",
    ...ACCENT,
  },
  staking: {
    label: "Stake",
    iconName: "piggyBank",
    icon: "◆",
    tone: "stake",
    fg: "var(--z-info)",
    bg: "var(--z-info-fill, color-mix(in srgb, var(--z-info) 16%, transparent))",
    border: "color-mix(in srgb, var(--z-info) 40%, transparent)",
  },
  claim: {
    label: "Claim",
    iconName: "gift",
    icon: "✦",
    tone: "claim",
    fg: "var(--z-success)",
    bg: "var(--z-success-fill, color-mix(in srgb, var(--z-success) 16%, transparent))",
    border: "color-mix(in srgb, var(--z-success) 40%, transparent)",
  },
  governance: {
    label: "Vote",
    iconName: "checkSquareOffset",
    icon: "✓",
    tone: "vote",
    fg: "var(--z-info)",
    bg: "var(--z-info-fill, color-mix(in srgb, var(--z-info) 16%, transparent))",
    border: "color-mix(in srgb, var(--z-info) 40%, transparent)",
  },
  // A contract shares the swap's accent: both are dApp activity. The icon
  // tells them apart.
  contract: {
    label: "Contract",
    iconName: "fileCode",
    icon: "{}",
    ...ACCENT,
  },
  other: {
    label: "Other",
    iconName: "dotsThree",
    icon: "·",
    tone: "muted",
    fg: "var(--z-fg-muted)",
    bg: "var(--z-glass-2)",
    border: "var(--z-line)",
  },
};

const FAILED: Omit<ActivityPresentation, "kind"> = {
  label: "Failed",
  iconName: "xCircle",
  icon: "✕",
  tone: "danger",
  fg: "var(--z-danger)",
  bg: "var(--z-danger-fill)",
  border: "color-mix(in srgb, var(--z-danger) 45%, transparent)",
};

/** Resolve icon + colours for a history row. Failed txs always use danger. */
export function activityPresentation(
  kind: ActivityKind | string | undefined,
  success = true,
): ActivityPresentation {
  const key = (kind && kind in TABLE ? kind : "other") as ActivityKind;
  if (!success) return { kind: key, ...FAILED };
  return { kind: key, ...TABLE[key] };
}

/**
 * Best-effort kind from free-form indexer / API copy when the backend does not
 * send a structured kind.
 */
export function inferActivityKind(summary: string): ActivityKind {
  const hay = summary.toLowerCase();
  if (/fail|revert|error/.test(hay)) return "other";
  if (/swap|trade|pool/.test(hay)) return "swap";
  if (/ibc|channel-/.test(hay)) return "ibc";
  if (/contract|wasm/.test(hay)) return "contract";
  if (/claim|reward/.test(hay)) return "claim";
  if (/vote|proposal|govern/.test(hay)) return "governance";
  if (/undelegat|unbond/.test(hay)) return "staking";
  if (/delegat|redelegat|stake/.test(hay)) return "staking";
  if (/receive|inbound|deposit/.test(hay)) return "received";
  if (/send|transfer|withdraw/.test(hay)) return "sent";
  return "other";
}

/**
 * Amount colour: money in is green, money out is the foreground colour, a
 * failed transaction is danger. What reaches the account reads green whatever
 * brought it there: a transfer, an IBC receipt, a claim, a contract payout,
 * what a swap or a liquidity withdrawal paid out. Anything signed `-` left the
 * account. A row whose kind moves nothing to the account (staking, votes,
 * other) stays in the foreground colour, as does an unsigned staking amount.
 */
export function activityAmountClass(
  kind: ActivityKind | string | undefined,
  success = true,
  amount?: string | null,
): string {
  if (!success) return "text-[var(--z-danger)]";
  if (!amount) return "text-fg";
  if (amount.trim().startsWith("-")) return "text-fg";
  const key = (kind && kind in TABLE ? kind : "other") as ActivityKind;
  return INBOUND_KINDS.has(key) ? "text-[var(--z-success)]" : "text-fg";
}

/** Kinds whose unsigned or `+` amount is what reached the account. */
const INBOUND_KINDS: ReadonlySet<ActivityKind> = new Set(["received", "ibc", "claim", "contract", "swap"]);

export const ACTIVITY_KINDS = Object.keys(TABLE) as ActivityKind[];

/**
 * Icon for a Cosmos message the coarse activity kind does not already draw.
 *
 * Send, receive, swap, stake, claim, and vote keep the kind icon. Everything
 * else, including a type this wallet has never described, gets a mark so the
 * row is not an empty circle.
 */
export interface MessageGlyph {
  iconName: ActivityIconName;
  /** @deprecated The text character from before icons; draw `iconName`. */
  icon: string;
  tone: ActivityTone;
  label: string;
}

const UNSUPPORTED_MESSAGE: MessageGlyph = {
  iconName: "dotsThree",
  icon: "✳",
  tone: "muted",
  label: "Message",
};

/** These already have a kind glyph. A second icon would replace it. */
const KIND_GLYPH = new Set([
  "MsgSend",
  "MsgMultiSend",
  "MsgTransfer",
  "MsgDelegate",
  "MsgUndelegate",
  "MsgBeginRedelegate",
  "MsgWithdrawDelegatorReward",
  "MsgVote",
  "MsgVoteWeighted",
]);

function glyph(iconName: ActivityIconName, icon: string, tone: ActivityTone, label: string): MessageGlyph {
  return { iconName, icon, tone, label };
}

/**
 * Icon for one message type.
 *
 * `typeName` may be a short name (`MsgUpdateClient`) or a protobuf URL.
 * `null` means the activity kind's own icon is the one to draw.
 */
export function messageActivityGlyph(typeName: string | undefined): MessageGlyph | null {
  const name = (typeName ?? "").split(".").pop()?.replace(/^\/+/, "") ?? "";
  if (!name) return null;
  if (KIND_GLYPH.has(name)) return null;
  if (/Swap|JoinPool|ExitPool|JoinSwap|ExitSwap/.test(name)) return null;

  if (/Client/.test(name)) return glyph("arrowsClockwise", "↻", "ibc", "Client");
  if (/Timeout/.test(name)) return glyph("timer", "⏱", "ibc", "Timeout");
  if (/Acknowledgement/.test(name)) return glyph("arrowUUpLeft", "↩", "ibc", "Ack");
  if (/Connection|Channel|Packet/.test(name)) return glyph("arrowsLeftRight", "⇄", "ibc", "IBC");
  if (/Contract|StoreCode|Migrate|Wasm|EthereumTx/.test(name)) {
    return glyph("fileCode", "λ", "swap", "Contract");
  }
  if (/Grant|Revoke|Allowance|Authz/.test(name) || name === "MsgExec") {
    return glyph("key", "⚑", "muted", "Auth");
  }
  if (/Proposal|Deposit/.test(name)) return glyph("checkSquareOffset", "✓", "vote", "Gov");
  if (/Validator|Unjail|Unbonding|Redelegate/.test(name)) return glyph("piggyBank", "◆", "stake", "Stake");
  if (/Reward|Commission|CommunityPool|WithdrawAddress/.test(name)) {
    return glyph("gift", "✦", "claim", "Claim");
  }
  if (/Lock|Unlock|Superfluid/.test(name)) return glyph("lockSimple", "◆", "stake", "Lock");
  if (/Mint|Burn|Denom/.test(name)) return glyph("coin", "✳", "muted", "Token");
  if (name.startsWith("Msg")) return UNSUPPORTED_MESSAGE;
  return null;
}
