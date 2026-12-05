# Aerial Slide

Start your slide while in mid air to maintain your momentum.

![Aerial Slide](nexus/thumbnail.png)

Press Crouch in the air and V slides before touching the ground, then lands in a slide at full speed. In the game a slide can only start on the ground, and a landing first drops V into a run. With an air dash or a double jump behind it, that landing throws the speed away. With this mod the slide starts in the air and the landing is part of it.

## Features

- **Slide in the air:** press Crouch after a jump, double jump or air dash and V drops into the slide while still airborne. It needs slide speed and forward motion, like a slide on the ground.
- **Land in a slide:** touching the ground continues the slide with the speed V had in the air. No landing, no run-up.
- **Air dash out of the slide:** Dodge/Dash works from the airborne slide. With Crouch still held or toggled, the slide resumes when the dash ends.
- **Ground contact gives the air dash and double jump back**, as a landing does. Sliding in the air alone does not, so one dash per jump stays one dash per jump.
- **Crouch (Hold) and Crouch (Toggle)** both work.
- No game files are changed and nothing is written to your save.

## Limitations

- A fall fast enough for a hard landing does not start a slide.
- The airborne slide uses stamina like a slide on the ground.

## Requirements

- Cyberpunk 2077 **2.5**
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511), [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107)

## Installation

Install with Mod Organizer 2 or Vortex, or extract into the game folder. The files go to:

```
bin/x64/plugins/cyber_engine_tweaks/mods/AerialSlide/init.lua
r6/scripts/AerialSlide/AerialSlide.reds
```

## Uninstallation

Remove the files above.

## Technical notes

<details>
<summary>How it works</summary>

- The game has an airborne slide state, `slideFall`, entered only by sliding off a ledge. On ground contact it hands over to `slideAfterFall`, a ground slide without an entry animation or a minimum time.
- `init.lua` adds `slideFall` to the transition lists of `fall`, `jump`, `doubleJump`, `chargeJump` and `dodgeAir`, and `dodge` (the dash) to the list of `slideFall`. The lists are read from TweakDB when the mod loads, so entries other mods added stay in place.
- `AerialSlide.reds` decides when the new transitions fire. A Crouch press in the air is kept for one second. `SlideFallDecisions.EnterCondition` lets it through when horizontal speed is at least the slide's `minSpeedToEnter`, the motion is within the slide's `enterAngleThreshold` of V's facing, the landing ahead is not a hard one, and `slideFall` would not leave again at once (fall speed, camera angle). Coming from a ground slide, the game's own rule applies unchanged.
- On entry the crouch toggle is set when Crouch is not held: an air dash clears it, and the ground slide ends without it.
- The dash out of `slideFall` uses the game's own check: the perk, stamina, cooldown, and not used since the last ground state. Ground contact inside `slideFall` clears that last flag and the jump counters, the way entering a ground state does.
- After a dash out of `slideFall`, the slide is entered again without a new press while Crouch is held or toggled.
- `AerialSlideDebug()` in the script writes entries, refusals and speeds to the Cyber Engine Tweaks game log.

</details>

## Credits

- yamashi and the [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) team, jac3km4 for [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511).

## License

MIT, see [LICENSE](LICENSE).
