# Aerial Slide

Start your slide while in mid air to maintain your momentum.

![Aerial Slide](nexus/thumbnail.png)

Press Crouch in the air and V slides before touching the ground, then lands in the slide at full speed.

In the game a slide has to wait for the landing, and the landing eats the speed: 0.3 seconds after touching down V is back at sprint speed, and the slide runs on that. With this mod the slide starts in the air and runs on the speed of the jump and the air dash.

## Comparison

**Jump, air dash, double jump, then a slide.** Left without the mod: Crouch right after the landing, the slide starts at sprint speed. Right with it: Crouch in the air, V slides down to the ground and keeps the speed of the dash.

![The same jump, air dash and double jump without and with Aerial Slide](screenshots/compare.webp)

## Features

- **Slide in the air:** press Crouch after a jump, double jump or air dash, or during the dash, and V drops into the slide while still airborne. It needs slide speed and forward motion, like a slide on the ground.
- **Land in a slide:** V holds the slide all the way down, and touching the ground continues it with the speed V had in the air. No landing, no run-up.

  ![Jump, air dash, double jump, slide in the air down to the ground](screenshots/aerial-slide-unarmed.webp)

- **Shoot while sliding:** weapons stay ready during the airborne slide and the ground slide after it, so V can aim and fire.

  ![Firing through the airborne slide and the landing](screenshots/aerial-slide-shooting.webp)

- **Air dash out of the slide:** Dodge/Dash works from the airborne slide and keeps its full speed. With Crouch still held or toggled, the slide resumes when the dash ends.

- **Ground contact gives the air dash and double jump back**, as a landing does. Sliding in the air alone does not, so one dash per jump stays one dash per jump.
- **Crouch (Hold) and Crouch (Toggle)** both work.
- No game files are changed and nothing is written to your save.

## Limitations

- A fall fast enough for a hard landing does not start a slide.
- The airborne slide uses stamina like a slide on the ground.

## Requirements

- Cyberpunk 2077 **2.5 and 2.51**
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511), [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107)

## Installation

Install with Mod Organizer 2 or Vortex, or extract into the game folder. The files go to:

```
bin/x64/plugins/cyber_engine_tweaks/mods/AerialSlide/init.lua
r6/scripts/AerialSlide/AerialSlide.reds
r6/scripts/AerialSlide/AerialSlideSurface.reds
```

## Uninstallation

Remove the files above.

## Technical notes

<details>
<summary>How it works</summary>

- The game has an airborne slide state, `slideFall`, entered only by sliding off a ledge. On ground contact it hands over to `slideAfterFall`, a ground slide without an entry animation or a minimum time.
- `init.lua` adds `slideFall` to the transition lists of `fall`, `jump`, `doubleJump`, `chargeJump` and `dodgeAir`, and `dodge` (the dash) to the list of `slideFall`. The lists are read from TweakDB when the mod loads, so entries other mods added stay in place.
- `AerialSlide.reds` decides when the new transitions fire. A Crouch press in the air is kept for one second. `SlideFallDecisions.EnterCondition` lets it through when horizontal speed is at least the slide's `minSpeedToEnter`, the motion is within the slide's `enterAngleThreshold` of V's facing, the landing ahead is not a hard one, and `slideFall` would not leave again at once (fall speed, camera angle). Coming from a ground slide, the game's own rule applies unchanged.
- Every air state tells the animation that V is airborne, and the slide pose then lasts only for its entry before the falling pose takes over. On entering `slideFall` the script says grounded instead, so the slide pose holds until touchdown.
- The first person camera has its own animation layer. A jump or double jump starts its jump camera, which the game ends only with the landing event; a slide from the air never lands, so the jump camera kept playing over the slide pose and sank the camera into V's legs. On entry the script sends the landing event and the crouch value a ground slide sets, only when that jump camera is playing and V's hands are empty (with something in the hands the camera plays the held item's jump camera, which has no drop).
- The slide sound is started by the slide animation (0.33 s into its entry) and stopped by the game only when a ground slide ends. In the airborne slide the script stops it once the animation has started it, and at touchdown plays the slide sound of the surface below, looked up the way the game's audio data maps physics materials to footstep sounds. When the airborne slide ends any other way (double jump, air dash, fall), the script sends the game's stop.
- The script grants `CanWeaponShootWhileSliding` (the stat the game's own perk sets) from the airborne entry until the slide ends, so weapons stay ready. Slides started on the ground keep the game's rule. The modifier is runtime only and not saved.
- On entry the crouch toggle is set when Crouch is not held: an air dash clears it, and the ground slide ends without it.
- The dash out of `slideFall` uses the game's own check: the perk, stamina, cooldown, and not used since the last ground state. Ground contact inside `slideFall` clears that last flag and the jump counters, the way entering a ground state does.
- After a dash out of `slideFall`, the slide is entered again without a new press while Crouch is held or toggled.
- The air dash is the ground dash state (`dodge`) entered in the air, so a Crouch press during it is watched there too.
- The dash sizes its braking from the Deceleration stat it reads on entry. Coming out of a slide that stat is still halved for a moment, and the dash would brake almost twice as hard (measured: 63 instead of 36 m/s², ending at 5 instead of 15 m/s). The script sizes it again once the stat has settled.
- Tested on 2.51 with version 1.0.3. A jump and a double jump both led into an airborne slide. In a jump, air dash and double jump sequence, horizontal speed was 17.89 m/s on entering the airborne slide and 18.01 m/s on entering the ground slide.
- What the game does on its own, measured on 2.5: after a jump and air dash V lands at about 15 m/s and is down to sprint speed (7.9 m/s) 0.3 s later, so a slide started after the landing runs on sprint speed. Crouch held or toggled through a long fall slides on the landing itself. Crouch (Toggle) pressed in the air is refused when the last air state lasted under 0.5 s, which is every landing shortly after an air dash.
- `AerialSlideDebug()` in the script writes entries, refusals and speeds to the Cyber Engine Tweaks game log.

</details>

## Credits

- yamashi and the [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) team, jac3km4 for [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511).

## License

MIT, see [LICENSE](LICENSE).
