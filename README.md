# Mordeak Technica Deck

A Cyberpunk 2077 (v2.0+) gameplay mod introducing the **Mordeak Technica** black-market cyberware ecosystem: **3 upgradeable Tier 1–5 cyberdecks** with **9 iconic signature built-in scanner skills** and **scaling always-on passive player bonuses**, **12 custom quickhacks** with cyberware synergies, **3 dedicated deck unlock quests**, **vendor & ripperdoc integration**, and full in-game configuration through **Redscript Configuration Framework (DVRCF)**.

---

## Core Features

- **3 Custom Cyberdecks (Tier 1 → Tier 5)**: Upgradeable natively at ripperdocs from **Tier 1 (Common)** to **Tier 5 (Legendary)**, automatically scaling always-on player bonuses at every tier and unlocking signature scanner skills at Tiers 1, 3, and 5.
- **9 Signature Built-In Cyberdeck Skills (Native `Tab` Scanner Bar)**: Each cyberdeck adds only **1 → 2 → 3** iconic active skills (T1 / T3 / T5) directly into Cyberpunk's native left-side `Tab` quickhack bar — zero extra HUD boxes, zero screen clutter, native Mouse Wheel + `F`, and no quickhack shard slots consumed — while all former temporary buff skills are converted into **permanent always-on player bonuses**.
- **12 Tiered Custom Quickhacks (Tier 2 → Tier 5)**: Slottable quickhack programs across **Uncommon (T2)**, **Rare (T3)**, **Epic (T4)**, and **Legendary (T5)** with tier-scaled payloads, upload speeds, prices, and cyberware synergies (*Velvet Touch*, *NeverLock*, *RawDog*, *SmoothSkin*).
- **3 Deck Unlock Quests (Quest Rewards Only)**: None of the three cyberdecks can be purchased at vendors or ripperdocs — each deck unlocks strictly as a quest reward in sequential order (**Joy Deck → Net Deck → Black Deck**). Watch for incoming messages and follow your map markers *(details kept spoiler-free)*.
- **6 Night City & Dogtown Vendors**: Tiered quickhacks injected via TweakXL into **Kabuki**, **Japantown**, **Vista del Rey**, **Coastview**, **Downtown**, and **Dogtown Stadium** netrunner/tech shops with level-gated tier stock (T2 Lv.1+, T3 Lv.20+, T4 Lv.30+, T5 Lv.40+) and dynamic pricing.
- **Companion Mod Integration**: Syncs with *Negotiable Affection* (`na_bed_cred_level`) and *DollChip* (`na_dollchip_equipped`), while remaining fully playable standalone via DVRCF settings.

---

## Cyberdecks, Always-On Passives & Signature Skills

Each deck starts at **Tier 1 (Common)** and upgrades through **Tier 2 (Uncommon)**, **Tier 3 (Rare)**, **Tier 4 (Epic)**, and **Tier 5 (Legendary)** at any ripperdoc. Every tier scales permanent always-on player bonuses, while **3 iconic signature active skills** per deck unlock at **Tier 1**, **Tier 3**, and **Tier 5** directly inside the native `Tab` quickhack bar (only skills unlocked on your equipped tier appear).

