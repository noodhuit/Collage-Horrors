# Collage Horrors: first playable prototype (Godot 4)

Act I, "The Newcomer". Three walkable rooms, one boss and a turn-based battle, all built from the design document and the two sprite sheets.

## How to run

1. Install **Godot 4.8** (standard build, not .NET) from https://godotengine.org/download.
2. Open Godot, click **Import**, and pick `project.godot` in this folder.
3. Press **F5** (Run Project).

The first time it opens, Godot imports the art. That takes a few seconds.

## Controls

| Key | Action |
| --- | --- |
| WASD / Arrow keys | Walk |
| E / Space / Enter | Interact, advance dialogue, confirm |
| Mouse | Click battle buttons and dialogue choices |
| Esc | Back out of the attack menu in battle |
| F11 | Toggle fullscreen |

## What is in this version

**Dorm Room 13** (`scenes/dorm.tscn`, `scripts/rooms/dorm.gd`)
- Bed: rest to restore HP.
- Bookshelf: four lore books about the college's past, which cycle each time you read.
- Desk with a laptop: emails from the Journalism Club and the Society. Your reply raises `journalism_trust` or `society_trust`, the double-agent variables from the design doc.
- Also a candle, the window and a portrait. The door leads to the hallway.

**East Wing Hallway** (`scenes/hallway.tscn`, `scripts/rooms/hallway.gd`)
- The first boss, **The Possessed Student**, stands on the runner. Get within her detection radius and the battle starts. Higher Stealth shrinks that radius, so you can sneak past along the wall, as the stealth loop in the design doc describes.
- After you win, she drops a piece of evidence (a 1962 student ID with your photo on it).
- Doors at each end lead to the dorm and the classroom.

**Lecture Hall IV** (`scenes/classroom.tscn`, `scripts/rooms/classroom.gd`)
- Nine student desks, a chalkboard, a lectern with an attendance register, and a campus map.
- **Every time you enter, Intelligence goes up by 1.** A "+1 INTELLIGENCE" banner appears and the chalkboard shows your current INT.

**Turn-based battle** (`scenes/battle.tscn`, `scripts/battle.gd`)
- Laid out like a classic monster-battler: the enemy is top-right, your character's back is bottom-left, there are HP boxes, and a message box sits next to a **FIGHT / BAG / STUDY / RUN** menu.
- FIGHT opens four attack buttons, each with PP:
  - **Textbook Bash** (Strength): plain damage.
  - **Recite Latin** (Intelligence): super effective against her, and its power is `5 + 3 x INT`. Visiting the classroom makes it stronger.
  - **Sharp Retort** (Charisma): small damage and lowers her attack.
  - **Slip Away** (Stealth): raises your evasion.
- BAG: chamomile tea heals 15 HP. You carry 3.
- STUDY: reveals her HP and weakness and raises your critical-hit chance.
- RUN: the chance of escaping grows with Stealth.
- Her moves use the sprite sheet's animations: Claw Swipe (Attack 1), Lunge (Attack 2), Tentacle Rift (Attack 3) and Whisper Your Name (lowers your evasion). Hit, hurt and death animations play too.
- If you win, you gain +1 Strength and return to the hallway. If you lose, you wake up in your dorm bed with full HP.

## Art and sizes

- Both characters use **64x64 frames**, the size printed on the Possessed Student sheet. The schoolgirl sheet was drawn at roughly 5.6x scale, so `tools/slice.py` brings it down to the same 64px pixel grid. The two characters therefore share one pixel scale in the rooms, and the battle draws both at 2x to 2.5x.
- The game renders at 640x360 and scales up to 1280x720 with nearest-neighbour filtering, so the pixels stay crisp.
- The rooms, furniture and battle background are original pixel art made by `tools/art.py` in a dark academia palette: walnut panelling, oxblood and forest-green damask, brass sconces, arched gothic windows and moonlight. Point lights (candles, banker's lamp, flickering sconces, moonlight) and a vignette add the horror mood.
- Fonts: Pixelify Sans (UI) and Jacquard 12 (title), both under the SIL Open Font License. See `assets/fonts/FONTS_LICENSE.txt`.
- The sound effects and the ambient and battle loops are synthesized by `tools/sfx.py`.

To regenerate the art, run `python3 slice.py`, `python3 art.py` and `python3 sfx.py` from `tools/`. They need Pillow, NumPy and SciPy.

## Project layout

```
project.godot          settings, Game autoload, 640x360 pixel viewport
scenes/                title, dorm, hallway, classroom, battle
scripts/game.gd        global state (stats, HP, flags, trust), HUD, dialogue, fades, audio
scripts/room.gd        shared room logic: walls, props, y-sorting, doors, lights, interactions
scripts/player.gd      top-down movement and 4-direction walk animation
scripts/dialogue.gd    typewriter dialogue box with choices
scripts/battle.gd      the turn-based battle
assets/sprites/        sliced character strips and attack effects
assets/rooms/          room backgrounds
assets/props/          furniture
assets/source/         your original sprite sheets (Godot ignores this folder)
tests/                 automated play-through: run res://tests/smoke.tscn
```

## Automated check

`tests/smoke.tscn` plays through the whole loop and prints PASS or FAIL for each step: title, dorm, laptop reply, the door to the hallway, sneaking past the boss, the classroom INT boost (checked twice), back to the hallway, the boss encounter, and winning the battle. To run it headless:

```
godot --headless res://tests/smoke.tscn
```
