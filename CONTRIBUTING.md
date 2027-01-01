# Contributing to Gridlock

Start with [development and tests](docs/DEVELOPMENT.md) and the [architecture](docs/ARCHITECTURE.md). For a gameplay change, read the relevant [game design](docs/GAME_DESIGN.md) and [traffic rules](docs/TRAFFIC_SIMULATION.md) first.

## Report a problem

For a gameplay bug, include the city or Bonus road, traffic difficulty, control mode, Queue Overload setting, swipe sequence and seed if known. Describe the expected and observed result. Include browser, device, orientation and app version when relevant. A cropped screenshot is often more useful than a complete log. Use the [security instructions](SECURITY.md) for sensitive reports.

## Make a change

1. Start a branch from `main`. Keep changes focused and preserve unrelated work. Use the pinned editor to avoid rewriting import metadata.
2. Follow [repository conventions](AGENTS.md). Keep stable board IDs and saved records compatible. Changes to simulation, scoring or saves should explain the effect on retries and existing profiles.
3. Add a regression fixture where practical. Run the relevant [checks](docs/DEVELOPMENT.md#testing). For visible changes include a portrait screenshot or recording, and identify the renderer and device or simulation used.
4. Update affected docs. For new materials, identify their source, license and redistribution terms in [third-party notices](THIRD_PARTY_NOTICES.md) and update [notice validation](tools/notices.py). Only submit material you have permission to distribute under the stated terms.
5. Review `git diff --check` and `git status --short`. Keep generated builds, credentials and personal data out of commits.

Use a short imperative subject such as “Keep the bridge open until the last van clears”. In the pull request, explain the player impact and why the change works, link the issue if one exists, list commands and results, and identify any untested cases. A push to `main` can deploy the public site. See [release instructions](docs/RELEASE.md) before merging.

Please follow the [code of conduct](CODE_OF_CONDUCT.md).
