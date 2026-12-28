# Dialogue files

Each person has one file in data/dialogue/ named after them in lower case (shela.json, rook.json).
Edit the text any time. No game code needs to change.

- name: the name shown on the name plate.
- greetings: the first line the person says. The first greeting whose conditions are true is used.
- barks: short lines they call out when you walk close.
- topics: what you can say. Each has an id, a prompt (your words), conditions, a response (their words),
  and optional action, next_topics (only these topics are offered next), once (true = only one time),
  ends_dialogue (true = the conversation ends after the response), scene (play a scene by name).
- scenes: scripted back-and-forth. Each line has s (speaker), t (text), optional choices
  (each with t and goto, the line number counted from 0, -1 ends), action, and end (true on the last line).

Conditions are story flags, for example {"black_box": "return"} or {"black_box": ["to_wreck", "search"]}.
Actions are names, with an optional value after a colon. Join several with |.
Available now: GIVE_BAT, FINISH_QUEST, ROOK_LEAVES, ROOK_FIGHTS, SET_FLAG:name=true, OPEN_VENDOR:shopname.

## Haze on a line
A scene line may carry "haze": 0.3. That adds a short wave of groggy vision (0 to 1) on top of the main haze, and it dies away in about two and a half seconds. The main haze belongs to the wake-up scene (scripts/wake_up.gd) and clears by itself over about a minute.

## Family-safe versions
Any text field can have a family-safe twin named with "_f" on the end: "t_f" next to "t" (scene lines and choices), "text_f" next to "text" (greetings), "prompt_f", "response_f". The twin is used while the parental-controls swearing filter is on. A line with no twin is the same for everyone (the word filter in scripts/parental_controls.gd still catches stray swear words). Barks: "barks_f" is a list that matches "barks" line for line. Lines written in code use ParentalControls.fam(normal, family).
Style: short lines, everyday speech and slang, cussing where it fits the character.
