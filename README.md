# User Tier Badge

**ENGLISH** | [ESPAÑOL](README.es.md)

Maintained by Criptonautas. Not affiliated with or endorsed by Discourse (Civilized Discourse Construction Kit, Inc.).

Discourse theme component showing a member's progress through custom badge
tiers — not trust levels. Each tier is a set of badges; completing the set
unlocks a group.

## Features

- **Tier progress in the avatar menu** — the tier reached ("level N of M"), a
  progress bar towards the next one, "X challenges away from @group" and a
  checklist of that tier's badges, ticked when earned. Long tiers show five
  rows (unearned first) and a "see all" link to `/badges`. A leading
  `[prefix]` in a badge name is not shown. Following any link in the box
  closes the menu.
- **Description** — an optional line per tier position, from the component's
  translations (`user_badge.descriptions.tier_N`; blank shows none). Hidden in
  the avatar menu, which is long enough already.
- **The reached tier stays on show** — once every tier is complete, the last
  one keeps its full bar and description, with a closing message instead of
  the checklist.
- **"Almost there" nudge** — on the last tier, a member who holds its first
  badge (the one awarded at `karma_goal` total karma) and has reached that
  score sees a nudge above the checklist while the second badge is missing.
  Karma is the user card's discourse-gamification total; without the plugin
  there is no nudge.
- **Tiers defined by badge ids** in an `objects` setting, one row per tier with
  the group it unlocks. A tier's `name` is either a locale key under
  `user_badge.tiers` (anything with a dot) or the name as plain text. Holding the group also satisfies the tier, so a
  subscription or a manual grant counts.
- **Tier card on the redesigned profile** — with core's `user_profile_redesign`
  upcoming change on, the Summary tab's stats grid gets a card beside the trust
  level one: the tier reached, one segment per tier and "level N of M".
  Level zero reads "newcomers" (`user_badge.level_zero`). Nothing shows in the
  old profile layout.
- **Recent tier badges** — who most recently earned one, newest first, one row
  per member. Not placed anywhere by default; see
  [Recent tier badges in the right sidebar](#recent-tier-badges-in-the-right-sidebar).
- **Browser cache** with a configurable TTL, so badge lookups don't repeat on
  every page view.

## Requirements

The box renders into the `custom-user-menu-after-user-info` outlet, which only
[discourse-custom-user-menu-nautas](https://github.com/criptonautas/discourse-custom-user-menu-nautas)
provides (a fork of Manuel Kostka's Custom User Menu). Without it the box simply
doesn't show; nothing breaks. The block `theme:user-tier-badge:badge` is still
registered for themes that want to place the box in a block outlet themselves.

The box has an outlet of its own, `user-tier-badge-after-level`, right under the
level, for themes that add to it.

## Recent tier badges in the right sidebar

[Right Sidebar Blocks](https://github.com/discourse/discourse-right-sidebar-blocks)
renders any component by its name, so no extra setup is needed here. Add this
row to its `blocks` setting:

```json
{ "name": "recent-tier-badges" }
```

That component shows the sidebar on desktop topic lists only (it lives in the
`before-list-area` outlet), never on topic pages or phones. The row count is
this component's `recent_badges_count`. A theme can also place the same list
in a block outlet by its block name, `theme:user-tier-badge:recent-badges`.

## Install

Install discourse-custom-user-menu-nautas first (it replaces the upstream
Custom User Menu). Then upload this component in **Admin > Customize > Themes**,
attach both to your active theme, and fill the `tiers` setting with each tier's
badge ids and group.

## License

MIT. See [LICENSE](LICENSE).

Text of this README under [CC BY-NC-SA 4.0](CC-BY-NC-SA-4.0.txt).
