# Collage Horrors (Godot 4.3, GDScript)

Open `project.godot` in Godot 4.3+ and press F5.

- `python3 tools/generate_assets.py` regenerates all pixel art into `assets/` (needs Pillow). Godot re-imports it automatically.
- Headless tests: `godot --headless --path . res://tests/smoke_test.tscn`

Controls: WASD/arrows move. Title: Enter/Space/click. Dorm: 1 sleep, 2 classroom, 3 restricted area.
Classroom: Q/Z/X train Strength/Stealth/Charisma. Restricted: Space investigate. F1-F3 debug metrics. Esc back.
