# Rhuul Voice Alerts

Warrior debuff timers and voice reminders for World of Warcraft Forever. Built by Rhuul Stoneoath of Combustion Chamber. Requires EllesmereUI.

## Track your current target

Follow Sunder Armor, Demoralizing Shout and Thunder Clap while fighting. Switch enemies with Tab and return to a known target to see its remaining time. Each bar has its own warning threshold, color, position and voice toggle.

## Sunder Armor stacks

Open /rva armor and toggle **Stacks** to show the count on the bar. Red means zero or one, amber means two through four, and green means five. Normal preview shows 5/5 and Warning shows 2/5. Stack changes are silent.

The current target aura includes applications from other Warriors. If the count is unavailable the bar shows ?/5. Keep Icon enabled for the separate game-rendered count. In groups an empty aura list is inconclusive. Solo miss detection uses a short timing window and can confuse simultaneous attacks. Aura Only hides unconfirmed timers.

## Switching targets after an area attack

Thunder Clap and Demoralizing Shout can use a separate game-rendered target bar when the usual timer is unavailable. It follows the selected enemy even if the icon is disabled. This requires EllesmereUI AuraKit with duration bar support. Game-rendered fallback bars use the normal color and threshold marker. They do not provide Lua with a time for a voice cue.

## Read the timers

A plain countdown comes from the target aura. A tilde marks an estimate. Turn on Aura Only to hide estimates. The bar shows -- when the effect is absent, ... while data updates and ? when timing is unavailable. When the game withholds target identity or aura data, an exact countdown may be unavailable.

## Get started

Extract the release ZIP into Interface/AddOns so that RhuulVoiceAlerts contains the TOC file. Enable EllesmereUI and Rhuul Voice Alerts. Log in on a Warrior.

- Open Options > AddOns > Rhuul Voice Alerts or type /rva outside combat.
- Drag the guide or settings window to move both. They share a saved position.
- /rva armor, /rva demo and /rva clap select an ability.
- /rva unlock lets you drag all three bars. Use /rva lock when done.
- /rva test plays the five bundled clips. Only the three debuff timers trigger automatic alerts.
- /rva info opens the guide. Use /rva changes or /rva previews for a specific tab.

Settings are saved per character. The private welcome appears shortly after login or /reload.
