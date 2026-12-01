# Mordeak Technica Deck

A Cyberpunk 2077 (v2.0+) gameplay mod introducing the **Mordeak Technica** black-market cyberware ecosystem: **3 upgradeable Tier 1–5 cyberdecks** with **28 tier-unlocked abilities**, **12 custom quickhacks** with cyberware synergies, **3 dedicated deck unlock quests**, **vendor & ripperdoc integration**, and full in-game configuration through **Redscript Configuration Framework (DVRCF)**.

---

## Core Features

- **3 Custom Cyberdecks (Tier 1 → Tier 5)**: Upgradeable natively at ripperdocs from **Tier 1 (Common)** to **Tier 5 (Legendary)**, automatically unlocking new abilities at every tier.
- **28 Built-In Cyberdeck Skills (Native `Tab` Scanner)**: Unlocked automatically as each deck upgrades through Tier 5 and deployed directly from Cyberpunk's native `Tab` scanner menu with custom deck icons, descriptions, and RAM costs — without using quickhack shard slots.
- **12 Tiered Custom Quickhacks (Tier 2 → Tier 5)**: Slottable quickhack programs across **Uncommon (T2)**, **Rare (T3)**, **Epic (T4)**, and **Legendary (T5)** with tier-scaled payloads, upload speeds, prices, and cyberware synergies (*Velvet Touch*, *NeverLock*, *RawDog*, *SmoothSkin*).
- **3 Deck Unlock Quests (Quest Rewards Only)**: None of the three cyberdecks can be purchased at vendors or ripperdocs — each deck unlocks strictly as a quest reward in sequential order (**Joy Deck → Net Deck → Black Deck**). Watch for incoming messages and follow your map markers *(details kept spoiler-free)*.
- **6 Night City & Dogtown Vendors**: Tiered quickhacks injected via TweakXL into **Kabuki**, **Japantown**, **Vista del Rey**, **Coastview**, **Downtown**, and **Dogtown Stadium** netrunner/tech shops with level-gated tier stock (T2 Lv.1+, T3 Lv.20+, T4 Lv.30+, T5 Lv.40+) and dynamic pricing.
- **Companion Mod Integration**: Syncs with *Negotiable Affection* (`JoyBedCredLevel`) and *DollChip* (`na_dollchip_equipped`), while remaining fully playable standalone via DVRCF settings.

---

## Cyberdecks & Tier-Unlocked Skills

Each deck starts at **Tier 1 (Common)** and upgrades through **Tier 2 (Uncommon)**, **Tier 3 (Rare)**, **Tier 4 (Epic)**, and **Tier 5 (Legendary)** at any ripperdoc. Skills unlock automatically when your equipped deck reaches the corresponding tier (or immediately in **Creative** difficulty mode).

