import { i18n } from "discourse-i18n";

// Parse a tier's badge_ids setting into a deduped number array. A repeated id
// must not inflate a denominator.
export function parseBadgeIds(raw) {
  return [
    ...new Set(
      String(raw || "")
        .split(",")
        .map((id) => parseInt(id, 10))
        .filter((id) => !isNaN(id))
    ),
  ];
}

// Every badge id across all tiers. The checklist and the recent-grants list
// both read this, so the tiers setting stays the single source of truth for
// which badges matter — no second id list to keep in sync.
export function tierBadgeIds() {
  return [
    ...new Set(
      (settings.tiers || []).flatMap((tier) => parseBadgeIds(tier.badge_ids))
    ),
  ];
}

// The settings' tiers that have badge ids, each marked satisfied when every
// badge is earned OR the member holds its group, which a subscription or a
// manual grant can give without the badges. nextIndex is the first unsatisfied
// tier, -1 once all are; tiers are read top to bottom, so it is also how many
// the member has reached.
export function tierProgress(earned, groupIds) {
  const tiers = (settings.tiers || [])
    .map((tier) => {
      const badgeIds = parseBadgeIds(tier.badge_ids);
      const groupId = [].concat(tier.group ?? [])[0];
      return {
        name: tier.name,
        group: tier.group,
        badgeIds,
        satisfied:
          (!!groupId && groupIds.has(groupId)) ||
          badgeIds.every((id) => earned.has(id)),
      };
    })
    .filter((tier) => tier.badgeIds.length);

  return { tiers, nextIndex: tiers.findIndex((tier) => !tier.satisfied) };
}

// A locale key always has a dot; anything else is the name typed as-is.
export function tierLabel(name) {
  return name.includes(".") ? i18n(themePrefix(name)) : name;
}
