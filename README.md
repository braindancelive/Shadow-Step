# Shadow Step 0.6.0-test.1

Standalone VISE Luau playtest. Add https://github.com/braindancelive/Shadow-Step to aVIary with test versions enabled, or use the [release ZIP](https://github.com/braindancelive/Shadow-Step/releases). Extract the runtime ZIP into LARP/bin. Keep one copy at bin/scripts/shadow_step.luau. Remove that file to uninstall. Does not require Contractor.

In free roam, walk slowly directly behind an unaware ordinary NPC and use the game's grab. Once the prompt appears, tap R for a knockout request or F for a native attack. A selected knife requests melee if still equipped during the grab. The game decides the animation and damage. No replacement grab or forced kill.

## Test status

Run texlua test.lua from the repository root. Mocked tests cover input timing, frontal approaches, alert and mission exclusions, health thresholds, target changes, input locks, delayed ownership and expiry. Live VISE behavior remains unverified. Check vise.log for [Shadow Step] and the version. On failure press R or F once during the grab to record the gate. Avoid missions and scripted characters.

The 150 maximum HP cutoff approximates heavy enemies. Above 125 the window is two seconds, otherwise three. Missing or mismatched grappler ownership prevents action.

## History

0.5 required re-detecting the nearest NPC and checking weapon selection even while holding them. 0.6 follows the previously eligible handle through the grab, uses forward vectors, tolerates a short control lock, and checks the owner before showing prompts. It logs load, rejection and action information.
