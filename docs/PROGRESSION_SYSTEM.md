# Progression
Approved:
- Offer two distinct eligible cards from a larger ability pool; choose exactly one.
- Exclude time cards (`Time Wizard`) in untimed mode and offer two other eligible choices.
- Trigger level-up upgrade choices via deterministic XP thresholds (`60 XP` per level; `+25 XP` per defeated Angry Carrot, `+35 XP` per correct boss challenge).
- Victory takes priority when a boss dies; if the defeat also levels up the player, show Victory before offering the earned upgrade.
- Retain combat upgrades when retrying a failed battle; reset combat upgrades (`UpgradeState.reset_for_new_run()`) when starting a fresh run, while persisting unlocked worlds, cosmetics, settings and aggregate skill metrics.
- Cap percentage-based damage, streak bonus and healing upgrades at `+150%` above base (`250%` total; base `10` becomes at most `25`). Healing clamps strictly at maximum HP.

Implemented vertical-slice ability pool (`game/resources/upgrades/`):
- **Big Bonk:** `+25%` weapon & challenge damage (max `+150%`).
- **Time Wizard:** `+5s` on challenge timers (timed mode only; max `+15s`).
- **Second Chance:** Instant `30%` Max HP heal + `+25%` future heal scaling (max `+150%`, clamped to Max HP).
- **Brain Boost:** `+2` hint charges (max `5` stored charges).
- **Combo Master:** `+50%` bonus damage on every 3rd consecutive correct answer (max `+150%`).
- **Safety Shield:** `+1` mistake/timeout damage block (max `3` active shields).

Use seeded randomness for deterministic tests. No monetization or paid random rewards.
