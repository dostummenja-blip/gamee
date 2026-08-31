# Criminal Russia — prototype

Third-person action prototype scaffold built in Godot 4.3, targeting
Android. Uses your uploaded Mixamo character (Beta_Surface mesh +
mixamorig skeleton) and 4 animation clips (Walking, Running,
Running_Jump, Illegal_Elbow_Punch, Freehang_Climb), driven by your
original `player.gd` movement/animation script with a punch action
added on top.

**Read [`BUILD_NOTES.md`](./BUILD_NOTES.md) before opening this
project.** It lists exactly what's implemented, what's a stub, and
the specific spots most likely to need a small fix on first open —
written honestly rather than glossed over, since I built this
without access to a real Godot binary to test against.

## Quick start

1. Open this folder in Godot 4.3 (Engine → Import).
2. Let the editor finish importing all assets.
3. Open `scenes/player.tscn`, run
   `scripts/tools/merge_animations.gd` once (File → Run) to
   combine the 4 separately-imported animation clips into one
   AnimationPlayer.
4. Open `scenes/main.tscn` and press F5 to test.
5. Push to GitHub — `.github/workflows/build-android.yml` will
   attempt to build an APK automatically on push to `main`, or
   trigger it manually from the Actions tab.

Full detail, caveats, and the "what's next" list: `BUILD_NOTES.md`.
