# Gridlock · Interface overhaul for Sol

## Title gestures in 1.31.0

A sideways drag on the title moves the streets under a stationary logo and controls. Release to change one board. A short drag or cancelled touch returns the streets to center. Swipe up to play immediately, even during a transition. Tapping the yellow button retains the countdown. The arrows on either side provide a tap alternative, with the same press feedback as the dock. Reduced motion switches boards without panning.

The title uses screen directions. During play the original directional swipes still work along the screen axes and the projected roads. An open menu handles its own gestures.

## Tour navigation in 1.30.0

![World Tour title, destination map and Bonus chapter](review/ui/tour-home.png)

The largest navigation button opens the Tour map and shows cleared stops. The yellow play button pairs the destination with its target. A player can still start immediately by swiping the scene.

Home, Run or Results shares the same first tab position with Tour, Bonus and Settings beside it. Switching between map and list keeps the sheet in place. Bonus groups the original roads, daily challenge and Specials. Daily drives and active dispatch shifts retain their dedicated return controls.

The screenshots and motion clip below show the earlier navigation.

## iPhone controls in 1.28

![Gridlock running at portrait phone size, showing the title, an active drive and Pause](review/ui/iphone.png)

[Watch the button press, tab change and pull to dismiss](review/ui/controls.gif). The clip holds a few frames to make each interaction easier to see.

### What changed and why