### 1. Joy Deck (`Items.Mordeak_JoyDeck`)
*Playstyle: Social, Charm, Stealth & Economy — aligned with [Mordeak Technica - Joyware Line](https://www.nexusmods.com/cyberpunk2077/mods/33064). Joy Deck upgrades must be installed **at a ripperdoc** (with **1.75x–3.25x** component costs) and are gated by **Bed Cred** from [Negotiable Affection](https://www.nexusmods.com/cyberpunk2077/mods/31612) (**Tier 2**: Bed Cred 2, **Tier 3**: Bed Cred 4, **Tier 4**: Bed Cred 7, **Tier 5**: Bed Cred 10). Bypass the Bed Cred gate anytime in `F8` settings.*

| Deck Tier | Bed Cred Gate (Cost Mult) | Always-On Passive Bonuses | Built-In Scanner Skill Unlock (RAM) |
| --- | --- | --- | --- |
| **Tier 1** | Quest Reward (*Valued Customer*) | `+40` HP, `+40` Armor, `+1` Cool, `+5%` Mitigation, `+3%` Crit, `-10%` Detection, **5% Vendor Discount** | **Velvet Voice** (`2 RAM`): Calms & Blinds target NPC; grants `+5 Cool` & `+35 Max HP` for 30s. |
| **Tier 2** | **Bed Cred 2** (**1.75x** Components) | `+65` HP, `+75` Armor, `+2` Cool, `+10%` Mitigation, `+6%` Crit, `-15%` Detection, **15% Vendor Discount** | *(Upgraded Joyware passives — 1 active skill in bar)* |
| **Tier 3** | **Bed Cred 4** (**2.25x** Components) | `+95` HP, `+115` Armor, `+3` Cool, `+15%` Mitigation, `+9%` Crit, `-25%` Detection, **20% Vendor Discount** | **Charm Offensive** (`4 RAM`): Turns up to 10 nearby non-boss NPCs within 15m Friendly & Relaxed for 15s. |
| **Tier 4** | **Bed Cred 7** (**2.75x** Components) | `+125` HP, `+155` Armor, `+4` Cool, `+20%` Mitigation, `+12%` Crit, `-35%` Detection, **30% Vendor Discount** | *(Elite Joyware passives — 2 active skills in bar)* |
| **Tier 5** | **Bed Cred 10** (**3.25x** Components) | `+160` HP, `+200` Armor, `+5` Cool, `+25%` Mitigation, `+15%` Crit, `-45%` Detection, **35% Vendor Discount** | **Negotiable Fate** (`10 RAM`): Raises all 5 Attributes to `20`, `+100` HP, `+150` Armor, `+25%` Mitigation, `+15%` Crit (60s), and calms 12 hostiles in 20m. |

### 2. Net Deck (`Items.Mordeak_NetDeck`)
*Playstyle: Precision Netrunning, Stealth Breach & Network Control (ripperdoc upgrades carry **2.0x–4.25x** component costs).*

| Deck Tier | Always-On Passive Bonuses | Built-In Scanner Skill Unlock (RAM) |
| --- | --- | --- |
| **Tier 1** | `+5` RAM, `+15%` Upload, `+15%` RAM Recov, `+0.5/s` RAM Regen, `+10%` QH Dmg, `+25` HP, `+1` Int, `-10%` Detection | **Scan Network** (`2 RAM`): Pings up to 24 NPCs and 24 devices within 20m through walls. |
| **Tier 2** | `+7` RAM, `+20%` Upload, `+20%` RAM Recov, `+1.0/s` RAM Regen, `+15%` QH Dmg, `+40` HP, `+2` Int, `-15%` Detection | *(Upgraded Netrunning passives — 1 active skill in bar)* |
| **Tier 3** | `+10` RAM, `+25%` Upload, `+25%` RAM Recov, `+1.5/s` RAM Regen, `+20%` QH Dmg, `+55` HP, `+3` Int, `-20%` Detection | **Silent Breach** (`4 RAM`): Clears active trace on V, `0.35x` visibility for 20s, and silently wipes NPC memory or disables target device. |
| **Tier 4** | `+12` RAM, `+30%` Upload, `+35%` RAM Recov, `+2.0/s` RAM Regen, `+28%` QH Dmg, `+75` HP, `+4` Int, `-30%` Detection | *(Elite Netrunning passives — 2 active skills in bar)* |
| **Tier 5** | `+15` RAM, `+40%` Upload, `+45%` RAM Recov, `+3.0/s` RAM Regen, `+35%` QH Dmg, `+95` HP, `+5` Int, `-40%` Detection | **Total System Control** (`10 RAM`): Converts nearby turrets/cameras in 16m to friendly, powers off hazards, and grants `+6` Max RAM + `+20%` upload speed (45s). |

### 3. Black Deck (`Items.Mordeak_BlackDeck`)
*Playstyle: Rogue AI, Black ICE & Network Warfare (high-danger abilities inflict non-lethal neural HP backlash). To prevent early-game power spikes, Black Deck upgrades carry **3.5x–7.0x crafting component costs** and strict **Level + Street Cred** gates at ripperdocs (bypassed in Creative mode).*

| Deck Tier | Upgrade Gate (Cost Mult) | Always-On Passive Bonuses | Built-In Scanner Skill Unlock (RAM) |
| --- | --- | --- | --- |
| **Tier 1** | Lv. 35 / Cred 20 (Quest Loot) | `+5` RAM, `+15%` Upload, `+20%` RAM Recov, `+0.8/s` RAM Regen, `+20%` QH Dmg, `+40` HP, `+60` Armor, `+2` Int, `+5%` Crit | **Black ICE** (`4 RAM`): Deploys `Overload` + `Overheat` on target NPC (or powers off device) and grants `+4` Int for 15s. |
| **Tier 2** | Lv. 40 / Cred 30 (**3.5x** Components) | `+7` RAM, `+20%` Upload, `+25%` RAM Recov, `+1.4/s` RAM Regen, `+32%` QH Dmg, `+65` HP, `+100` Armor, `+3` Int, `+8%` Crit | *(Upgraded Blackwall passives — 1 active skill in bar)* |
| **Tier 3** | Lv. 45 / Cred 38 (**4.5x** Components) | `+10` RAM, `+25%` Upload, `+32%` RAM Recov, `+2.2/s` RAM Regen, `+45%` QH Dmg, `+90` HP, `+145` Armor, `+4` Int, `+12%` Crit | **Network Fracture** (`11 RAM`): Shuts down up to 32 devices and hits up to 12 hostiles in 30m with `Overload`, `Blind`, and `Cripple Movement` (`10%` HP backlash). |
| **Tier 4** | Lv. 50 / Cred 45 (**5.5x** Components) | `+13` RAM, `+32%` Upload, `+40%` RAM Recov, `+3.0/s` RAM Regen, `+60%` QH Dmg, `+120` HP, `+190` Armor, `+5` Int, `+16%` Crit | *(Elite Blackwall passives — 2 active skills in bar)* |
| **Tier 5** | Lv. 55 / Cred 50 (**7.0x** Components) | `+16` RAM, `+40%` Upload, `+50%` RAM Recov, `+4.0/s` RAM Regen, `+75%` QH Dmg, `+150` HP, `+240` Armor, `+6` Int, `+20%` Crit | **THE BLACKWALL** (`14 RAM`): Unleashes `BlackwallHack` + `Overload` across up to 15 hostiles in 35m, shuts down all devices, `+12` Max RAM / `+8` Int / `+4/s` RAM regen for 60s (`20%` HP backlash). |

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
- **Quests & Status**: Toggle **Allow Any Quest at Any Level / Order** (bypasses level gates, DollChip, Dog Eat Dog, 36h wait, and sequential quest order for freeform play/testing), use one-click **Start / Restart** buttons to launch any of the 3 quests immediately, check Joy Deck Bed Cred upgrade clearance, or replay an active quest objective. *(Your 1–3 unlocked signature cyberdeck skills sit directly in Cyberpunk's native `Tab` quickhack bar — scroll with Mouse Wheel and press `F` as normal, with zero extra HUD clutter.)*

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
- [Negotiable Affection](https://www.nexusmods.com/cyberpunk2077/mods/31612) *(gates Joy Deck ripperdoc upgrades via `na_bed_cred_level` — bypassable in DVRCF `F8` settings if playing standalone)*
- [Mordeak Technica - Joyware Line](https://www.nexusmods.com/cyberpunk2077/mods/33064) & **DollChip** *(optional companion integration for quickhack synergies and Joy Deck progression — safely degrades or can be bypassed in DVRCF if not installed)*
- [Cyber Engine Tweaks (CET)](https://www.nexusmods.com/cyberpunk2077/mods/107) *(only needed for optional console spawn commands)*

---

## Building & Installing (WolvenKit)

1. Open `MT.cpmodproj` in **WolvenKit**.
2. In the Project Explorer, right-click **both** raw JSON files and select **Import from JSON**:
   - `source/raw/mordeak_technica/localization/en-us/onscreens.json.json` → `source/archive/mordeak_technica/localization/en-us/onscreens.json`
   - `source/raw/mordeak_technica/journal/mordeak_quests.journal.json` → `source/archive/mordeak_technica/journal/mordeak_quests.journal`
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

- **Streamlined Native Quickhack-Bar Deck Skills & Always-On Passive Bonuses**: Trimmed each cyberdeck to **3 iconic signature active skills** (unlocked progressively at **T1 / T3 / T5**) integrated directly into Cyberpunk's native left-side `Tab` quickhack bar — zero extra HUD boxes covering the screen, only skills your equipped tier owns are shown, and native Mouse Wheel + `F` works out of the box — while converting all removed temporary buff skills into permanent scaling player bonuses (`+HP`, `+Armor`, `+Cool`/`+Int`, `+Mitigation`, `+Crit`, `-Detection`, `+RAM Regen`, `+Quickhack Damage`, and a permanent **5% → 35% Joy Deck vendor discount**).
- **Real 2.x Deck Skill Audit & Passive Stat Bonuses**: Audited all 28 built-in deck skills and 12 custom quickhacks against vanilla 2.x records — replaced 7 non-existent `BaseStatusEffect.*` IDs (`OverheatLevel4`, `Poisoned`, `DisableCyberwareAndCyberwareStatusEffects`, `MemoryWipeLevel2`, `PingLvl2MarkStatusEffect`, `SoMi_Q306_BlackwallHackUpload`, and `RevealInterrupted` trace clearing), replaced non-functional Joy Deck fluff (`Velvet Ropes` Jig-Jig facts / unhooked sell-price multiplier) with real Max Health, Armor, Mitigation Chance, and Crit Chance buffs, and added scaling passive Max Health, Armor, and Quickhack Damage bonuses to all 3 cyberdecks.
- **Native Quest Journal Integration**: Added all 3 deck unlock quests (**Valued Customer**, **Dark Relay**, and **Signal Beyond the Wall**) to Cyberpunk 2077's native **Side Jobs** Quest Journal (`J`) and HUD Quest Tracker via ArchiveXL (`mordeak_quests.journal`) and `MordeakQuestJournal`, with automatic save-load sync and live phase-by-phase objective tracking.
- **Native Scanner Integration, Unique `shardType` Slots & Custom Icons**: Added `ScriptedPuppetPS.GetAllChoices` matching so all 12 custom quickhacks (T2–T5) and all 28 built-in cyberdeck skills register cleanly on hackable enemies (fixing the `"No quickhacks installed in cyberware"` scanner message when slotting only Mordeak programs), assigned every quickhack its own unique `shardType` so any combination of Mordeak and vanilla quickhacks can be fitted simultaneously without conflicting or unequipping each other, and added custom neon scanner icons via `ChoiceCaptionIconPart_Record`.
- **Clean TweakXL Record Loading**: Fixed vanilla base references across `decks.yaml`, `deck_skills.yaml`, `quickhacks.yaml`, and `quest_and_world.yaml` (`QuickHack.PingHack`, `QuickHack.CyberwareMalfunctionHack`, `Interactions.WeaponMalfunctionHack`, `Items.GenericJunkItem1`, `Character.arasaka_netrunner_netrunner2_yukimura_ma_rare`, and quoted TweakDB flats), restoring all 19 previously dropped built-in deck skills, Chrome Tax (T2–T5), and Net/Black Deck quest spawns.
- **Tiered Quickhack Rebalance & RAM Scaling**: Reworked all 12 quickhacks to unlock abilities progressively from Tier 2 → Tier 5 with per-tier card/scanner descriptions (no inherited vanilla descriptions), tier-scaled RAM costs, a hard RAM floor (`>= 1` RAM so hacks never grant RAM), and per-NPC loot limits on Skim Ledger and Chrome Tax.
- **2.0+ Cyberdeck Cards, Upgrade Costs & Detection**: Updated all 3 decks to Cyberpunk 2.0+ `Advanced*` chassis with accurate card stats/abilities, higher ripperdoc upgrade component multipliers (`1.75x–3.25x` Joy, `2.0x–4.25x` Net, `3.5x–7.0x` Black), seed-agnostic Joy Deck tier detection for upgraded Tier 2+ decks, and a Codeware 3D interactive delivery parcel (`[F] Open Parcel`, despawns after opening).

---

## Author & Version
- **Author**: Historic / Mordeak Technica Development Team
- **Version**: 1.0.0
