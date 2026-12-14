import Component from "@glimmer/component";
import { service } from "@ember/service";
import AsyncContent from "discourse/components/async-content";
import dIcon from "discourse/helpers/d-icon";
import { bind } from "discourse/lib/decorators";
import { i18n } from "discourse-i18n";
import { tierLabel, tierProgress } from "../../lib/tiers";
import { earnedBadgeIds } from "../../lib/user-badges-cache";

// The redesigned profile (core's user_profile_redesign upcoming change) leads
// its stats grid with a trust level card. This is the tier card beside it,
// built from core's own card and segment classes so it reads as native. It
// shows the tier reached, where the avatar menu shows the one in progress.
export default class UserTier extends Component {
  @service siteSettings;

  @bind
  async loadTier() {
    const user = this.args.outletArgs.user;
    const { tiers, nextIndex } = tierProgress(
      new Set(await earnedBadgeIds(user)),
      new Set((user.visibleGroups || []).map((group) => group.id))
    );

    if (!tiers.length) {
      return null;
    }

    const reached = nextIndex === -1 ? tiers.length : nextIndex;

    return {
      label: reached
        ? tierLabel(tiers[reached - 1].name)
        : i18n(themePrefix("user_badge.level_zero")),
      segments: tiers.map((_, index) => (index < reached ? "--filled" : null)),
      help: i18n(themePrefix("user_badge.of_total"), {
        current: reached,
        total: tiers.length,
      }),
    };
  }

  <template>
    {{! The outlet also exists in the old profile layout, which lacks these
        classes. }}
    {{#if this.siteSettings.user_profile_redesign}}
      <AsyncContent @asyncData={{this.loadTier}}>
        <:content as |tier|>
          {{#if tier}}
            <div class="user-profile-stats__stat stats-user-tier">
              <div class="user-profile-stats__header">
                <div class="user-profile-stats__label">
                  {{i18n (themePrefix "user_badge.level")}}
                </div>
                <div class="user-profile-stats__icon">{{dIcon "medal"}}</div>
              </div>
              <div class="user-profile-stats__value">{{tier.label}}</div>
              <ol aria-hidden="true" class="user-trust-level__segments">
                {{#each tier.segments as |segment|}}
                  <li class={{segment}}></li>
                {{/each}}
              </ol>
              <div class="user-profile-stats__help">{{tier.help}}</div>
            </div>
          {{/if}}
        </:content>
      </AsyncContent>
    {{/if}}
  </template>
}
