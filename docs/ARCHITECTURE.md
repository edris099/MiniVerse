# Architecture

## Runtime layers

1. Presentation — scenes/main.tscn and scripts/main.gd. Builds the menu, room-choice, join, lobby, and temporary game screens.
2. Session transport — scripts/autoload/network_manager.gd. Owns room discovery, ENet host/client lifecycle, roster replication, and host start authority.
3. Game rules — planned as separate game-specific controllers and state models. The UI should not calculate scores or decide hidden roles.

## Room lifecycle

- Host selects a game and creates an ENet server on UDP 9010.
- Host advertises a six-digit room code via UDP broadcast on port 9011.
- Joining peers listen for a matching code, then connect to the advertised host address.
- Clients register their display name and room code with the server.
- The server validates the room code and publishes the member roster.
- Only the host can broadcast the game-start event.
- The selected game identifier is sent to joining peers with initial room state.

## Trust boundaries

- The host is authoritative for roster and match start.
- Future game logic must also make the host authoritative for role assignment, round progression, and scoring.
- Never accept client-side score totals as authoritative.
- Room codes are discovery conveniences, not authentication secrets. Add session tokens and stronger admission controls before exposing this architecture beyond a trusted LAN.

## Reliability work still required

- Handle port conflicts, socket bind errors, reconnects, and discovery timeout more comprehensively.
- Test broadcast on Android/iOS, Windows, and routers with client isolation.
- Consider a relay or dedicated backend for internet play.
- Add a protocol compatibility policy before shipping updates.
- Add server-side validation for duplicate names and game-state transitions.
- The current ENet remote-client ceiling is configured to 4,095; practical room size must be stress-tested on the target host hardware.
