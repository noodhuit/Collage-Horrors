# College Horrors: playable prototype (Godot 4)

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
| C / Tab / I | Open or close the Student Record (character screen) |
| Esc | Close menus, back out of the attack menu in battle |
| F11 | Toggle fullscreen |

## Objective, winning and losing

**The night's objective** appears in the top-left HUD and changes as you progress:
1. Investigate the east wing hallway (deal with the Possessed Student)
2. Search where the ghost vanished (pick up the Torn Student ID)
3. Answer to the Society in the hallway (Imogen Vale's two questions)
4. Return to your dorm room

The current step is worked out from the story flags in `Game.objective_step()`, so there is no separate counter to fall out of sync. When the step changes, a notice appears.

- **Win:** walk into your dorm after step 3. The "Night Survived" screen appears with an ending that depends on your ID choice, plus a summary of your attributes and standing.
- **Lose:** run out of health in the boss fight. The red "You Were Taken" screen appears.
- **On both screens:** movement and interaction stop, and you get **Play again** or **Main menu**.

**Restart** (`Game.restart()`) wipes the player data, story flags, day counter, one-time reward claims, notices, menus and music, then reloads the dorm at the starting spot. Rooms rebuild their boss, ID pickup and Society Member from the flags, so the world resets with no duplicates. The end screen is created once and only shown or hidden.

## What is in this version

### Character progression (`scripts/player_stats.gd`)
All player data lives in one place, `Game.stats`, so it survives every room change and battle.

- **Four attributes: Intelligence, Charisma, Strength and Speed.** Each has a level (1 to 10) and experience. A level needs `2 + level` experience to fill.
- **Where experience comes from:**
  - **Classes:** one lecture a day in Lecture Hall IV, rotating through Latin and Memory, Rhetoric, and Logic and Reflex. A topic's first lecture gives the full reward. Repeats give 1 Intelligence.
  - **Battles:** a one-time reward for beating the boss. Strength for winning, Speed for each dodge, Intelligence for using Study or Latin, and Charisma for Sharp Retort.
  - **Dialogue and puzzles:** the Society Member, the laptop reply, the Latin primer on the bookshelf, and the attendance register puzzle.
- **No farming:** every reward has a one-time source id, and lectures are once per day.
- **Feedback:** each gain shows a corner notice, and each level-up shows a banner with a chime.
- **How each attribute changes play:**
  - **Intelligence:** Recite Latin power (`5 + 3 x level`). At level 3 it unlocks a scholarly answer for the Society Member and a hidden clue in the attendance register and the yearbook.
  - **Charisma:** Sharp Retort damage. At level 2 and level 3 it unlocks persuasion options with the Society Member. At level 3, Retort lowers her attack by two stages.
  - **Strength:** Textbook Bash damage. Maximum health is `32 + 4 x level`.
  - **Speed:** walking speed, how close you can get to the boss before she notices, your chance to run away, and turn order. At Speed 2 or higher you act before the boss. Below that, she strikes first.

### Student Record (`scripts/ui/character_menu.gd`)
Press **C** or click the HUD button. It shows:
- each attribute with its icon, level, experience bar and what it currently does
- your health bar
- your standing with the Society and the Journalism Club, plus your Suspicion
- your satchel. Click Chamomile Tea to drink it outside battle.

### Health during exploration (`scripts/ui/health_bar.gd`)
The top-left HUD shows a health bar built from the same component the battle screen uses. It changes colour the same way (green, amber, red), updates the moment health changes, and reads the same value as the battle.

### Rooms
- **Dorm Room 13:**
  - Sleeping in the bed restores health and starts a new day, which brings a new lecture.
  - The bookshelf has lore books.
  - The laptop has the first reply choice. Later emails react to what you did with the ID card.
- **East Wing Hallway:**
  - The Possessed Student waits here. If you get close, the fight starts.
  - After you beat her, she drops the Torn Student ID. The card and its glow belong to one node, so picking it up removes both, and it stays gone.
  - Imogen Vale of the Society then waits in the middle of the hallway. She calls you over and asks two questions (see below).
- **Lecture Hall IV:** has the day's lecture, the chalkboard, desks and the attendance register puzzle.

### Students you can talk to (`scripts/npc.gd`)
All NPCs share one script. They use the same 64x64 animation set-up as Isabelle (`Game.character_frames`) and the same prompt and dialogue box (`room.add_npc` and `Game.say` / `Game.ask`). While a conversation runs, the NPC stops, turns to face you and ignores repeat presses. NPC progress is saved in `Game.flags` and survives room changes. Restart clears it.

| NPC | Where | Movement | Sheet |
| --- | --- | --- | --- |
| **Wren Ashby**, Journalism Club | Lecture Hall IV, along the back by the chalkboard | Walks the row, then stops to face the board and copy it | `journalist_*.png`, cut from the 3 x 4 sheet |
| **Teddy Harcourt**, Cricket Team | East wing hallway, at the dorm end (the gym is past the far door) | Paces back and forth while he waits for someone braver to walk down first | `cricket_*.png`, copied unchanged from the 4 x 3 sheet |
| **Imogen Vale**, the Society | Middle of the hallway after the boss | Stands and watches you | `society_*.png` |

Each NPC has eight animations: `walk_down`, `walk_up`, `walk_left`, `walk_right`, `idle_down`, `idle_up`, `idle_left` and `idle_right`. Idle uses the standing frame. **The cricket sheet has no back-facing row** (it is 4 columns x 3 rows: front, left, right). Until a back row exists, Teddy's up animations reuse his front frames.

**What they say changes with the objective:**
- **Wren** (finds things out by investigating):
  - First meeting: she introduces herself and the club's paper, the Lantern, reacts to your laptop reply, and asks you to be her source. Agreeing gives +1 Journalism Club standing, once.
  - Before the fight: rumours about the missing girl, the figure on the runner and the locked archive stairs. With Intelligence 3 you can read her notes for a clue.
  - After the fight: she tells you to search where it stood.
  - With the ID: you can show it to her for +1 standing, once.
  - After the Society: she reacts to what you did with the ID.
- **Teddy** (hears things through the team and the social calendar):
  - First meeting: he introduces himself. With Charisma 2 you can flatter him into gossip.
  - Before the fight: rumours about Imogen, the missing girl's link to the team and the archive stairs.
  - After the fight: he warns you that Imogen is waiting.
  - After the Society: he reacts to your choice.

### The Society Member (end of `scripts/rooms/hallway.gd`)
1. **"What did you see?"**
   - Tell everything: Society standing goes up.
   - Claim it was a costume: Society standing goes down and Suspicion goes up.
   - **Charisma 2:** turn the question back on her and learn who the ghost was.
   - **Intelligence 3:** quote the Latin motto.
2. **"Hand over the ID card."**
   - Hand it over: the ID is removed from your satchel and Society standing goes up by 2.
   - Refuse: you keep it, Society standing goes down by 2 and Suspicion goes up.
   - **Charisma 3:** talk your way into keeping it without losing standing.

Every answer builds Charisma. If you haven't picked up the ID yet, she sends you to fetch it and asks again later. Answers are stored in `Game.flags`, so each reward or penalty applies once, and her lines afterwards depend on what you chose. The Journalism Club's next email also reacts.

### Turn-based battle (`scripts/battle.gd`)
- The menu is **FIGHT / BAG / STUDY / RUN**. FIGHT opens four attack buttons, with a description strip and a uses-left panel.
- Turn order comes from Speed. Damage comes from Strength, Intelligence and Charisma. Running away depends on Speed.
- If your health reaches 0 the night is lost (see above).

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
scripts/game.gd        scene flow, story flags, day counter, HUD, notices, fades, audio
scripts/player_stats.gd  attributes, experience, health, satchel, faction standing
scripts/ui/            health_bar.gd (shared bar) and character_menu.gd (Student Record)
scripts/room.gd        shared room logic: walls, props, y-sorting, doors, lights, interactions
scripts/player.gd      top-down movement and 4-direction walk animation
scripts/dialogue.gd    typewriter dialogue box with choices
scripts/battle.gd      the turn-based battle
assets/sprites/        sliced character strips and attack effects
assets/rooms/          room backgrounds
assets/props/          furniture
assets/source/         your original sprite sheets (Godot ignores this folder)
tests/                 automated play-through (smoke.tscn) and a Student Record screenshot (menu_shot.tscn)
```

## Automated checks

**Restart test** (`tests/restart_test.tscn`):
- Starts a game, attends a class and drinks a tea.
- Fights the boss with 3 health and genuinely loses.
- Checks the game-over screen.
- Presses Play again twice and checks for a fresh night each time:
  - start position (320, 250)
  - 36 health and 3 teas
  - level 1 attributes
  - cleared flags, standing and day
  - the first objective
  - one end screen, with no leftovers
- Checks that the boss is back and that class rewards Intelligence again.

The expected values are written out by hand in `tests/restart_checks.gd`, so the test catches real regressions. It was confirmed to fail on four deliberate breaks:
- restart not clearing flags
- reward claims not cleared
- starting health changed
- start position moved

**Full playthrough** (`tests/smoke.tscn`) runs 47 checks through the whole slice, up to the win screen and a restart. It covers both the cooperate and refuse paths.

**NPC test** (`tests/npc_test.tscn`) runs 181 checks:
- Isabelle's animations are unchanged.
- Every NPC animation exists, loops and uses whole, separate 64x64 cells with Isabelle's feet line and height.
- Both NPCs are placed and walk with the matching direction, with no sliding.
- The prompt, the first conversation, movement freeze, blocked repeat presses and return of control all work.
- Names and progress persist, there are no duplicate NPCs, and the later story lines unlock.

It was confirmed to fail when the walk direction is deliberately swapped.

```
godot --headless res://tests/restart_test.tscn
godot --headless res://tests/npc_test.tscn
godot --headless res://tests/smoke.tscn
CHOICE=1 godot --headless res://tests/smoke.tscn
```
Each exits with code 0 on success.
