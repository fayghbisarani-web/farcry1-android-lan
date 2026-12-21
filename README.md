# Verdant Frontier — Android LAN FPS (v0.8.0)

An independent, original jungle arena. Repository name retained from the owner's initial setup. No Far Cry source, characters, art, maps, music, or other proprietary content are included.

## Zagros Falcon
Install 0.8.0 on every device. Network protocol 8 requires matching peers.

- Your default name is `LAYEQ_8888`. In «تغییر کاراکتر» you can edit it (up to 16 characters), choose one of eight scouts, change the headgear and adjust hat and clothing colors separately. Drag the portrait model to turn it. Tap «نمای سلاح» to inspect equipment or «ذخیره و بازگشت» to save. Names and armbands mark players in a match.
- The movement area occupies the lower left corner. Drag elsewhere away from buttons to rotate the camera. A short red glow along one edge shows where a hit came from relative to your view. Top means ahead, bottom means behind.
- Guards strafe during bursts and follow the last known position. Their weapons kick back when they fire. Other players see this effect in LAN too.
- Tap the jumping figure to jump. Hold it for 0.32 seconds to crouch or stand. Crouching lowers the camera and hitbox and slows movement. Walk up the yellow-railed stairs to use either tower on each map.
- Green Refuge has jungle ruins and stone arches. Tidal Watch has container lanes, loading cranes and two piers.
- When shot down, a character falls, stays grounded for one second, then fades. The victim's view drops until respawn. The host chooses among six return positions, excludes the previous choice and favors sites away from nearby opponents and their sightlines.
- Guests immediately simulate their own movement, then reconcile with host updates. Each snapshot uses 45 bytes per player before network overhead. Remote movement extrapolates for up to 55 ms. Combat and scores remain host-controlled.

## Signal Run
Choose «شروع بازی» and «مأموریت انفرادی» for the offline mission on Relay Cay. Tap the sight to tag visible guards for 8 seconds, scout the upper deck to the west or the beach to the east, then stay within 2.8 m of the radio for 1.4 seconds. Follow the new marker to the orange flags and hold there to finish. Kills are optional. Breaking line of sight allows health recovery. This mission is solo only. The new island also works as a competitive LAN map.

## Play on a computer
1. Install Godot 4.8 (standard edition).
2. Open `project.godot` and press F5.
3. Use «تغییر کاراکتر» to try and save an outfit. Drag the 3D preview to turn it. Choose «شروع بازی» for the mission or a training map, or «مولتی‌پلیر» for **Host** and **Client**.
4. Mouse to look, WASD to move, left mouse to shoot, right mouse to zoom, Space to jump, C to crouch or stand, R to reload, Q to cycle weapons, Escape to return. Use `-- --touch` after launching from the command line to show touch HUD for testing.

## Field Armory
Target practice unlocks all five weapons immediately. Signal Run and LAN matches start with the M4A1 (24), Glock 17 (12) and Karambit. Walk within 1.67 m of a blue AWM (6) or amber M249 (60) case to equip it. The knife does 55 damage within 2.05 game meters and is blocked by cover. The fire button becomes a knife and the sight and reload buttons are hidden while it is equipped. Each map has six supply points. Every player has their own pickups and keeps unlocked weapons on respawn. Switching cancels an unfinished reload and preserves rounds in the other magazines.

The right-side icons are a sight (zoom), streaking round (fire), jumping figure, magazine with a circular arrow (reload), and two opposite arrows (cycle). One tap on the sight enables tracking, a second returns to normal. Hold and drag fire to track a moving target. The lower strip shows the active weapon, current ammunition, capacity and unlocked slots. Running out while holding fire triggers an automatic reload.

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
- Turn on the hotspot first. On that phone select Host, choose a map and team size, then tap «ساخت مسابقه». On the other devices join the hotspot, then select Client. A UDP discovery request on port 27889 looks for an open game and the client joins the responding host on UDP 27888. If discovery is filtered, enter the host's local IPv4 address manually. Keep all devices on the same build and network. Network isolation may prevent both connection methods.
- Host runs simulation, collision, ammunition, hit detection, score and respawns; clients send input and receive snapshots.
- Host chooses map; clients automatically load the selected map and compare its content digest. Protocol version prevents mismatched network builds.
- Exit by QUIT (or Escape). If the host exits, the match ends. This version has no host migration.
- Same app/protocol version on all phones. A host should only use a trusted local network.

## Testing
```bash
godot --headless --path . --script tests/smoke.gd -- offline
godot --headless --path . --fixed-fps 60 --script tests/operation.gd
godot --headless --path . --fixed-fps 60 --script tests/gear.gd
godot --headless --path . --fixed-fps 60 --script tests/front.gd
godot --headless --path . --fixed-fps 60 --script tests/field.gd
godot --headless --path . --fixed-fps 60 --script tests/scouts.gd
bash tests/run_discovery.sh
MODE=0 MAP=green_refuge PORT=27901 bash tests/run_lan.sh
MODE=1 MAP=tidal_watch PORT=27902 bash tests/run_lan.sh
MODE=2 MAP=relay_cay PORT=27903 bash tests/run_lan.sh
```
Each LAN test runs one host and seven local clients on loopback; the checks cover roster, team assignment, map matching, movement replication, switching to the pistol, ammo replication and graceful disconnect. This is not a test of eight physical phones. Device connectivity, latency, touch responsiveness, GPU performance and APK installation need further validation. Follow the [Persian device test checklist](docs/DEVICE_TEST_FA.md).

The discovery test uses two processes on a single machine and checks name, clothing, knife selection and water deaths. For offline sandboxes with only loopback, use `bash tests/run_discovery.sh --loopback`. Mobile radios and device policies need device-level testing.

## Presentation and gameplay
- The original menu image provided for this project is the live home screen. Map and outfit selections are separate from team assignment. Outfit data is saved on the local device and a numeric selection is carried in the LAN handshake.
- Ocean entry in Relay Cay or Tidal Watch causes a host-authoritative death once submerged and a three-second respawn. Shooting raises the view and targeting direction temporarily, with a different recovery impulse per weapon.
- The four material tiles come from an original generated texture atlas. The bundled Noto Sans Arabic Bold typeface is distributed under the SIL OFL in `interface/OFL.txt`.

## Map updates
The map catalog is in `scripts/catalog.gd`; data is in `maps/*.json`. To add a map, provide unique ID/name, description, seed, extent, trees, biome and exactly eight spawn points, add its ID to the catalog, set six return sites in `scripts/respawns.gd`, define supply locations in `scripts/armory.gd`, implement the level layout and build a new package. Preserve existing map IDs. Increase the protocol for network-incompatible changes and package version/code for APK updates; every device must use the same compatible build. No remote download of maps is implemented.

## Scope and next milestones
- Three original procedural low-poly environments with outposts, tree canopies, palm foliage, containers and coastal scenery.
- Four stylized firearms and a curved knife with separate first-person and shared third-person models, animated equipment, team-color accents, recoil/muzzle light, ammo/reload, health, scoring, respawn and stationary training targets.
- Touch joystick, aim zoom, drag-to-track fire, jump, switch and reload; desktop controls.
- Still needed: verify installation on physical devices, physical hotspot test and GPU profiling; refine animation, sound, visuals, round/scoreboard and a full original campaign. Graphics remain prototype-grade.
