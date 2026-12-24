# v2.4.1

- Added target-bound duration bars for Thunder Clap and Demoralizing Shout when switching to a second affected enemy.
- The game can draw the timer even when Lua cannot read it. This visual fallback does not trigger voice alerts or infer hits on nearby enemies.
- Preserved Sunder Armor tracking, existing sounds and settings.

# v2.4.0

- Added a visual Sunder Armor counter. Toggle Stacks under /rva armor. No new voice cues.
- Read the current target's stack count and expiration when available, including other Warriors' refreshes. Unknown stacks show ?/5.
- Wait up to 0.45 seconds before estimating a cast. Prefer confirmed timers and ignore ambiguous group misses. Solo miss, dodge, parry, resist and immune checks are best effort.
- Existing sound files and character preferences are preserved.

# v2.3.3

- Open settings, the guide or bar positioning from Options > AddOns > Rhuul Voice Alerts on a Warrior.
- Drag the Info window on any tab. Its position is shared with Settings and saved per character.
- Show a short private welcome 1.5 seconds after entering the world on login or UI reload, once per UI session.

# v2.3.2

## Added

- Open Description, Changelog and Previews from the Info button or /rva info.
- Jump straight to release notes with /rva changes or view sample timers with /rva previews.
- A private Warrior login message displays the installed version and command shortcuts.

## Changed

- Added author and icon metadata. Existing timer settings, targeting logic and voice files are unchanged.

# v2.3.1

- Kept enabled bars visible while switching between hostile targets in combat.
- Added a short delay before clearing known aura times after a target change.

# v2.3.0

- Shared the settings window position between all three abilities.
- Added simultaneous bar positioning and corrected Demo Shout and Thunder Clap audio.
