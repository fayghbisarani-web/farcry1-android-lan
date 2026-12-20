# Verdant Frontier — Android LAN FPS (v0.2.1)

An independent, original jungle arena. Repository name retained from the owner's initial setup. No Far Cry source, characters, art, maps, music, or other proprietary content are included.

## Play on a computer
1. Install Godot 4.8 (standard edition).
2. Open `project.godot` and press F5.
3. Pick **Green Refuge** (inland forest) or **Tidal Watch** (coast), then choose **Offline training**, **Host LAN match**, or **Join LAN match**.
4. Mouse to look, WASD to move, left mouse to shoot, Space to jump, R to reload, Escape to return. Use `-- --touch` after launching from the command line to show touch HUD for testing.

## Android debug APK
The automated build uses the official Godot 4.8 binaries and template SHA-256 digests, JDK 17, Android SDK 36, and build tools 36.1.0. See `tooling/build_android.sh`. Once the workflow is running and successful, download the **VerdantFrontier-Android-debug** artifact from GitHub Actions and extract the APK. The temporary debug signing key is not a production key. Different CI runs may produce differently signed APKs; uninstall the old debug APK before replacing it if necessary (its local data is deleted).

For manual build, install matching Godot templates, a supported Java JDK and Android SDK, then configure the SDK/JDK paths in Editor Settings > Export > Android. Use Project > Export > Android > Export Project > debug APK, or run:

```bash
mkdir -p build
godot --headless --path . --export-debug Android build/VerdantFrontier-debug.apk
```

The preset declares network permissions needed for local sockets even when internet is unavailable. Future release updates require the same securely stored signing key, same package identifier and incremented package version/code. No signing credentials belong in the repository.

## Offline LAN
- One player hosts, up to 7 other devices join their Wi-Fi router or phone hotspot.
- Choose individual free-for-all, pairs (up to 4 teams of 2), or squads (up to 2 teams of 4).
- Join by manually entering the host's local IP. UDP 27888 must be reachable between devices; client isolation/hotspot model restrictions can prevent connectivity. Automatic discovery is not implemented.
- Host runs simulation, collision, ammunition, hit detection, score and respawns; clients send input and receive snapshots.
- Host chooses map; clients automatically load the selected map and compare its content digest. Protocol version prevents mismatched network builds.
- Exit by QUIT (or Escape). If the host exits, the match ends. This version has no host migration.
- Same app/protocol version on all phones. A host should only use a trusted local network.

## Testing
```bash
godot --headless --path . --script tests/smoke.gd -- offline
MODE=0 MAP=green_refuge PORT=27901 bash tests/run_lan.sh
MODE=1 MAP=tidal_watch PORT=27902 bash tests/run_lan.sh
MODE=2 MAP=tidal_watch PORT=27903 bash tests/run_lan.sh
```
All four tests passed on the development machine. Each LAN test runs one host and seven local clients on loopback; the checks cover roster, team assignment, map matching, movement replication and graceful disconnect. This is not a test of eight physical phones. Device connectivity, latency, touch responsiveness, GPU performance and APK installation need further validation. Follow the [Persian device test checklist](docs/DEVICE_TEST_FA.md).

## Map updates
The map catalog is in `scripts/catalog.gd`; data is in `maps/*.json`. To add a map, provide unique ID/name, description, seed, extent, trees, biome and exactly eight spawn points, add its ID to the catalog, and build a new package. Preserve existing map IDs. Increase the protocol for network-incompatible changes and package version/code for APK updates; every device must use the same compatible build. No remote download of maps is implemented.

## Scope and next milestones
- Two original procedural low-poly environments with outposts, tree canopies, palm foliage, containers and coastal scenery.
- One fictional rifle with detailed stylized first-person and equipped third-person models, simple character outfits, team-color accents, recoil/muzzle light, ammo/reload, health, scoring, respawn and stationary training targets.
- Touch joystick, aim drag, fire, jump and reload; desktop controls.
- Still needed: verify real APK build/install, physical hotspot test and GPU profiling; refine animation, sound, visuals, round/scoreboard and a full original campaign. Graphics remain prototype-grade.
