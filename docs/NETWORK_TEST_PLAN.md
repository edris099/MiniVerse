# LAN multiplayer test plan

Run these checks in a Godot 4.8 debug build on at least two physical devices.

## Setup

- Put all devices on the same private Wi-Fi network.
- Disable guest-network/client-isolation mode.
- Allow the game through the host firewall for private networks.
- Confirm that the host device exposes its local IPv4 address in the lobby.

## Host checks

- [ ] Create a King & Doz room.
- [ ] Confirm a six-digit room code is displayed.
- [ ] Confirm the host appears in the roster and is marked as host.
- [ ] Create a Fruit Game room and confirm the selected game is preserved.
- [ ] Attempt to create a second host session on the same device; confirm a clear port-conflict error appears.

## Join checks

- [ ] Join by six-digit code using automatic LAN discovery.
- [ ] Join by code plus manual host IPv4 address.
- [ ] Try an incorrect code against a valid host IP; the join must be rejected.
- [ ] Try Persian digits and Arabic-Indic digits in the code field.
- [ ] Try an unknown code; the UI must display a useful timeout message.
- [ ] Confirm each valid player appears exactly once in the roster.

## Authority and lifecycle checks

- [ ] A non-host client cannot start the game.
- [ ] The host can start the selected game.
- [ ] All connected clients receive the same game-start event.
- [ ] When a client leaves, the host roster removes that player.
- [ ] When the host leaves, all clients receive a disconnect state.
- [ ] Repeated create/join/leave cycles do not leave stale peers or duplicate roster entries.

## Android-specific checks

- [ ] Enable the Android INTERNET permission in the export preset.
- [ ] Enable CHANGE_WIFI_MULTICAST_STATE if the target device requires it for broadcast reception.
- [ ] Test discovery on at least two Android models and multiple Wi-Fi routers.
- [ ] Test manual IP entry when broadcast discovery is blocked.
- [ ] Verify portrait layout, touch targets, audio playback, and background audio behavior.

## Known expected constraints

- UDP discovery may be blocked by guest Wi-Fi or router client isolation.
- Android broadcast reception can require additional permission.
- The prototype currently has no internet relay or cloud matchmaking.
- The game screens are placeholders until their rules are implemented.
