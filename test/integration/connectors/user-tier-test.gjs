import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import UserTier from "../../../discourse/connectors/user-summary-stat/user-tier";

const TIERS = [
  { name: "anons", badge_ids: "10,11", group: [] },
  { name: "nautas", badge_ids: "20,21", group: [42] },
  { name: "traders", badge_ids: "30", group: [] },
];

function stub(earned) {
  pretender.get("/user-badges/alice.json", () =>
    response({ badges: earned.map((id) => ({ id })), user_badges: [] })
  );
}

module("User Tier Badge | profile card", function (hooks) {
  setupRenderingTest(hooks);

  let originalTiers;

  hooks.beforeEach(function () {
    localStorage.clear();
    originalTiers = settings.tiers;
    settings.tiers = TIERS;
    this.siteSettings.user_profile_redesign = true;
  });

  hooks.afterEach(function () {
    settings.tiers = originalTiers;
  });

  test("shows the tier reached, a group counting without its badges", async function (assert) {
    // Tier 1 by badges, tier 2 by its group alone, tier 3 still open.
    stub([10, 11]);
    const outletArgs = {
      user: { id: 7, username: "alice", visibleGroups: [{ id: 42 }] },
    };
    await render(<template><UserTier @outletArgs={{outletArgs}} /></template>);

    assert.dom(".stats-user-tier .user-profile-stats__value").hasText("nautas");
    assert
      .dom(".stats-user-tier .user-trust-level__segments li.--filled")
      .exists({ count: 2 });
    assert
      .dom(".stats-user-tier .user-trust-level__segments li")
      .exists({ count: 3 });
    assert
      .dom(".stats-user-tier .user-profile-stats__help")
      .hasText("level 2 of 3");
  });

  test("names level zero when no tier is reached", async function (assert) {
    stub([]);
    const outletArgs = { user: { id: 8, username: "alice" } };
    await render(<template><UserTier @outletArgs={{outletArgs}} /></template>);

    assert
      .dom(".stats-user-tier .user-profile-stats__value")
      .hasText("newcomers");
  });

  test("renders nothing without the profile redesign", async function (assert) {
    this.siteSettings.user_profile_redesign = false;
    stub([10, 11]);
    const outletArgs = { user: { id: 9, username: "alice" } };
    await render(<template><UserTier @outletArgs={{outletArgs}} /></template>);

    assert.dom(".stats-user-tier").doesNotExist();
  });
});
