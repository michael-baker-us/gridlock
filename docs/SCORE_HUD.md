# Score and interface review · Gridlock 1.48

In the Barcelona run below, **11 cars earned 670 points**. The driver has reached **4×**, and the vertical roads have the green. The old strip gave nearly equal space and weight to all four numbers. With a bright background, it was easy to read the trip count as the score.

| 1.47 | 1.48 |
| --- | --- |
| ![Barcelona with one dark strip and small gold points](review/scoreboard/run-old.png) | ![Barcelona with a taxi counter, outlined score and multiplier next to a vertical arrow](review/scoreboard/run.png) |

The taxi and progress line stay on the left. Points use the cream face, warm lower edge and dark outline of the title lettering. The multiplier and arrow share one space on the right, separate from the pause button. The game still reserves 38 canvas units in height for the readout. The street carries queue and blockage information. A score change never covers a car.

## During a drive

- The count advances at final clearance. The white tick marks the Tour's final rush, and the mint ring tracks the pace of a previous best. A run without a target omits the denominator and line.
- Each quick trip fills a mark. Three quick trips lift the multiplier by one tier. At 4× the marks stay full and the badge turns gold. The numeral keeps the tier legible without color.
- Points rise slightly as the total catches up. Reduce motion shows the exact score immediately. The record underline remains available in both settings.
- The first swipe prompt and countdown use the space that later shows the multiplier and green. Continuous Flow shows the selected axis and an amber arc while changing. Single release leaves the arrow out during play.
- City Survival keeps the clock and tier below the taxi. Boat, train and plane shifts give the countdown the visual priority of the road score and show the shift status alongside it.

## Pausing and resuming

| 1.47 | 1.48 |
| --- | --- |
| ![Previous pause screen with two equally green directions](review/scoreboard/pause-old.png) | ![Updated pause screen showing the vertical green and 11 of 14 nonstop trips](review/scoreboard/pause.png) |

The old instructions made both axes look green at once. The pause sheet now identifies the active or changing axis in words. The score is the strongest number, a missing personal record shows a dash, and the local objective uses a single count. The menu stays in place when switching tabs. The light gold indicator passes beneath dark labels so they remain legible in motion.

## Reading the finish

| 1.47 | 1.48 |
| --- | --- |
| ![Old result with 320 under Cars despite only 32 cars finishing](review/scoreboard/end-old.png) | ![New result showing 320 base points, 300 for low wait, 110 for nonstop, 1677 for streak and 115 for city](review/scoreboard/end.png) |

Here, 32 cars earned 320 **Base** points. Low wait added 300, Nonstop added 110, the streak added 1,677 and city awards added 115. Together they account for all 2,522 points. The bars compare the amounts against the largest contribution in that drive. A full bar means the largest contribution, independent of any medal threshold.

The record and medals appear beside the score in one finish banner. The share card uses the same banner. A loss keeps the reason and retry within the same sheet. Records, same-seed replay and scene inspection stay one tap away.

## Other screens and constraints

| Title | Settings | Night | Loss on a short screen |
| --- | --- | --- | --- |
| ![Tour map and progress in the dock](review/scoreboard/title.png) | ![Reduce motion switch and weather link](review/scoreboard/settings.png) | ![Four-digit score above Tokyo at night](review/scoreboard/night.png) | ![New York queue overload with retry visible](review/scoreboard/failure.png) |

The title dock uses a folded map and pin beside Tour progress. Settings uses a switch for Reduce motion and a chevron for Time & weather. The map, Bonus list, weather choices and records keep their existing navigation. Tap outside and downward dismissal still work. No extra menu level is required.

These images are exported Web packs rendered with Godot 4.7.2 Compatibility at 390 × 844 and 320 × 568. The paired Barcelona views use the same seed (1725), decisions and capture timing with reduced motion. The drive comparison is after 890 simulation steps. See [test results](ROADMAP.md), [the rendered HUD checks](../tests/quiet_hud_test.gd) and [device acceptance](DEVICE_TEST.md). The screenshots establish layout and content. Actual glance time and one-thumb comfort still need human testing.
