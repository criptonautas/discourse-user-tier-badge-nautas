import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import AsyncContent from "discourse/components/async-content";
import PluginOutlet from "discourse/components/plugin-outlet";
import dIcon from "discourse/helpers/d-icon";
import { ajax } from "discourse/lib/ajax";
import { bind } from "discourse/lib/decorators";
import getURL from "discourse/lib/get-url";
import I18n, { i18n } from "discourse-i18n";
import { tierLabel, tierProgress } from "../lib/tiers";
import { cachedFetch, earnedBadgeIds } from "../lib/user-badges-cache";

// The user menu is ~15.5rem wide: past this many rows the list is cut, unearned
// badges first, and "see all" links to /badges.
const MAX_QUESTS = 5;

// Badge names carry an ordering prefix, "[#01] say hello", that is noise here.
function questName(name) {
  return name.replace(/^\[[^\]]*\]\s*/, "") || name;
}

export default class UserTierBadge extends Component {
  @service currentUser;
  @service nautasKarma; // nautalist theme only; undefined elsewhere
  @service site;

  badgesUrl = getURL("/badges");

  // Following a link inside a dropdown must also close it. Enter on a focused
  // link fires click too, so this covers the keyboard.
  @action
  closeOnLinkClick(event) {
    if (event.target.closest("a[href]")) {
      this.args.closeMenu?.();
    }
  }

  // Name and slug for every badge on the site. The user's own payload only
  // carries badges they already hold, and the checklist has to name the ones
  // they don't.
  async allBadges() {
    return cachedFetch("badges", null, async () => {
      const json = await ajax("/badges.json");
      return (json.badges || []).map(({ id, name, slug }) => ({
        id,
        name,
        slug,
      }));
    });
  }

  // Karma comes from discourse-gamification, which may not be installed: a
  // failed lookup leaves it null. Only the last tier's "almost there" nudge
  // reads it. It is the user card's gamification_score, the total the plugin
  // shows on cards and profiles; the nautalist theme's karma service already
  // loads it for the avatar menu, so the menu asks once.
  async karma() {
    if (this.nautasKarma) {
      return this.nautasKarma.currentUserTotal();
    }
    return cachedFetch("karma", this.currentUser.id, async () => {
      const json = await ajax(
        `/u/${this.currentUser.username}/card.json`
      ).catch(() => null);
      return json?.user?.gamification_score ?? null;
    });
  }

  // The tier setting stores a group id picked from the live site. Resolve its
  // name so the tier can link to /g/, and fall back to plain text: groups the
  // viewer can't see are not serialized, so an unresolved id must not become a
  // broken link.
  groupName(group) {
    const id = [].concat(group ?? [])[0];
    return (id && this.site.groupsById?.[id]?.name) || null;
  }

  // Optional one-line description per position (user_badge.descriptions.tier_N),
  // so it works whatever the tier's name holds. lookup() and not i18n(): it
  // gives "" for a key left blank and undefined for an absent one, where i18n()
  // on Discourse 2026.3 renders both as a "[missing ...]" marker.
  descriptionFor(position) {
    return (
      I18n.lookup(themePrefix(`user_badge.descriptions.tier_${position}`)) ||
      null
    );
  }

  // The member's own level, 0 being the one before any tier.
  reachedView(tiers, reached) {
    const tier = tiers[reached - 1];
    const group = this.groupName(tier?.group);

    return {
      label: tier
        ? tierLabel(tier.name)
        : i18n(themePrefix("user_badge.level_zero")),
      groupUrl: group ? getURL(`/g/${group}`) : null,
      position: reached,
      total: tiers.length,
    };
  }

