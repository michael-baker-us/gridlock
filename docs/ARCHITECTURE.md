# Architecture

The slice uses TypeScript, Three.js, Vite, Vitest and HTML/CSS. Three.js renders the toy town with WebGL 2. It supplies picking coordinates through screen projection. DOM controls handle keyboard focus and accessible labels. Web Audio creates the scoring cues. Local storage holds sound and reduced-motion preferences and a best score per control mode.

| File | Responsibility |
| --- | --- |
| `src/board.ts` | Directed routes, signal IDs, avenue order and world positions |
| `src/simulation.ts` | Fixed ticks, deterministic demand, motion, clearance, reservations, wave plans, scoring and pressure |
| `src/main.ts` | Command queue, input, timing, pause, results and DOM indicators |
| `src/view.ts` | Orthographic camera, static scenery, vehicle poses and world-to-screen coordinates |
| `src/audio.ts` | Short cue synthesis and user-gesture audio activation |

Only commands reach the simulation from the app. Each tick exposes state and cues to the view and sound. Pointer input projects short flicks onto the visible avenue directions. The renderer interpolates between previous and current vehicle positions. A catch-up cap of five ticks bounds frame work. Losing visibility or a stall longer than 600 ms pauses the run. Pause and resize cancel incomplete gestures.

The static town is batched by material. Car meshes share geometry and materials and are created only for active trips. Device pixel ratio is capped at 1.6. Profile frame pacing on named hardware before adding a worker or moving cars to instanced rendering.

The production build uses relative asset paths for GitHub Pages project sites. Run type checks and tests before publishing a versioned static artifact. The future browser release needs actual desktop and mobile checks, a verified Pages path and a rollback procedure. Evaluate a desktop wrapper and controller-first input after browser play is established.

The design review also considered Babylon.js for built-in scene tooling, Godot for native-first authoring and Phaser for 2D. This board fits a small visual layer around a standalone simulation. Keep that boundary if the renderer changes.
