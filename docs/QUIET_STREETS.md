# Quiet streets · Gridlock 1.42

Mint arrows show which roads are moving. Waiting traffic leaves a line along the curb. As the wait grows dangerous, the line gets wider and picks up diagonal stripes. The center of each intersection stays clear so you can see whether a car is actually blocking it.

The [current score display](SCORE_HUD.md) separates global information into a trip counter, points and a multiplier with the active axis. They stay in the header and leave these curb signals visible.

## Same traffic, two versions

These are full 390 × 844 frames from the exported 1.41 and 1.42 Web packs in Godot Compatibility, with the same seed 1725, inputs and capture timing in each pair. They show visual changes, not a simulated iPhone display test.

| Barcelona · Rush Hour, tick 1012 | |
| --- | --- |
| 1.41 | 1.42 |
| ![A ring covers a car and short phase bars span the Barcelona junctions](review/curbs/barcelona-old.png) | ![Open junctions with mint arrows and a narrow queue stripe at lower left](review/curbs/barcelona-new.png) |

Look at the waiting vehicles below the left courtyard. The queue and the remaining bonus time now sit beside the vehicles. The white crossing paint stays visible.

| Tokyo · Rush Hour, rainy night, tick 361 | |
| --- | --- |
| 1.41 | 1.42 |
| ![Tokyo at night with green switches and a large warning circle](review/curbs/tokyo-old.png) | ![The waiting queue in the lower right has two white marks at the growing edge](review/curbs/tokyo-new.png) |

The two short marks on the lower-right curb move with the fill. They indicate accelerated pressure. The paired amber lines across lanes are a separate cue for restricted exits. [At tick 380 the same Tokyo queue reaches the critical range](review/curbs/tokyo-critical.png). Three white diagonals appear inside the red line.

| Coastal Loop · ordinary traffic, 399 simulation steps | |
| --- | --- |
| 1.41 | 1.42 |
| ![A curved road with ladder marks and a release ring](review/curbs/coastal-old.png) | ![The same curve with uninterrupted shoulders and a compact multiplier](review/curbs/coastal-new.png) |

## Research and decisions

**Where should information live?** An [experimental comparison of game displays](https://www.cas.mcmaster.ca/~carette/publications/HUDs.pdf) found that the most effective location depended on the task. In that shooter study, players read health well in a HUD and ammunition well in spatial displays. For Gridlock, the question “which street needs service?” has a physical location. The question “how many cars are left?” has one answer for the whole board. Put the first on the street and keep the second in a fixed strip.

**When should a cue demand attention?** [Matthews and colleagues on peripheral displays](https://www.madpickle.net/scott/pubs/p321-matthews.pdf) describe assigning attention levels to changing information. Apply that to a queue over its lifetime. Empty approaches have no pressure track. A wait starts as a fine line. A warning adds contrast and width. Only the last quarter gets three diagonal bands. A physical blockage keeps its corner outline because it calls for a different action, clearing the downstream street.

**What earns motion?** [Apple’s motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion) and [game design guidance](https://developer.apple.com/design/human-interface-guidelines/designing-for-games) favor brief, meaningful responses and learning through play. Keep the opening gesture and countdown in the space the multiplier will occupy. Credit a swipe through moving cars and a short change in the car icon. Keep the type still as points advance. Reduced Motion updates the value immediately. A record briefly underlines the total.

**How much can we remove?** [Dinosaur Polo Club’s discussion of traffic game minimalism](https://www.gamedeveloper.com/audio/-i-mini-motorways-i-and-the-delicate-art-of-marrying-complexity-and-minimalism) informed the review of overlapping signals. In Barcelona a single phase could have arrows, switch bars, release rings and car brackets. Keep the arrows and one small global axis indicator. Single Release and a deliberate drag can still underline eligible groups on idle curbs. A pressure warning takes precedence over the underline.

**What stays readable without sound or hue?** Xbox guidance on [contrast](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102) and [additional cue channels](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/103) informed the dark edge, growing length, increasing width and pattern changes. Markings follow the actual shoulder in left-hand traffic, on divided roads, along curves and up ramps. The priority stripe shortens over five seconds. The player never has to tap a tiny mark or turn on sound.

## Verification and open questions

The rendered regression in [quiet_hud_test.gd](../tests/quiet_hud_test.gd) freezes the town to isolate the overlay. It compares the header and street separately, checks the area of ordinary and urgent cues with Reduced Motion, and verifies that a cleared curb leaves no residue. The arrow suite checks the actual road geometry independently. The layout suite projects both ends of each approach. The rewards suite checks closed gates, critical hatching and rejected input.

These are design hypotheses, not measured improvements in player performance. On a compact iPhone, ask a first-time player to point to the next queue they would serve in the rainy Tokyo scene, then distinguish the fast-fill marks from a restricted exit. Repeat on a short rotary approach with sound off and Reduced Motion on. Record missed warnings and mistaken swipes, especially if the thumb covers the lower curb. See [device checks](DEVICE_TEST.md).