  // Heads the box with the tier reached and lists the badges of the first
  // unsatisfied one, see tierProgress().
  @bind
  async loadData() {
    const [earnedIds, badges, karma] = await Promise.all([
      earnedBadgeIds(this.currentUser),
      this.allBadges(),
      this.karma(),
    ]);

    const earned = new Set(earnedIds);
    const byId = new Map(badges.map((badge) => [badge.id, badge]));

    // visibleGroups, not the deprecated groups alias: a group the server does
    // not serialize is not counted, which fails towards the tier still open.
    const { tiers, nextIndex } = tierProgress(
      earned,
      new Set((this.currentUser.visibleGroups || []).map((g) => g.id))
    );

    // No tier has usable badge ids: nothing to show.
    if (!tiers.length) {
      return null;
    }

    const total = tiers.length;

    // Every tier satisfied: a full bar and the closing message.
    if (nextIndex === -1) {
      return {
        isDone: true,
        reached: this.reachedView(tiers, total),
        description: this.descriptionFor(total),
        value: 1,
        max: 1,
      };
    }

    const next = tiers[nextIndex];

    // Last tier special case: the first badge id is the one awarded at the
    // karma goal. Reaching the goal without the second (extraordinary
    // contribution) badge adds a nudge above the checklist, which stays so the
    // missing badge is still named.
    const [karmaBadgeId, secondBadgeId] = next.badgeIds;
    const isAlmost =
      nextIndex === total - 1 &&
      next.badgeIds.length >= 2 &&
      earned.has(karmaBadgeId) &&
      !earned.has(secondBadgeId) &&
      (karma ?? 0) >= (settings.karma_goal || 9999);

    // Class names are precomputed here: a strict-mode template cannot build one
    // from an inline conditional.
    const requirements = next.badgeIds.map((id) => {
      const badge = byId.get(id);
      const isEarned = earned.has(id);

      return {
        isEarned,
        name: badge ? questName(badge.name) : `#${id}`,
        url: badge ? getURL(`/badges/${id}/${badge.slug}`) : null,
        className: isEarned
          ? "user-tier-badge__requirement --earned"
          : "user-tier-badge__requirement --missing",
      };
    });

    const value = requirements.filter((req) => req.isEarned).length;
    const shown =
      requirements.length > MAX_QUESTS
        ? [
            ...requirements.filter((req) => !req.isEarned),
            ...requirements.filter((req) => req.isEarned),
          ].slice(0, MAX_QUESTS)
        : requirements;

    const nextGroup = this.groupName(next.group);

    return {
      isAlmost,
      reached: this.reachedView(tiers, nextIndex),
      description: this.descriptionFor(nextIndex + 1),
      next: {
        label: nextGroup ? `@${nextGroup}` : tierLabel(next.name),
        groupUrl: nextGroup ? getURL(`/g/${nextGroup}`) : null,
        missing: requirements.length - value,
      },
      requirements: shown,
      isCapped: shown.length < requirements.length,
      value,
      max: requirements.length,
    };
  }

  <template>
    {{#if this.currentUser}}
      <AsyncContent @asyncData={{this.loadData}}>
        <:content as |data|>
          {{#if data}}
            {{! Delegates clicks from the nested links, keyboard included. }}
            {{! template-lint-disable no-invalid-interactive }}
            <div
              class="user-tier-badge__layout"
              {{on "click" this.closeOnLinkClick}}
            >
              <div class="user-tier-badge__progress">
                <span class="user-tier-badge__progress-label">
                  {{#if data.reached.groupUrl}}
                    <a href={{data.reached.groupUrl}}>
                      {{data.reached.label}}
                    </a>
                  {{else}}
                    <span>{{data.reached.label}}</span>
                  {{/if}}
                  <span class="user-tier-badge__position">
                    {{i18n
                      (themePrefix "user_badge.of_total")
                      current=data.reached.position
                      total=data.reached.total
                    }}
                  </span>
                </span>
                {{! For a theme to add to the level: nautalist puts the month's karma here. }}
                <PluginOutlet @name="user-tier-badge-after-level" />
                <progress value={{data.value}} max={{data.max}}></progress>
                {{#if data.next}}
                  <p class="user-tier-badge__next">
                    {{i18n
                      (themePrefix "user_badge.to_next")
                      count=data.next.missing
                    }}
                    {{#if data.next.groupUrl}}
                      <a href={{data.next.groupUrl}}>{{data.next.label}}</a>
                    {{else}}
                      <span>{{data.next.label}}</span>
                    {{/if}}
                  </p>
                {{/if}}
                {{#if data.description}}
                  <p class="user-tier-badge__description">
                    {{data.description}}
                  </p>
                {{/if}}
              </div>

              {{#if data.isDone}}
                <div
                  class="user-tier-badge__message user-tier-badge__message--done"
                >
                  {{i18n (themePrefix "user_badge.completed")}}
                </div>
              {{else}}
                {{#if data.isAlmost}}
                  <div
                    class="user-tier-badge__message user-tier-badge__message--almost"
                  >
                    {{i18n (themePrefix "user_badge.almost_there")}}
                  </div>
                {{/if}}

                <ul class="user-tier-badge__requirements">
                  {{#each data.requirements as |requirement|}}
                    <li class={{requirement.className}}>
                      {{#if requirement.isEarned}}
                        {{dIcon "far-square-check"}}
                      {{else}}
                        {{dIcon "far-square"}}
                      {{/if}}
                      {{#if requirement.url}}
                        <a href={{requirement.url}}>{{requirement.name}}</a>
                      {{else}}
                        <span>{{requirement.name}}</span>
                      {{/if}}
                    </li>
                  {{/each}}
                </ul>

                {{#if data.isCapped}}
                  <a class="user-tier-badge__see-all" href={{this.badgesUrl}}>
                    {{i18n (themePrefix "user_badge.see_all")}}
                  </a>
                {{/if}}
              {{/if}}
            </div>
          {{/if}}
        </:content>
      </AsyncContent>
    {{/if}}
  </template>
}
