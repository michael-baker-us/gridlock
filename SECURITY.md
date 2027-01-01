# Security and privacy

## Report a vulnerability

Please keep exploit details, private logs and credentials out of public issues, discussions and pull requests.

1. Check the repository's [Security tab](https://github.com/michael-baker-us/gridlock/security). If **Report a vulnerability** is available, use it to submit a [private advisory](https://docs.github.com/en/code-security/security-advisories/guidance-on-reporting-and-writing-information-about-vulnerabilities/privately-reporting-a-security-vulnerability).
2. If the option is unavailable, open a public issue asking only for a private reporting channel. Wait for the maintainer to arrange one before sharing details. This repository does not list a separate security email.
3. In private, include the affected commit or build, device and platform, likely impact and a minimal reproduction using test data. Redact paths, identifiers, keys and personal details.

Use the ordinary issue template for gameplay bugs. If a secret was exposed, revoke or rotate it with its provider. Deleting the latest copy does not remove earlier copies.

## Privacy and local data

Gridlock has no account system, advertising SDK, analytics backend or cloud save service.

| Activity | Data and destination |
| --- | --- |
| Ordinary play | `user://gridlock.cfg` stores preferences, selected boards, progress, records, challenges and local replay data. Recovery uses a `.bak` and may retain timestamped `.damaged-*` files. Treat these as private, readable files. |
| Browser play | The browser fetches static files. [GitHub Pages logs visitor IPs](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages). Godot uses [IndexedDB](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html) for local storage. Private browsing or blocked storage can prevent persistence. The browser's reduced-motion preference seeds the initial setting. |
| Live time and weather | Off by default. When enabled, browsing or playing World Tour can send the selected destination coordinates to [Open-Meteo](https://open-meteo.com/en/terms) over HTTPS. The provider receives ordinary network metadata such as IP address. Gridlock requests weather code, daylight, sunrise, sunset and local time zone. It sends no GPS location, profile, seed or score. Samples are held in memory for up to 15 minutes of reuse. Disable **Live** in **Time & weather** to stop lookups. |
| Save PNG | A player action downloads a score card in the browser or writes to Downloads or Documents on native platforms. The game does not publish it. |
| Optional testing | `--playtest=global` writes timestamped local JSONL under `user://playtests/` with seeds, settings, gestures, ticks, outcomes and timings. Stress tests write local JSON with device and performance details and may print paths. Both use separate saves. See [playtesting](docs/PLAYTEST.md). |

Gameplay uses touch or desktop input, audio output and optional vibration. It does not request camera, microphone, contacts, photo library or GPS access. Browser audio may require a user gesture. The pinned iPhone export declares file timestamps, system boot time and disk space in its privacy manifest. Both native manifests declare tracking disabled and no collected data types. The iOS template emits empty camera, microphone and photo usage strings. Review the generated manifests, permission strings and the optional weather service together before store submission.

To clear local progress, close the game first. Use the Godot editor's **Open User Data Folder** for a development run, or clear site data for the game's origin in your browser. Back up desired records before removing the profile and its backups. Clearing an origin may affect other apps on that host. Remove exported cards or test reports separately.

## Development safeguards

No application secret or `.env` file is needed. Avoid untrusted save files, command-line paths or export templates. Use local signing settings and keep provisioning profiles and signing keys outside version control. Serve test builds on loopback. Only publish the static web export, never your working directory, native build directory or test logs.