- **Show the press immediately.** The raised face, icon and label sink together while the base and hit area stay put. An interrupted tap releases the face without activating it. The design uses Apple's [button guidance](https://developer.apple.com/design/human-interface-guidelines/buttons) for a distinct pressed state and a 44 × 44 point target. Confirmed native taps can also give a small [haptic cue](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) when Haptics is on.
- **Keep the road visible.** The car count, points, active axis and a thin progress bar share the existing 229 × 38 canvas area. The separate yellow Pause button stays clear of the top inset. The bottom stays available for swipes. Pause shows the score comparison and control reminders when the driver can read them. This follows Apple's [guidance for game interfaces and safe areas](https://developer.apple.com/videos/play/wwdc2024/10085/).
- **Keep the thumb in one place.** Following Apple's [sheet guidance](https://developer.apple.com/design/human-interface-guidelines/sheets), the tabs share one bottom sheet. Switching a tab moves the selection marker and keeps the footer anchored. A short pull settles back. A longer pull closes the menu. The map captures pans inside its bounds so exploring a city never dismisses the menu.
- **Let the player control movement.** [Motion](https://developer.apple.com/design/human-interface-guidelines/motion) ties each response to a gesture. Following Apple's [accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility), **Settings → Reduced motion** keeps the press tint and makes transitions instant. The web build reads the browser's reduced motion preference when no value is saved. Native players choose it in Settings. A tap outside the sheet or on the footer works without dragging.

### Timing and checks

These timings are Gridlock tuning choices. Touch-down immediately applies part of the press and takes 55 ms to reach full depth. A confirmed tap holds for 26 ms and releases over 95 ms. The sheet opens in 210 ms and closes or settles in 130 ms. The tab marker moves in 150 ms. The title enters in 140 ms and leaves in 100 ms. Traffic and new input never wait for a transition.

Run `godot --path . --fixed-fps 60 --script tests/ui_motion_test.gd` with a display. The fixture checks intermediate frames, tapping a moving target, reversing a transition, cancellations, reduced motion and separation from road commands. Add `-- --frames` to capture every other frame. On physical iPhones, check touch response, thumb reach near the home indicator and the strength of the native haptic cue.

## Original design study

**Design proposal · 23 December 2026 · based on 1.21.0 (`b3c0092`)**

**Make the town the title screen. Let the first swipe change the lights.** Once traffic moves, leave a small counter at upper left, Pause at upper right and the entire lower edge available to the thumb. When a queue is in trouble, mark that queue and say what will help. On pause, give the thumb one large Resume button.

![Proposed Gridlock title, normal driving and pause over Park Avenue](review/ui/overview.png)

[Open the interactive study](review/ui/index.html) locally in a browser. Choose a scene and use **Show original** to compare the title, drive, pause, train and clear screens. Try a swipe on the title, Pause → Sound → Resume and Clear → Breakdown. On a phone, use the scene selector above the example. The HTML uses local fonts and stills. It demonstrates layout and some navigation, with illustrative controls, fixed scores and no running simulation or saves. The gallery above also works in a repository preview.

**Scope for execution** — replace the presentation and navigation on all 21 road boards and three dispatch shifts. Keep traffic, queues, scores, pressure during closures, unlocks, records, weather, audio preferences and deterministic commands intact. Two intentional interaction changes need specific testing. Cold launch waits for a player action, and instant mute moves inside Pause. The original proposal was approved for implementation in 1.22.

## 1. What is taking up the screen

I captured Park Avenue and Pine Pass in Godot 4.7.2 at 390 × 844, seed 1725, day and clear. I inspected the 1.20 compact, pause and results captures as an additional small-screen check. The examples here use the 1.21 runtime. The proposed stills hide the existing panels while retaining the same camera and scene. Road cues are drawn by the existing queue and group routines. The train rings are drawn in the study. All percentages below are **screen area inside panel bounds**, excluding shadows, safe insets, scene markers, transparent touch padding and global dimming. They describe visual coverage, not usable gameplay area or player performance.

| State | Current bounds | Current | Study bounds | Study |
|---|---|---:|---|---:|
| [Ordinary driving](review/ui/road.png), excluding hint | 362 × 105 | 11.55% | 229 × 38 and 36 × 36 | **3.04%** |
| Driving with one line | 362 × (105 + 50) | 17.05% | Same plus 196 × 36 [warning](review/ui/warning.png) | **5.18%** |
| [Pine Pass](review/ui/rail.png) during braking | 362 × (130 + 94) | 24.63% | 187 × 38, 36 × 36 and 272 × 36 | **5.53%** |
| [Pause](review/ui/paused.png) | 366 × 732 | 81.39% | 390 × 382 | **45.26%** |

Divide summed rectangle areas by 329,160. The round Pause icon is charged its full bounding square. The original road capture shows a learned-direction prompt, so use the second row for its full visible footprint. A two-line road prompt reaches 18.37%. The proposed warning is a different moment in the same seed. The train example trades permanent score and legend for a useful status line. The [existing result](review/ui/won.png) has seven lines below its heading and retains gameplay controls.

Three causes stand out in the code.

* [StreetHUD](../scripts/hud.gd) draws the running HUD before drawing results or modal screens. The top of the old score panel peeks out behind Pause. The same heavy panel, centered type and large filled buttons serve status, instructions, settings and navigation. The eye gets few clues about what can be pressed.
* [Main._update_safe_area](../scripts/main.gd) reserves **116 + 84** logical units on roads and **139 + 116** on specials, plus insets. A road with no prompt still pays for a footer. The camera also changes fit on completion. Just deleting the panels leaves the composition unchanged.
* A regular launch enters a three-second pre-start window. There is no dedicated home state. The simulation can begin while someone is finding Settings. Meanwhile `_begin()` acts on the speaker and pause targets on touch-down, so even a drag from those targets can interrupt a run.

## 2. Research translated into decisions

| Evidence | Decision for Gridlock |
|---|---|
| [Apple’s onboarding guidance for games](https://developer.apple.com/app-store/onboarding-for-games/) favors early interaction, contextual teaching and an accessible refresher. [Game Developer’s Crossy Road analysis](https://www.gamedeveloper.com/design/what-design-lessons-can-we-learn-from-crossy-road-) identifies consistency between simple controls and menus. | Put the title over the actual selected intersection. Let a valid first swipe operate it. Offer one short prompt and a replayable How to play page. Retain Gridlock’s original lettering, scenery and controls. |
| [Dinosaur Polo Club’s Mini Metro postmortem](https://www.gamedeveloper.com/audio/postmortem-dinosaur-polo-club-s-i-mini-metro-i-) describes coordinating menu scenery, tutorial and in-game interface during its design pass. | Give those three surfaces one visual vocabulary. Use the town’s geometry for the wordmark, a real neighborhood behind it, and the same shoulder marks in play and help. |
| [Apple’s game UI talk](https://developer.apple.com/videos/play/wwdc2017/811/) separates status from interactive controls. [Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls) covers safe placement, press feedback and reducing overlays. | Flat counters ignore input. Only buttons depress. Protect the whole board as a swipe surface. Use one large action per menu. |
| [Apple’s handheld design session](https://developer.apple.com/videos/play/meet-with-apple/243/) recommends 44-point targets on iPhone and scrolling where content needs room. [Xbox Accessibility Guideline 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102) explains contrast against changing game backgrounds. | Give the 36-unit Pause face a larger invisible hit area. Keep a small opaque background under numbers. Use text, shape and direction alongside color. Scroll secondary menus before shrinking type. |
| [Four experiments comparing HUD, in-world and spatial displays](https://research.monash.edu/en/publications/an-empirical-comparison-of-first-person-shooter-information-displ/) found that performance varied with the kind of information shown. These experiments involved shooters. | Test a division of labor here. Stable counts belong at the edge. A developing overload belongs beside the cars it threatens. Compare warning recognition with 1.21 before removing cues. |

These sources inform the design choices. Coverage budgets, timing, placement and comprehension targets below are Gridlock hypotheses for testing.

## 3. Visual direction

Use the look of a painted traffic sign above a miniature town. The only large piece of display art is the original **GRIDLOCK** wordmark in the study. Its clipped corners, short orange extrusion and dark edge echo the rooftops. Use the SVG paths in `#letters` as the vector master, flatten the repeated layers for import, and keep lettering upright. No additional title illustration, blurred live background, ornamental currency, badges on every row or unrelated skyline.

| Element | Specification at reference size |
|---|---|
| Materials | Asphalt `#142E36` for numerals’ backing and line art, enamel `#FFF8E6` for one menu surface, yellow `#FFC343` for the primary button, mint `#ADF7BE` for active flow. Keep world warning colors with contrasting outlines and symbols. |
| Type | Reuse shipped Nunito Black for 30–32 headings, 40–44 result points, 21–23 counters and major actions. Nunito Bold at 16–17 for labels and 15–16 for secondary values. Left-align titles and rows. Reserve fixed numeral widths for frequently changing counts. |
| Shape | Flat 4–6 unit corners on passive readouts. Primary action has a dark 3-unit edge, shallow 4-unit downstroke and 8-unit corners. Plain secondary rows use one thin separator and a trailing value or chevron. One short striped edge identifies a paused sheet. |
| Motion | Button responds on press and settles by 100 ms. Title clears in at most 150 ms, with no input lock. Resume dismisses immediately. Keep feedback beside the action. Reduced motion uses direct state changes with static checks, outlines and text. |

Create one family of thick, simple car, pause, speaker, check, lock and axis symbols. Draw vectors for directional arrows and controls to avoid font fallback differences in Safari. Use the double-ended axis symbol only for an established green. Keep arrows out of the intersection center. No reliance on size or tint alone to indicate interaction, current selection, locks or danger.

## 4. Screen and gesture contract

### Cold launch and return

1. After the required platform splash, load the saved accessible board with its actual time and weather. Show the wordmark above its stops, a thumb-height **Swipe to play** sign with the board name and target, and **Levels · Specials · Settings** along the bottom. The example is a returning Park Avenue player. Fresh saves open Market Corner. Never imply a saved mid-run when only a board selection exists.
2. Hold the prepared board without advancing `Traffic.step()`, start delay, score, gates, daily selection or playtest duration. Keep the idle frame cap. No second world, fake moving cars, automatic demo, forced tutorial or timed title dismissal.
3. On first play show one valid example such as “Swipe up or down to turn both green.” Respect Single release and the opening group selected by the current teaching logic. A swipe on the board or sign previews normally and commits **exactly once** through the existing recognizer. On a valid direction enter the run and call `_attempt()` on the same contact. Let `Traffic.swipe()` decide whether it starts immediately. If no group can go, show the existing reason and keep the ordinary countdown. A tap on the sign just begins the existing three-second window. Taps on scenery do nothing.
4. Taps on the three navigation targets open a menu. Back returns to the same still board. Selecting a different road from the title prepares its opening without starting it. Entering a confirmed shift starts its ordinary countdown. After play begins, retries and next boards go directly to gameplay. Never insert the title between runs.
5. Keep explicit preview, simulation, test and benchmark entry paths deterministic. Make launch intent explicit in fixtures. Normal cold start gets the title. Focus loss during gameplay returns to Pause and requires Resume. Focus loss on the title, a submenu or results must never start traffic. A terminal run returns to results.

### Driving

| State | Always visible | Only when needed |
|---|---|---|
| Finite road or daily | Car glyph, **12 / 22**, **237 pts**, current ↕ or ↔ in Continuous Flow, Pause | Daily identity and goal at entry. A single short prompt before a first move. A brief gain beside points on a clear. |
| Endless | Exact points, active axis if applicable, Pause | New record marker when crossed. Personal best and comparison in Pause or results. |
| Single release | The same progress and points, Pause | Preview the chosen direction during a drag. Omit a persistent green. |
| Paused or terminal | Only the active menu and relevant frozen world evidence | Hide the previous HUD, sound button, live hints, idle effects and gameplay hit regions. |

Place the readout 16 units from the left and 5 below the safe top. At upper right center a 36-unit Pause face in a 46-unit or larger effective target. Leave an 8-unit gap from the widest readout. No permanent footer, goal progress bar, level title, best, weather, difficulty, sound button or scoring tutorial during ordinary play. Show board, mode and conditions in Pause. Show records and full scoring in Details. Keep point feedback without duplicating the current gain as a second full-width announcement. Coalesce simultaneous scoring events over the existing feedback window, then retire the gain without sliding the axis. On narrow screens omit transient text first.

**The green indicator describes the current state. The bottom line suggests an action.** The warning example intentionally shows a vertical green and “Swipe left or right” together. During a drag, preview affected groups on the board. Change the committed axis only after the model accepts it. An empty but valid green stays selected for future traffic. Keep both road directions lit and show held exits with the existing broken mark.

### One place for an instruction

Retain pressure tracks for every filling queue, occupied slots, bracketed groups, held exits, blocked hatching, gate timers, service vehicles and route previews. A short plain sign near the bottom appears only when useful. Use a single winning message with a stable anchor. Never put one banner on top of another.

| Priority | Trigger | Example and exit condition |
|---|---|---|
| 1 | Active pressure at the existing 50% alert or 75% critical threshold | Mark the most urgent queue from `urgent_queue()`. Show “Swipe left or right” only when it helps. Keep all local bars and end marks. Critical adds **!**. Replace the instruction immediately when the useful action changes. |
| 2 | Blocked exit, recoverable spillback, local closure or approaching gate | Use the existing relief and gate logic. “Clear the exit first”, “Bridge closed · 3 s” or “Hold upstream traffic”. Never recommend sending cars through a closed gate. Keep pressure running. A partial jam stays playable. |
| 3 | Rejected action or preview reason | Briefly name the cause, e.g. “Cross traffic clearing”. If a safety warning wins, acknowledge rejection locally and drop stale text. |
| 4 | New mechanic or first eligible shared release | One action, e.g. “Swipe right for both crossings”. Retire after learning, respect existing saved flags and keep help available. |
| 5 | Routine success | Keep a short stop-line response, saved check, Nonstop marks and the score change. No recurring instructional strip or scrolling queue of old rewards. |

Extract structured candidates including cause, lane, segment, crossing, direction, priority and expiry from `direction_hint()`. Reuse model decisions for gates and multi-lane relief. Verify scenarios where the highest-pressure queue needs downstream clearance. Never infer a safe move from a heading alone. Prefer a stable tie break, recompute on gate/pressure changes and discard expired feedback. A higher-priority message can interrupt immediately. If a sign would cover the critical marker, relocate the sign to the free edge. Do not move the camera mid-gesture.

### Special dispatch

The header gives **time remaining first** and **completed / total with unit** second. Show tenths with fixed width and a clock outline under ten seconds. Put points and best in Pause and results, with a small temporary gain on clear. One swipe still dispatches one command regardless of road preference. Show the shift’s control key during countdown and on first use, on demand in Help and again after repeated invalid attempts. Rotate no tips while decisions are pending.

| Shift | Keep at the vehicle or resource | One short contextual line |
|---|---|---|
| Canal Steps | Chamber level, motion, available spaces, boat sizes and preview batch | “↑ Lift · ↓ Lower”, then “Boat in 1.2 s” or “Returning empty · 2 s” when relevant |
| Pine Pass | Ready outlines, reserved track, braking mark, occupied siding and rear clearance | “↑ Siding · ← Freight · → Local”, then “Tail clearing” or a braking warning |
| Beacon Field | Arrival timing, reserved slot, runway occupancy and wake indication, returning plane | “↑ Reserve · → Depart”, then “Wake · 1.4 s” or “Reserve returning plane ↑” |

Build these from shift state and pure previews. Preserve information currently spread across `status()`, `hint()` and `preview()`. Keep simultaneous safety information locally, especially the next arrival while wake is active. During a drag prioritize the preview path and give the reason for denial. When released, restore current conditions. Do not display a legend, its paraphrase and “one swipe” every frame. Keep a persistent compact key available via Settings if first-time users cannot recall the mapping in tests.

### Pause, selection and settings

**Pause** freezes immediately on a confirmed tap. Use a bottom sheet with a light scrim, “Paused”, board name, difficulty and control mode, two rows for Levels and Settings, paired Sound and How to play actions, then yellow **Resume**. Keep at least the upper half of a standard portrait screen visible. Include current sound state, with immediate toggle and save. Aim for two taps to mute from play, one more to resume. Keep `web/audio-unlock.js` working from the first trusted gesture. Test mute discovery and the cost of losing one-tap mute. If it fails, test a small speaker in the title or an optional in-run shortcut before restoring permanent chrome.

**Navigation** uses a caller stack. Back returns to the page that opened a sheet, retaining chapter, scroll offset and pending edits. Only Resume or an explicitly chosen start action advances play. Special Pause replaces Levels with Return to town, restoring the same paused road. Daily Pause uses Return to town and keeps the existing ordinary seed recovery. A result must still offer a way to browse levels without retrying. Route Settings, How to play and score breakdown back to their owner. Never place a running input region beneath an active sheet.

**Levels** opens at the current chapter. Show a real local landmark, chapter name, chapter position and previous/next controls, then three or four simple rows. Distinguish Current, Ready, Cleared and Locked with words and marks. Name the actual prerequisite from `LevelRoute.track_neighbor()`. Keep both tracks, gaps, Endless and the 20 finite-board denominator. Use `LevelRoute.PAGES` and stable IDs. A detail view holds the lesson, current-mode best and Classic record, with an explicit Play action for a new board. Show Today’s drive and Specials as distinct destinations after the list. Keep the daily lock explanation, date, stamp count and date-pinned record. Snapshot the browsed date on entry and use it on activation across midnight. The study shows only the first chapter and one playable preview link.

**Specials** is also one tap from the title. Show the three existing pictograms, titles, a verb describing the decision, current difficulty and best. Select Normal, Busy or Rush before starting. Keep the saved road difficulty untouched. Do not offer a flow toggle inside a shift.

**Settings** groups immediate Sound, Haptics, Reduced motion, Time and Weather above staged Controls and Difficulty. Retain every choice including Auto, Sunset and Fog. Show a live view of the paused scene as conditions change. Offer a separate shorter conditions sheet if needed for visibility. Use **Done** unless pending changes require **Restart with changes**. Explain the reset before activation. Back discards only staged choices. Applying from the title prepares the new board and returns to title. Applying mid-run keeps the existing paused restart behavior. Daily locks both staged choices and explains why. Special settings stage difficulty only and retain the seed. Keep How to play brief, with a separate scoring section for wait decay, Nonstop eligibility and each shift’s bonus.

### Results

* **Clear** — lead with score, cars and one personal comparison or first clear reward. Put the name of the actual next destination on the primary action. Use `next_destination()`, including the no-next-board case. Keep landmarks, stamp and replay deltas in Details if crowded. Make **Same traffic** distinct from fresh traffic.
* **Queue overload** — freeze the failed lane with its full bar, end marker and a single concrete explanation. A bridge failure should explain the queue filled while closed. Show the missing car count if applicable. For **Gridlock**, mark every stalled crossing and explain that no direction can free traffic. Never show Gridlock for one recoverable blockage.
* **Endless, daily and special** — preserve the existing best eligibility, daily replay date, shift summary, same-seed replay and Return to town behavior. Show a new-shift action only where one is allowed. Expose the existing daily shortcut and Levels from a secondary results menu. Keep the complete breakdown, including wait savings, skill or Nonstop points, classic records where relevant and one replay comparison.
* Keep the current single upward retry or advance gesture. Offer a matching tap button. Route each once through a common transition, including the current road retry’s opening command. A tap on Same traffic never also commits the primary action. Special retries consume the initiating gesture. Dismiss all gameplay buttons and let players collapse a result to inspect the frozen board if the sheet would hide the cause. Expand Details on request.

## 5. Engineering sequence

Work in small increments with the same seeds and reference frames. Proposed file names under `scripts/ui/` are new. Keep `StreetHUD` as the integration point while replacing individual pieces.

| Order | Deliverable and code boundaries | Exit check |
|---|---|---|
| 0 · Baseline | Capture 1.21 at the same ticks for launch, quiet road, alert, closure, paused settings, results and each special. Record projected stop, pressure and control rectangles. Add a fixture using isolated saves and a direct-run launch intent for existing tests. | Reproduce the table above and existing test behavior. Record first command, tick, seed, score and camera fit before changing presentation. |
| 1 · Layout and ownership | Add `ui/layout.gd` and `ui/theme.gd` for sizes, fonts, safe bounds, hit areas and camera margins. Introduce an explicit screen state and caller stack in [main.gd](../scripts/main.gd). Only the active surface receives input. Keep simulation state separate from navigation. | Resizing, focus return, Escape, cancelled drags and second fingers cannot start a run, toggle a setting or submit two commands. |
| 2 · First playable slice | Replace `_draw_scoreboard`, `_draw_controls` and `_draw_direction_hint` with a compact road readout and ranked message. Preserve the existing projected cue methods. Implement basic Pause with working Sound before removing the old speaker. Update `_update_safe_area`, [Town.fit_board](../scripts/town.gd) and [SpecialTown.fit_special](../scripts/specials/special_town.gd) together. | Compare Park Avenue and a closed Harbor Drawbridge first. Confirm coverage, full queues, visible traffic entry, responsive pause, correct axis and recovery guidance. Extend across all boards. |
| 3 · Title and menus | Add title, pause, levels, settings and help in `ui/menus.gd` or typed Control scenes. Use a shared vertical layout for selection rows. Replace `sheet()`, hard-coded `menu_row(y)` and duplicate pause branches. Wire navigation to existing settings, records and shift methods. | One cold-start swipe sends one command. A 60-second idle title leaves state intact. Back preserves the caller. Check all board IDs, daily availability, sound persistence and restart semantics. |
| 4 · Shifts and results | Split `_draw_special` into world cues and readout. Share the action sheet across road and special outcomes. Source data from models and [DriveRecords](../scripts/drive_records.gd). Keep `_attempt`, `_special_attempt` and replay/advance decisions in Main. | All three shifts show meaningful resource state. Score components reconcile. Same traffic, advance, fresh retry, daily and town recovery pass through touch and desktop paths. |
| 5 · Verification | Update fixtures, [game design](GAME_DESIGN.md), [art direction](ART_DIRECTION.md), [architecture](ARCHITECTURE.md), README and [roadmap](ROADMAP.md) for approved behavior. Capture matched before/after pairs and report remaining device work. | Pass automated and rendered gates below. Report untested devices and human results separately. |

**Layout implementation.** Resolve one immutable layout per viewport, safe area, presentation mode and text scale. Consume its rectangles for both drawing and hit tests, or use actual Control bounds for menu widgets. Draw noninteractive cues with mouse filtering ignored. Keep projected drawing in `StreetHUD`. Expose semantic actions such as `resume`, `sound` and `same_seed` to tests. Do not maintain a parallel list of invisible coordinates. Cache text metrics, style boxes and icon geometry. Avoid a live blur pass or building additional scenes behind a menu.

**Input implementation.** Preserve the current 7-unit preview, 12-unit tap cancellation and 24-unit commit thresholds, projected and cardinal mapping, and one owner per contact. Give Pause press feedback on down. On release inside its target, pause only if still a tap. A drag beginning there can become a board swipe. A touch starting outside cannot trigger Pause by ending on it. Menu buttons instead own their touches through release or cancellation. Swipes on a scrollable menu never hit the game. Clear pending pointers on transitions, focus loss and resize. Preserve keyboard shortcuts and add visible focus and explicit navigation for new controls.

**Fit implementation.** Start by testing safe top + 56 and safe bottom + 52 logical units as stable in-play clearances on both road and dispatch boards. Derive actual sizes from layout. Reserve only the maximum short message, even when hidden, so warnings never cause zoom. At reference size this returns 92 vertical units to the road fit and 147 to the special fit. Width still constrains many boards. Never assume a proportional zoom increase. Sample all existing road curves and vertical spans, rotary perimeters, garages and special paths. Include pressure marks and gate timers. If a conflict remains, reposition a message or use the minimum extra stable clearance on that board. Do not crop, change the orthographic angle or adjust traffic paths. Pause keeps the existing camera. Only after the simulation is terminal may a single fit adjustment reveal a hidden cause. Reduced motion uses an immediate placement.

**Small screens.** The project uses a 390 × 844 expanding canvas. Convert native safe areas and effective point sizes into canvas coordinates. Under uniform scale, 44 points on a 320-point-wide display with 390 logical units requires at least 54 logical units. Use the actual viewport transform and density, including letterboxing. For Pages, honor the [wrapper’s](../web/index.html) CSS insets exactly once and measure the rendered target in CSS pixels. Do not count the mockup’s scaled phone frame as evidence. Use scrolling for long menus, keep Back and the primary action accessible, and remove optional gain text or shorten labels before reducing numbers. Test large totals and text enlargement with the bundled fonts. Provide full exact scores in Details even if an exceptionally long Endless total needs compact formatting.

## 6. Acceptance and measurement

### Automated and rendered gates

- At 390 × 844, ordinary road coverage ≤4%, active one-line warning ≤7%, active special including one message ≤8%, and root Pause ≤50% excluding scrim. At compact sizes prioritize legibility and controls. Flag quiet roads over 6% and specials over 10% for review. Compute the union of visible non-world control and panel bounds, excluding transparent padding. Check the worst case separately from quiet play.
- Zero fixed overlays intersect a required stop, timer, active pressure endpoint, train switch, boat slot, runway timing cue or target preview during play. No clipped wordmark, digits, button text or controls behind safe insets. No camera changes from a gain, warning, preview or Pause. No repeated success strip after teaching.
- Aim for at least 44 × 44 effective points on iPhone and 44 × 44 CSS pixels on Pages for each action. Require at least 4.5:1 contrast for normal text and important small symbols, 3:1 for large visuals, and redundant noncolor signals. Verify on snow, fog, dusk, night, brightly lit roofs, and in grayscale, with audio off and reduced motion. Test both thumbs.
- Add `tests/ui_layout_test.gd` and `tests/ui_navigation_test.gd`. Exercise 320 × 568, 320 × 693, 375 × 667, 390 × 844, 430 × 932, simulated top and bottom insets and a resized Safari viewport. Test all 21 boards, three shifts, both road modes, difficulties, six-digit scores, a three-digit goal, a locked daily and a date change while browsing. Check before/at 50% and 75%, simultaneous queues, gate close/reopen and losses.
- Update [interaction](../tests/interaction_test.gd), [special integration](../tests/special_integration_test.gd), conditions, progression and rewards fixtures that currently depend on row coordinates, two permanent buttons or automatic launch. Test real presses and swipes, including the former speaker position and boundaries. Assert the same model command stream for matched active ticks. Preserve isolated saves, opt-in logging, accessibility preferences, bests and unlocks. Compare gameplay results for the same seeds. Do not loosen assertions to accommodate hidden hit regions.
- Run the [repository verification commands](../AGENTS.md), plus the above new fixtures and existing special, level route, new routes and two-lane suites under pinned Godot 4.7.2. Exercise native rendered smoke and responsiveness, then the local Web export via `python3 tools/build_release.py --web-only` in WebKit and Chromium. Check cold load, sound unlock after swipe, mute and reload, focus loss, retries, changes of mode and return from each shift. Keep the existing 60 fps target and compare input latency with the baseline. No publication during planning.

### Human validation after implementation

Run a small counterbalanced comparison with at least six people, including new and returning players and both thumb preferences. Alternate the order of 1.21 and the proposal. Use equivalent traffic seeds and fresh teaching profiles. Ask for actions without coaching. Observe a cold start, green-axis change, full queue, closed bridge, mute/resume, same-traffic retry and one unfamiliar shift. Use a physical small iPhone and a notched device in Safari as well as native when available.

Provisional targets are five of six starting unaided within five seconds, identifying the current green and the next useful swipe within two seconds of a warning, and finding mute and returning unaided. All should be able to distinguish an overload from total gridlock after seeing the cause. Compare missed warnings, accidental pauses and dispatch mistakes with the baseline. Record individual failures and quotes. Six people are a usability check, insufficient for a retention claim. If the arrow reads like a command, try a tiny explicit “Green ↕” label. If an important signal goes unnoticed, strengthen its local marker before adding another panel.

### Evidence available now

The HTML study was exercised locally in WebKit and Chromium at 1210 × 910, 390 × 844, 320 × 568 and 430 × 932. Scene selection, available original/proposal toggles, score disclosure and the Pause → Settings → Back → Resume path were checked. Both browsers reported the same reference panel dimensions. The preview scales a 390 × 844 composition into the available window. Native adaptive layout, live gesture accuracy, device performance, contrast under all conditions and actual player comprehension remain to be validated during implementation.

## Implementation in 1.22

![Implemented title, quiet driving HUD and pause from the pinned Godot renderer](review/ui/implemented.png)

The title waits indefinitely for input, and the existing swipe recognizer commits the first move. The root Pause sheet owns the sound toggle. The same row definitions supply drawing and hit areas across the title, chapters, level details, settings, conditions, help, results and shift selector. Result controls offer a tap or swipe retry, replay, score details and frozen-scene inspection. Shift difficulty is selectable independently in the picker. The menu stack preserves the prepared title, active road or results when going back.

The implemented road header uses a 229 × 38 readout and a 36-unit Pause face at the reference size, for about 3.04% combined bounding area. The Park Avenue Pause sheet is 386 logical units high, about 45.7% of the display. Shifts can show two short lines in one compact message when dispatch instructions and resource status are both important. The Pine Pass hazard example occupies about 7% including the clock and Pause. Moving the secondary resource status to that message keeps the chamber and switches clear. Direction words replace unsupported arrow glyphs in special-level web instructions; the road phase uses vector line art. At compact sizes the menu text scales with the larger logical touch targets.

Reference native captures are in `build/release-1.22.0/screenshots/`. The 49,520-check layout fixture covers all road boards, five viewport sizes, simulated safe insets, selection/settings/result rectangles, projected queue endpoints and all shifts. The 58-check navigation fixture covers idle title, first swipe, Pause boundary, nested settings, daily date selection, special difficulty and frozen-road return, result inspection, stable camera framing and both retry actions. Both pass. The bounded page layouts fit the tested viewports without scrolling. They do not implement a system-wide text enlargement option. The result's View scene action reveals the unobstructed loss cause if the sheet covers it. Success cues use projected marks and the temporary score gain; the full score arithmetic remains in Breakdown.

Calculated opaque-surface contrast ratios are 13.45:1 for cream on ink, 11.42:1 for mint on ink, 8.92:1 for ink on yellow, 6.90:1 for secondary ink on cream and 6.59:1 for the failure heading on cream. The world-projected cues need continued human inspection under weather and lighting.

The complete 1.22 verification is recorded in [Release](RELEASE.md). All 126 policy groups, 1,260 endurance runs, the source fixtures, three rendered input smokes, native exports and both local and hosted browser navigation checks pass. The live release workflow completed successfully. The physical iPhone and human study remain open.

## Follow-up in 1.22.1

The user requested fewer menu layers and a stable overlay across tabs, with touch dismissal. One sheet now replaces the caller stack. The four primary tabs share their top edge, heading area and pinned action footer. The chapter selector fits in the header, best scores are shown within the neighborhood rows and no separate level confirmation is needed. Run includes the control reminders and the result includes the scoring breakdown. Time and weather is a preferences view in the same sheet. A tap on the town or a deliberate downward swipe dismisses the entire sheet. The downward pull follows the finger unless reduced motion is active. An upward swipe on results retains the original retry/advance action.

![Fixed overlay across Run, Levels and Settings](review/ui/menu-tabs.png)

The final source and hosted navigation fixture pass all 84 checks. Layout checks total 107,710 across five portrait sizes, all roads and shifts, and daily/result navigation. At 390 × 844 the sheet has a common top edge and footer. Browser checks compare the tab position at both standard and compact sizes and exercise tap and swipe dismissal using the exported game. See [Release](RELEASE.md).
