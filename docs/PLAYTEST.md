# Playtest guide

Test whether first-time players understand that a swipe releases all eligible traffic traveling in that direction and whether managing multiple queues is enjoyable. Recruit ten players, including left-handed and casual players, and repeat on a physical iPhone when one is available.

## Launch

The current local app is `build/release-1.3.0/macos/Gridlock.app`. Start an isolated logged progression run with a reproducible seed. The optional level argument starts at a selected layout for a focused test.

```sh
open -n -a "$PWD/build/release-1.3.0/macos/Gridlock.app" --args -- --playtest=global --seed=1701
open -n -a "$PWD/build/release-1.3.0/macos/Gridlock.app" --args -- --playtest=global --level=4 --seed=1701
```

Use a different starting seed for each participant. The old `single` and `linked` playtest arguments select starting levels one and two. The current game uses global swipes in either layout.

## Session

1. Allow the player to start unaided. Record the time to first valid swipe and whether the player predicts all the affected groups.
2. Let the player advance through the levels. Observe whether they deliberately release parallel roads and recognize a blocked downstream block. Note where each swipe begins and any unintended direction or extra contact.
3. On a jam, ask what caused the loss and which direction could have helped. Record voluntary retries and preference among layouts.
4. Repeat with sound and haptics disabled and with both thumb grips. Record actual grip changes and missed input.

The optional local JSONL logs contain tuning version, level, seed, tick, direction, count of affected crossings, gesture outcome, scoring, congestion and completion. They contain no touch coordinates or player identity. Regular play creates no log. Playtest starts use separate preference files. Summarize local logs with `python3 tools/summarize_playtests.py "$HOME/Library/Application Support/Godot/app_userdata/Gridlock/playtests"`. Older log schemas are grouped by tuning version.
