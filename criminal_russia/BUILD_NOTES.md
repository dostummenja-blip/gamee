# Build Notes — read this before you open the project

This is a **prototype scaffold**, not a finished game. Below is an
honest list of what's real and working vs. what's stubbed out,
because pretending otherwise would just cost you time later when
something doesn't do what a polished game would.

## What's real and should work as-is

- **Movement + jump + triple-tap-run**: `scripts/player.gd` is your
  original script, unmodified except for the punch addition below.
  Camera-relative movement, gravity, jump, and the triple-tap-space
  run trigger are all implemented and match what you wrote.
- **Animation blend tree**: `scenes/player.tscn`'s `AnimationTree`
  correctly wires a `BlendSpace1D` (idle→walk→run by speed) plus
  jump and punch `OneShot` interrupts, using the exact parameter
  paths `player.gd` already writes to. I traced the `.tscn` file
  format's resource-declaration-ordering rule carefully after
  catching two ordering bugs in my own first drafts (see "Mistakes
  I caught" below) — every scene file has been re-checked and
  passes a structural ordering validator.
- **Touch controls**: A left-side virtual joystick (analog, not
  just 4-direction digital) and right-side jump/run/punch buttons,
  driving the *same* input actions the keyboard uses. `player.gd`
  needed zero changes to support touch.
- **Character model + animations**: I was wrong in my first message
  in this conversation when I said no model was uploaded — I
  hadn't yet actually inspected the FBX binary contents when I said
  that. All 5 of your FBX files each bundle Mixamo's "Beta_Surface"
  base mesh + a `mixamorig:`-prefixed skeleton, baked together with
  that file's specific animation. I extracted the mesh+skeleton
  from `Walking.fbx` as the base character and treat the other four
  as animation-only sources.
- **HUD**: money counter + wanted-star display, built from plain
  shapes/colors (not copied from either reference image — SA-MP's
  assets are Rockstar's copyrighted 2004 game assets and the other
  screenshot's specific icons/fonts/branding aren't reproduced
  either; only the general genre convention of "stat bars up top"
  is used, which isn't anyone's IP).

## What's stubbed, not real yet

- **No world beyond a flat test block.** `world_test_block.tscn` is
  a slab of ground and one ramp, purely to verify movement/jump
  work. There is no city, no Russia-themed environment, no
  buildings. Building an actual open-world city is a substantial
  separate project.
- **No vehicles.** The camera/movement system is set up
  "GTA-style" per your original script's own comment, but there's
  no car to drive, no vehicle physics, nothing from either
  reference screenshot's vehicle systems.
- **No crime/police/wanted-level gameplay.** `game_state.gd` has a
  `wanted_level` variable and signal wired to the HUD stars, but
  nothing in the game currently *calls* `increase_wanted()` — no
  police AI, no crime detection, no consequences. It's plumbing
  with nothing plugged into it yet.
- **No idle animation.** None of your 5 FBX files is a dedicated
  idle/breathing loop. `Walking` is currently reused as the idle
  pose in the blend tree (position 0.0 in the `BlendSpace1D`). It
  works, but a standing character subtly walking-in-place at rest
  will look slightly off. Swap in a real Idle.fbx from Mixamo
  (search "Idle" in their library) and update the
  `AnimNode_idle` sub-resource in `player.tscn` when you have one.
- **Climb animation exists but isn't wired to gameplay.**
  `Freehang_Climb.fbx` is imported and has an `AnimationNodeAnimation`
  sub-resource ready in the blend tree, but nothing triggers it —
  no ledge detection, no climb-state physics. That's a real system
  to build, not a config toggle.
- **Touch buttons have no visible art.** `touch_controls.tscn`'s
  three `TouchScreenButton` nodes work (tapping them fires input)
  but have no `texture_normal` assigned, so on a real device
  they'll be invisible tap zones rather than visible buttons. Add
  sprite textures in the Inspector once you have button art.

## Known-unverified areas (I could not test these)

I do not have a Godot binary or network access in this environment,
so nothing here has been opened in the actual Godot editor or run
on a real device. Everything above reflects careful reading of
Godot's documented file formats and CLI behavior, not execution.
The specific things most likely to need a fix on first open:

1. **Animation clip internal names.** I assumed Mixamo's FBX export
   uses the internal animation-stack name `mixamo_com` for the
   baked take (true for most Mixamo exports historically), used in
   the `.import` files' `_subresources` block. If Godot's import
   dock shows a different internal name for your files, the fix is
   a one-line edit in each `.fbx.import` file's `_subresources`
   section — not a rebuild.
2. **`merge_animations.gd`'s save behavior.** The script merges the
   4 separate animation clips into one shared `AnimationPlayer` in
   memory, but Godot tool-script changes persisting back to disk
   reliably (especially under `--headless` in CI, per the GitHub
   Actions workflow) is the single most likely rough edge. If
   animations don't show up after running it, open `player.tscn` in
   the editor directly, select `CharacterModel/AnimationPlayer`,
   and use the Animation panel's "Load Animation" to manually add
   each of the 4 clips as a fallback — slower, but guaranteed to
   work since it's the editor's own standard workflow.
3. **The GitHub Actions build workflow.** I wrote
   `.github/workflows/build-android.yml` against Godot's documented
   headless-export CLI process, but have not run it. Godot Android
   CI exports are genuinely failure-prone even for experienced
   teams (SDK license acceptance, template-version mismatches,
   keystore setup). Expect to possibly need a log-read-and-adjust
   pass on the first Actions run — that's normal for this kind of
   pipeline, not a sign the file is fundamentally wrong.

## Mistakes I caught while building this (kept here, not hidden)

- I incorrectly told you no character model was uploaded before
  I'd actually inspected the FBX binary structure. Once I properly
  parsed the files, all 5 turned out to contain a full mesh+rig.
  I've corrected that above and used the real model throughout.
- My first draft of `player.tscn` and `main.tscn` both declared
  `SubResource`/`ExtResource` references before the resources
  they pointed to were declared — a real `.tscn` format violation
  that would have failed to open in Godot. Both were rewritten
  with correct bottom-up ordering, and I wrote a validator script
  and re-checked every scene file in the project against it before
  finishing.
- My first draft of `touch_controls.gd` had a dead-code bug in the
  joystick's active-direction tracking (`_release_if_active` was
  unconditionally clearing the tracking dict regardless of which
  branch ran, making the "already active" check permanently
  false). It didn't break functionality — `action_press`/
  `action_release` are safe to call redundantly in Godot — but it
  was tracking nothing, which would mislead anyone reading the
  code later. Fixed so the dictionary actually reflects state.

## Next steps, roughly in the order I'd tackle them

1. Open the project in Godot 4.3, let it import, open `player.tscn`
   and confirm the character appears correctly (T-pose skeleton
   with the Beta_Surface mesh visible).
2. Run `scripts/tools/merge_animations.gd` (File → Run in the
   editor with that script open), then manually verify in
   `player.tscn`'s Animation panel that `Walking`, `Running`,
   `Running_Jump`, and `Illegal_Elbow_Punch` all show up as
   available clips.
3. Run the main scene (F5), test keyboard movement/jump/triple-tap-
   run/punch (F key by default), then test touch controls if you
   have Android Remote Debug or a device connected.
4. Push to GitHub, let `.github/workflows/build-android.yml` run,
   and read the Actions log if it fails on the first try — see
   point 3 in "Known-unverified areas" above.
