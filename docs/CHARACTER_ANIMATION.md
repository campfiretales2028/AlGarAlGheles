# Character animation in Godot 4.8

Bassem and Abdo use rendered PNGs. Their upstream 3D scene and renderer are external to this project.

Use the project root as the working directory. Import any new PNGs first. Rebuild just the two character scenes with the following commands.

```powershell
godot_v4.8-stable_win64_console --headless --import
godot_v4.8-stable_win64_console --headless -s tools/build_editor_scenes.gd -- --characters-only
godot_v4.8-stable_win64_console --headless -s tests/character_animation.gd
godot_v4.8-stable_win64_console -s tests/character_animation.gd -- preview
godot_v4.8-stable_win64_console --headless -s tests/playthrough.gd
```

The preview writes a contact sheet to `.godot/poses.png`. Check the silhouettes, the ground line and the gaps between poses. Running the builder without `--characters-only` also regenerates the level and prop scenes.

## Replacing the walk source

- Keep a locked camera, transparent background, one visible character per render and consistent scale. Disable onion skins, trails and motion blur before rendering. Use six samples spanning one stride without repeating the endpoint.
- `assets/art/sprites/walk.png` is a 1536 × 1024 source with Bassem facing right above Abdo facing left. The two original character sheets remain in place for other actions. Their old walking rows are unused.
- Update `WALK` and the gap boundaries in `_pack_walk` for new source art. Each entry specifies the left edge, exclusive right edge, hip center and floor in source pixels. The packer aligns the hips and feet and isolates interleaved silhouettes at the waist. Keep the body inside the 360-pixel destination width.
- Commit the source sheet, import settings, generated `walk_frames.res`, both SpriteFrames resources and both character scenes together. Reload any open scenes in the editor.
- AnimationPlayer owns the pose, uniform sprite scale and foot offset. The level advances it once per simulation step. Keep AnimatedSprite2D autoplay disabled. Use `set_frame` for individual reaction poses.

## Souad, Nada and Hassan

The patrol characters have a separate Godot 3D rig in `tools/patrol_rig.gd`. Its geometry uses the rightmost pose on each original sheet as the side-view costume texture. The camera is fixed for a side view. The rig solves the legs in 3D and rotates the feet and torso independently. Hands and handheld props remain part of the torso texture.

Run the render command with a graphics device after importing the project.

```powershell
godot_v4.8-stable_win64_console --rendering-method gl_compatibility -s tools/render_patrol.gd
godot_v4.8-stable_win64_console --headless -s tests/episodes.gd
godot_v4.8-stable_win64_console --headless -s tests/episode_routes.gd
```

Inspect `.godot/patrol.png` for clipped toes, detached clothing and extra silhouettes. Each role has 24 stride samples and one standing pose. Keep both generated resources per role in `assets/art/sprites` together. The render script uses the main character builder’s animation tracks and stores each atlas inside its SpriteFrames resource.

`scripts/PatrolWalker.gd` advances the clip using distance traveled. The reference speed of 78 pixels per second sets the duration at bake time. Rebuild the resources if changing that reference. Runtime speed adjustments can change movement distance without rebaking.
