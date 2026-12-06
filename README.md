# Radiant Ascent

**Studio:** cosmic.inc  
**Engine:** Godot 4.3 (GL Compatibility / OpenGL ES 3)  
**Genre:** 2.5D Action-Platformer for Android (optimized for 1GB–2GB RAM devices)

## Features
- **Zero-Manual-Work Asset Pipeline:**
  - `tools/generate_3d_assets.py` (Blender Headless `bpy`) procedurally generates stylized low-poly `.glb` platforms, mystical trees, background mountains, foreground foliage, checkpoint shrines, ninja-warrior hero, radiant sword, and shadow monsters.
  - `tools/generate_ui.py` (Pillow + CairoSVG) generates dark-fantasy stone & brushed gold 9-slice panels, buttons, health/energy bars, touch joystick, and SVG action medallions.
- **2.5D Gameplay & Combat Juice:**
  - Run, Jump + Double Jump (coyote time & jump buffering), Wall Slide & Wall Jump, Shadow Dash (i-frames + particles), and dynamic raycasted ground shadow.
  - 3-hit melee sword combo with glowing slash arcs, ranged Energy Blade throw, micro screen-shake, hit-stop, and enemy knockback.
- **Stage 1 — Level 1 (The Luminous Wilds):**
  - 12 distance-culled `ChunkZone`s for 1GB RAM performance.
  - 12 glowing Checkpoint Shrines with local auto-save (`user://savegame.json`).
  - Scalable `GameManager.STAGES` registry for Levels 2–30 and Stage 2+.
- **Automated Android CI/CD:**
  - `.github/workflows/build-android.yml` builds all 3D/UI assets, imports into Godot 4.3 headless, and exports `RadiantAscent-Stage1.apk`.
