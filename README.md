# MiniVerse

A portrait-first local multiplayer party-game project built with Godot 4.8.

Current stage: project foundation and LAN lobby prototype. The room flow is implemented as a first pass; game-specific rule engines and real-device multiplayer validation are not complete.

## Current experience

- Main menu: King & Doz, Fruit Game, and Exit.
- Each game opens exactly two room choices: Create Room or Join Room.
- Six-digit room code.
- UDP LAN room discovery and ENet session transport.
- Host/player roles, member list, and host-only start action.
- Optional manual host IP when broadcast discovery is blocked.
- Portrait-first UI, Persian right-to-left labels, a dark visual theme, and a subtle animated starfield.
- The logical portrait viewport and editor window override both use 432×768, preventing unintended 30% UI scaling.
- Bundled Vazirmatn Persian font (SIL Open Font License).
- 4x 2D MSAA and debanding for cleaner UI rendering.
- Procedurally generated ambient music and UI click audio; no external audio files are needed for the prototype.
- Android export preset with internet and Wi-Fi multicast permissions.

## Requirements

- Godot 4.8.
- Two or more devices on the same local Wi-Fi network for multiplayer testing.

## Run

1. Clone or download this repository.
2. Open the repository folder in Godot.
3. Import the project and run scenes/main.tscn.
4. For Android, select the included Android export preset. Configure Android SDK/export templates in Godot before exporting.

## Network notes

- ENet session traffic uses UDP port 9010.
- Room discovery uses UDP broadcast/listening on port 9011.
- Allow Godot through the host device firewall for private networks.
- For Android exports, enable the INTERNET permission. Some devices may also require CHANGE_WIFI_MULTICAST_STATE for UDP broadcast reception.
- Wi-Fi guest networks and access-point/client isolation can prevent device-to-device traffic.
- If discovery is blocked, enter the host's local IPv4 address in the join screen.
- ENet is configured for its documented maximum of 4,095 remote clients per host. This is a protocol ceiling, not a performance promise; realistic capacity depends heavily on the host device, Wi-Fi quality, and game traffic.

## Project structure

- assets/ — vector application icon and future art/audio resources.
- docs/ — architecture notes and staged roadmap.
- scenes/ — Godot scenes.
- scripts/main.gd — menu, join flow, lobby, and temporary game screens.
- scripts/autoload/network_manager.gd — room discovery and multiplayer session lifecycle.

## Continuous integration

GitHub Actions runs Godot 4.8 headless import, startup, UI-page/style regression, and local ENet host/start smoke tests on pushes and pull requests to `main`.

## Current limitations

- Game screens are placeholders. King & Doz role assignment/scoring and Fruit Game rules still need implementation.
- LAN discovery and connection must be tested on real Android devices and Windows firewall configurations.
- Production music and sound design still need a final pass. Current ambient music and click sound are generated procedurally.
- No internet matchmaking, accounts, cloud relay, moderation, or persistence is included.
- The included Android preset is a starting point, not a signed store-release configuration; create and protect your own release keystore.
- The project has not yet been opened and run in the Godot editor in this environment.

## Development principles

- Keep networking authoritative: clients request; host validates and broadcasts.
- Keep UI, session transport, and game rules in separate modules.
- Never trust client-submitted scores or role outcomes.
- Preserve the portrait-first layout and Persian right-to-left text.
