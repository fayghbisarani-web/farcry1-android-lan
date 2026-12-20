# Verdant Frontier — Android LAN FPS (v0.1 prototype)

An independent, original jungle arena. Repository name retained from the owner's initial setup. No Far Cry source, characters, art, maps, music, or other proprietary content are included.

## Open on a computer
1. Install Godot 4.8 (standard edition).
2. Open `project.godot` in Godot and press F5 to run the project.
3. Select **Offline training**, **Host LAN match**, or **Join LAN match**.
4. Mouse to look, WASD to move, left mouse to shoot, Space to jump, R to reload, Escape to return. Use `-- --touch` after launching from the command line to show touch HUD for testing.

## Android debug APK (not built yet)
Install matching Godot Android export templates, a supported Java JDK and Android SDK, then configure the SDK/JDK paths in Editor Settings > Export > Android. Use Project > Export > Android > Export Project > debug APK. Or, once configured:

```bash
mkdir -p build
godot --headless --path . --export-debug Android build/VerdantFrontier-debug.apk
```

The preset enables Android network access; the INTERNET permission is required for local sockets even when no internet connection is used. Keep future releases signed with the same securely stored key and increment package version/code. No signing credentials belong in the repository.

## Offline LAN
- One player hosts, up to 7 other devices join their Wi-Fi router or phone hotspot.
- Select a mode on the host: individual free-for-all, pairs (up to 4 teams of 2), or squads (up to 2 teams of 4).
- Join by manually entering the host's local IP. UDP 27888 must be reachable between devices; client isolation/hotspot model restrictions can prevent connectivity. Automatic discovery is not implemented.
- Host runs simulation, collision, ammunition, hit detection, score and respawns; clients send input and receive snapshots.
- Exit by QUIT (or Escape). If the host exits, the match ends. This version has no host migration.
- Same app/protocol version on all phones. A host should only use a trusted local network.

## Testing
```bash
godot --headless --path . --script tests/smoke.gd -- offline
bash tests/run_lan.sh
```
The LAN script runs one host and seven local clients on loopback, not eight physical phones. Device connectivity, latency, touch responsiveness, GPU performance and APK installation need further validation.

## Prototype scope
- Procedurally generated low-poly original map: Green Refuge; no imported assets.
- Single fictional rifle, ammo/reload, health, scoring, respawn, stationary training targets.
- Touch joystick, aim drag, fire, jump and reload; desktop controls.
- No campaign, custom character meshes, animation, audio, polished gun art, matchmaking lobby, level selection, or production-ready anti-cheat yet.
- Map data lives in `maps/green_refuge.json`; `scripts/arena.gd` generates scenery and spawn points. The next map can use the same schema; a map catalog + host map selection and protocol map version checking are planned before multiple maps ship.

## Roadmap
1. Test debug APK on target Android devices (including arm64), hotspot, 8 concurrent players.
2. Add versioned lobby, map catalog, team selection, scoreboard, round start/end.
3. Improve interpolation, touch ergonomics, art, sound and profiling.
4. Design an original story/campaign and original additional environments and equipment.
5. Produce signed updates and validate map/version compatibility.