### 1. Joy Deck (`Items.Mordeak_JoyDeck`)
*Playstyle: Social, Charm, Stealth & Economy — aligned with [Mordeak Technica - Joyware Line](https://www.nexusmods.com/cyberpunk2077/mods/33064). Joy Deck upgrades must be installed **at a ripperdoc** (with **1.75x–3.25x** component costs) and are gated by **Bed Cred** from [Negotiable Affection](https://www.nexusmods.com/cyberpunk2077/mods/31612) (**Tier 2**: Bed Cred 2, **Tier 3**: Bed Cred 4, **Tier 4**: Bed Cred 7, **Tier 5**: Bed Cred 10). Mordeak Technica texts you when a new tier is authorized and reminds you to visit a chop-doc. Bypass the Bed Cred gate anytime in `F8` settings (**Require Bed Cred for Joy Deck Ripper Upgrades** / **Enable Negotiable Affection Integration** / **Enforce Requirements**).*

| Deck Tier | Skill | RAM | Effect |
| --- | --- | --- | --- |
| **Tier 1** | **Sweet Talk** | 1 | `+3 Cool` for dialogue checks and `0.80x` visibility for 30s. |
| **Tier 1** | **Velvet Voice** | 2 | Calms target NPC out of combat, applies `Blind`, and grants `+5 Cool` for 30s. |
| **Tier 2** | **Negotiable Terms** | 2 | `20%` cheaper vendor purchases and `20%` higher sell prices for 120s. |
| **Tier 2** | **Charm Offensive** | 4 | Turns up to 10 nearby non-boss NPCs within 15m Friendly & Relaxed for 15s. |
| **Tier 3** | **Velvet Ropes** | 4 | Sets Jig-Jig VIP facts, reduces visibility by `85%`, and grants `+5 Cool` for 60s. |
| **Tier 3** | **Heart Stopper** | 6 | Converts a non-boss target NPC into a devoted ally fighting alongside V for 30s. |
| **Tier 4** | **Desire Machine** | 4 | `+50%` sell/payout value for 120s and grants `+150` Street Cred XP. |
| **Tier 4** | **Pure Joy** | 7 | Full emotional override: drops non-boss target out of combat and pacifies them non-lethally. |
| **Tier 5** | **Negotiable Fate** | 10 | Temporarily raises all 5 Attributes to `20` for 60s (unlocking every attribute dialogue check) and calms up to 12 nearby hostiles within 20m. |

### 2. Net Deck (`Items.Mordeak_NetDeck`)
*Playstyle: Precision Netrunning, Stealth Breach & Network Control (consumes RAM; ripperdoc upgrades carry **2.0x–4.25x** component costs).*

| Deck Tier | Skill | RAM | Effect |
| --- | --- | --- | --- |
| **Tier 1** | **Scan Network** | 2 | Pings up to 24 NPCs and 24 devices within 20m through walls. |
| **Tier 1** | **Quick Intrusion** | 2 | `+3 Intelligence` and `+1.0/s` in-combat RAM regeneration for 25s. |
| **Tier 2** | **Full System Dump** | 4 | Extracts `350` Eddies + 2 Epic quickhack components and disables target (Memory Wipe / Device Off). |
| **Tier 2** | **Cascading Quickhack** | 3 | `+15%` quickhack upload speed and `+1.0/s` RAM regeneration for 45s. |
| **Tier 3** | **Netrunner Mastery** | 5 | `+4` Max RAM, `+3 Intelligence`, and `+1.5/s` combat RAM regeneration for 45s. |
| **Tier 3** | **Silent Breach** | 4 | Clears active trace on V, `0.35x` visibility for 20s, and silently disables target device or wipes NPC memory. |
| **Tier 4** | **Phantom Trace** | 6 | Wipes trace on V, drops up to 10 enemies in 18m out of combat, and lowers visibility for 35s. |
| **Tier 4** | **Multi-Quickhack** | 7 | Uploads `Overheat` + `Weapon Glitch` + `Cripple Movement` to target NPC. |
| **Tier 5** | **Network Ghost** | 8 | Clears trace, powers off up to 20 devices in 20m, and grants `0.15x` visibility for 30s. |
| **Tier 5** | **Total System Control** | 10 | Converts nearby turrets/cameras (`SensorDevice`) in 16m to friendly, powers off hazards, and grants `+6` Max RAM + `+20%` upload speed for 45s. |

### 3. Black Deck (`Items.Mordeak_BlackDeck`)
*Playstyle: Rogue AI, Black ICE & Network Warfare (high-danger abilities inflict non-lethal neural HP backlash). To prevent early-game power spikes, Black Deck upgrades carry **3.5x–7.0x crafting component costs** and strict **Level + Street Cred** gates at ripperdocs (bypassed in Creative mode).*

| Deck Tier | Upgrade Gate (Cost Mult) | Skill | RAM | Danger | Effect |
| --- | --- | --- | --- | --- | --- |
| **Tier 1** | Lv. 35 / Cred 20 (Quest Loot) | **Black ICE** | 4 | 2 | Deploys `Overload` + `Overheat` on target NPC (or powers off device) and grants `+4 Intelligence` for 15s. |
| **Tier 1** | Lv. 35 / Cred 20 (Quest Loot) | **Viral Attack** | 5 | 3 | Injects `Contagion` on target and spreads to up to 6 hostiles within 15m (`5%` HP backlash). |
| **Tier 2** | Lv. 40 / Cred 30 (**3.5x** Components) | **Corruption Spread** | 6 | 4 | Blinds & weapon-glitches up to 10 hostiles and powers off up to 24 devices within 20m. |
| **Tier 2** | Lv. 40 / Cred 30 (**3.5x** Components) | **Killer Application** | 8 | 5 | Applies `Cyberware Malfunction` + `Overload` (+ `System Collapse` on non-bosses), or powers off target device. |
| **Tier 3** | Lv. 45 / Cred 38 (**4.5x** Components) | **Netrunner Hunt** | 7 | 4 | Pings 40m radius, strikes up to 6 hostiles with `Overload` + `Overheat`, and grants `+4/s` combat RAM regen + `+5 Int` for 60s. |
| **Tier 3** | Lv. 45 / Cred 38 (**4.5x** Components) | **Data Theft** | 5 | 3 | Siphons `500–2500` Eddies (scaled by nearby hostiles & devices in 20m) + 1 Legendary quickhack component. |
| **Tier 4** | Lv. 50 / Cred 45 (**5.5x** Components) | **Suicide Run ICE** | 10 | 6 | Unleashes `Overload` + `Overheat` + `System Collapse` on target non-boss (`15%` HP backlash). |
| **Tier 4** | Lv. 50 / Cred 45 (**5.5x** Components) | **Network Fracture** | 11 | 7 | Shuts down up to 32 devices and hits up to 12 hostiles in 30m with `Overload`, `Blind`, and `Cripple Movement` (`10%` HP backlash). |
| **Tier 5** | Lv. 55 / Cred 50 (**7.0x** Components) | **THE BLACKWALL** | 14 | 10 | Unleashes `BlackwallHack` + `Overload` across up to 15 hostiles in 35m, shuts down all devices, grants `+12` Max RAM / `+8 Int` / `+4/s` RAM regen for 60s, and permanently marks `mordeak_blackwall_liberated = 1` (`20%` HP backlash). |

---

## 12 Tiered Custom Quickhacks (Tier 2 → Tier 5) & Cyberware Synergies

> *Not ready to part with your favorite stock chrome, valued customer? Every Mordeak Technica quickhack is **fully plug-and-play with any default or vanilla cyberdeck** — slip our Joyware programs straight into the deck you already wear and let the velvet do the talking.*

Every custom quickhack is available across **4 tiers** (**Tier 2 Uncommon**, **Tier 3 Rare**, **Tier 4 Epic**, and **Tier 5 Legendary**) — with abilities unlocking progressively at each tier, per-tier tooltip and scanner descriptions, custom scanner icons, faster upload times, tier-scaled RAM costs, and tiered pricing (`1,500–4,000` Eddies at Tier 2 up to `9,000–22,500` Eddies at Tier 5). Sold individually at **6 Netrunner/Tech vendors** (**Kabuki**, **Japantown**, **Vista del Rey**, **Coastview**, **Downtown**, and **Dogtown Stadium** — unlocking T3 at Lv.20, T4 at Lv.30, T5 at Lv.40) and awarded through quest progression. RAM costs are hard-floored at `>= 1` RAM so perks and cyberware cost reductions can never push a hack negative or grant RAM.

| Quickhack | Category | Base Price (T2 → T5) | RAM (T2 → T5) | Tier-Unlocked Progression (T2 → T3 → T4 → T5) |
| --- | --- | --- | --- | --- |
| **Phantom Pulse** | Covert | 1,500 → 9,000 | 2 / 3 / 5 / 7 | **T2**: `Blind` → **T3**: +drops alert (`Relaxed`) → **T4**: **NeverLock** spreads to 2 (6m) → **T5**: spreads to 3 (9m). |
| **Skim Ledger** | Covert | 2,000 → 12,000 | 2 / 4 / 6 / 8 | Once per NPC: **T2**: `10%` Eddies → **T3**: `15%` + Chrome Tax combo mark → **T4**: `20%` + calms target → **T5**: `25%` (+25% **Velvet Touch**). |
| **Siphon Charge** | Combat | 2,000 → 12,000 | 3 / 5 / 7 / 9 | **T2**: Stamina drain & restore (no RAM gain) → **T3**: +`Weapon Glitch` → **T4**: +`8%` HP → **T5**: +`12%` HP & **RawDog** (+2 Body). |
| **Dead-Zone Ping** | Covert | 2,200 → 13,000 | 2 / 4 / 6 / 8 | **T2**: `16m` ping → **T3**: `22m` + 5s stealth (`0.55x`) → **T4**: `28m` + 7s (`0.40x`) → **T5**: `34m` (`1.25x` **NeverLock**) + 9s (`0.30x`). |
| **Black-Market Spoof** | Utility | 2,200 → 13,000 | 4 / 7 / 12 / 16 | Non-boss: **T2**: `Weapon Glitch` + `Blind` → **T3**: +`Cyberware Malfunction` → **T4**: +`Madness` → **T5**: +**SmoothSkin** 10s stealth. |
| **Dollhouse Loop** | Control | 2,500 → 14,500 | 3 / 5 / 8 / 11 | **T2**: `Blind` → **T3**: +`Memory Wipe` → **T4**: +`Cripple Movement` → **T5**: +drops alert & **NeverLock** 10s cloak (+2 Cool). |
| **Chrome Tax** | Utility | 2,800 → 16,000 | 3 / 5 / 7 / 9 | **T2**: `Cyberware Malfunction` → **T3**: +1 Rare comp (once/NPC) → **T4**: +`Cripple` & 1 Epic comp → **T5**: +1 Legendary comp & Skim Ledger combo (`+1` comp + `150` Eddies). |
| **Friction Burn** | Combat | 3,000 → 17,000 | 4 / 6 / 9 / 12 | **T2**: `Overheat` → **T3**: +`Poisoned` → **T4**: +`Weapon Glitch` → **T5**: +**RawDog** 8s (+50% Thermal & Chemical resist). |
| **Bad Batch** | Combat | 3,200 → 18,000 | 5 / 8 / 11 / 14 | **T2**: `Contagion` (primary) → **T3**: spreads to 2 (4m) → **T4**: +`Blind` (3 nearby, 5.5m) → **T5**: +`Weapon Glitch` (4 nearby, 7m) & **SmoothSkin/RawDog** speed. |
| **Velvet Locking** | Control | 3,400 → 19,000 | 3 / 5 / 7 / 10 | **T2**: `Cripple Movement` → **T3**: +`Memory Wipe` → **T4**: +`Cyberware Malfunction` → **T5**: +**Velvet Touch** `Blind` & 8s stealth. |
| **Alibi Spoof** | Covert | 3,800 → 21,000 | 4 / 7 / 11 / 15 | **T2**: 6s stealth (`0.40x`) → **T3**: +halts active trace → **T4**: +resets up to 5 enemies (14m) → **T5**: resets up to 8 (20m) + **NeverLock** ping. |
| **Blackout Tab** | Control | 4,000 → 22,500 | 5 / 8 / 14 / 18 | Non-boss: **T2**: `Memory Wipe` + `Blind` → **T3**: +`Cripple Movement` → **T4**: +non-lethal `Unconscious` KO → **T5**: +clears trace & **Velvet Touch** 10s stealth. |

- **Collection Milestones**: Acquiring your first Mordeak quickhack grants `+75` Street Cred XP; collecting all 12 (at any tier) grants `+500` Street Cred XP.

---

## Vendors, Ripperdocs & Unlock Quests

- **8 Supported Ripperdocs**: Fingers (Japantown), Charles Bucks (Kabuki), West Wind Estate (Pacifica), Nomad Camp (Badlands), Arroyo (Santo Domingo), Wellsprings (Heywood), Downtown (City Center), and EBM Petrochem Stadium (Dogtown). None of the three cyberdecks are sold at vendors or ripperdocs; once earned through their unlock quests, all three upgrade natively through Tier 5 at ripperdocs.
- **Dynamic Quickhack Pricing**: Scales by character level (`1.30x` under Lv.15, `1.15x` Lv.15–19, `1.00x` Lv.20–24, `0.85x` at Lv.25+) multiplied by your DVRCF Cost Multiplier.
- **Deck Unlock Quests (Spoiler-Free)**: All three cyberdecks are quest rewards only and unlock strictly in order (**Joy Deck → Net Deck → Black Deck**) as you play through Night City. Keep an eye on your phone messages and map markers to uncover each quest — you can also replay your active objective anytime from the corresponding deck tab in the DVRCF (`F8`) menu.

---

## In-Game Configuration (DVRCF)

Press **`F8`** in-game to open the **Redscript Configuration Framework** hub and select **Mordeak Technica Deck**:

- **General**: Toggle mod, debug/verbose logging, and Reset Defaults button.
- **Progression**: Choose difficulty presets (**Default**, **Hardcore**, **Casual**, **Creative**), tune Eddie Cost & Bed Cred multipliers, and toggle requirement enforcement.
- **Rippers & Features**: Configure ripperdoc location rules, deck unlock quests, *Negotiable Affection* sync, and *DollChip* integration.
- **UI & Notifications**: Toggle notifications, style (*Text Message*, *Notification*, *Silent*), HUD position, opacity, and theme.
- **Quests & Status**: Check Joy Deck Bed Cred upgrade clearance or replay an active Net/Black Deck quest objective. *(All 28 built-in cyberdeck skills deploy directly from the native `Tab` scanner menu.)*

---

## Requirements

### Required
- **Cyberpunk 2077** v2.0+ **+ Phantom Liberty DLC** *(required for Black Deck base/Blackwall, Black Deck unlock quest, Level 55 cap, and Dogtown locations)*
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380)
- [ArchiveXL](https://www.nexusmods.com/cyberpunk2077/mods/4198)
- [TweakXL](https://www.nexusmods.com/cyberpunk2077/mods/4197)
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511)
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780)
- [Input Loader](https://www.nexusmods.com/cyberpunk2077/mods/4575)
- [RedFunctions](https://www.nexusmods.com/cyberpunk2077/mods/32312) *(required by DVRCF v3.0+)*
- [Redscript Configuration Framework (DVRCF)](https://www.nexusmods.com/cyberpunk2077/mods/30726)

### Optional Integrations
- [NightlyNow Core](https://www.nexusmods.com/cyberpunk2077/mods/28966) *(recommended — adds real in-game phone SMS contacts with push popups, persistent message threads, and interactive replies for quest & upgrade texts; automatically falls back to native HUD notifications if not installed)*
- [Negotiable Affection](https://www.nexusmods.com/cyberpunk2077/mods/31612) *(gates Joy Deck ripperdoc upgrades via `JoyBedCredLevel` — bypassable in DVRCF `F8` settings if playing standalone)*
- [Mordeak Technica - Joyware Line](https://www.nexusmods.com/cyberpunk2077/mods/33064) & **DollChip** *(optional companion integration for quickhack synergies and Joy Deck progression — safely degrades or can be bypassed in DVRCF if not installed)*
- [Cyber Engine Tweaks (CET)](https://www.nexusmods.com/cyberpunk2077/mods/107) *(only needed for optional console spawn commands)*

---

## Building & Installing (WolvenKit)

1. Open `MordeakTechnicaDeck.cpmodproj` in **WolvenKit**.
2. In the Project Explorer, right-click `source/raw/mordeak_technica/localization/en-us/onscreens.json.json` and select **Import from JSON** so it compiles into `source/archive/mordeak_technica/localization/en-us/onscreens.json`.
3. Click **Pack** (or **Install**) in WolvenKit. The deployed files map to:
   - `archive\pc\mod\MordeakTechnicaDeck.archive` & `MordeakTechnicaDeck.archive.xl`
   - `r6\tweaks\MordeakTechnicaDeck\*.yaml`
   - `r6\scripts\MordeakTechnicaDeck\*.reds`
4. Launch the game and wait 24 in-game hours for vendor inventories to refresh.

### Optional CET Testing Commands
```lua
-- Spawn Tier 1 Decks (upgradeable to Tier 5 at ripperdocs)
Game.AddToInventory("Items.Mordeak_JoyDeck", 1)
Game.AddToInventory("Items.Mordeak_NetDeck", 1)
Game.AddToInventory("Items.Mordeak_BlackDeck", 1)

-- Spawn Tier 5 Legendary Decks directly
Game.AddToInventory("Items.Mordeak_JoyDeck_Legendary", 1)
Game.AddToInventory("Items.Mordeak_NetDeck_Legendary", 1)
Game.AddToInventory("Items.Mordeak_BlackDeck_Legendary", 1)

-- Spawn Tier 5 Legendary Quickhacks (replace _Legendary with _Epic, _Rare, or omit for Tier 2 Uncommon)
Game.AddToInventory("Items.Mordeak_SkimLedgerProgram_Legendary", 1)
Game.AddToInventory("Items.Mordeak_AlibiSpoofProgram_Legendary", 1)
```

---

## Recent Updates & Fixes

- **Native Scanner Integration, Unique `shardType` Slots & Custom Icons**: Added `ScriptedPuppetPS.GetAllChoices` matching so all 12 custom quickhacks (T2–T5) and all 28 built-in cyberdeck skills register cleanly on hackable enemies (fixing the `"No quickhacks installed in cyberware"` scanner message when slotting only Mordeak programs), assigned every quickhack its own unique `shardType` so any combination of Mordeak and vanilla quickhacks can be fitted simultaneously without conflicting or unequipping each other, and added custom neon scanner icons via `ChoiceCaptionIconPart_Record`.
- **Clean TweakXL Record Loading**: Fixed vanilla base references across `decks.yaml`, `deck_skills.yaml`, `quickhacks.yaml`, and `quest_and_world.yaml` (`QuickHack.PingHack`, `QuickHack.CyberwareMalfunctionHack`, `Interactions.WeaponMalfunctionHack`, `Items.GenericJunkItem1`, `Character.arasaka_netrunner_netrunner2_yukimura_ma_rare`, and quoted TweakDB flats), restoring all 19 previously dropped built-in deck skills, Chrome Tax (T2–T5), and Net/Black Deck quest spawns.
- **Tiered Quickhack Rebalance & RAM Scaling**: Reworked all 12 quickhacks to unlock abilities progressively from Tier 2 → Tier 5 with per-tier card/scanner descriptions (no inherited vanilla descriptions), tier-scaled RAM costs, a hard RAM floor (`>= 1` RAM so hacks never grant RAM), and per-NPC loot limits on Skim Ledger and Chrome Tax.
- **2.0+ Cyberdeck Cards, Upgrade Costs & Detection**: Updated all 3 decks to Cyberpunk 2.0+ `Advanced*` chassis with accurate card stats/abilities, higher ripperdoc upgrade component multipliers (`1.75x–3.25x` Joy, `2.0x–4.25x` Net, `3.5x–7.0x` Black), seed-agnostic Joy Deck tier detection for upgraded Tier 2+ decks, and a Codeware 3D interactive delivery parcel (`[F] Open Parcel`, despawns after opening).

---

## Author & Version
- **Author**: Historic / Mordeak Technica Development Team
- **Version**: 1.0.0
