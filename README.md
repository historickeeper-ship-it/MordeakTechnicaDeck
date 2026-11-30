# Mordeak Technica Deck

A Cyberpunk 2077 (v2.0+) gameplay mod introducing the **Mordeak Technica** black-market cyberware ecosystem: **3 upgradeable Tier 1–5 cyberdecks** with **28 tier-unlocked abilities**, **12 custom quickhacks** with cyberware synergies, a timed **H10 apartment delivery quest**, **world quickhack caches**, **vendor & ripperdoc integration**, and full in-game configuration through **Redscript Configuration Framework (DVRCF)**.

---

## Core Features

- **3 Custom Cyberdecks (Tier 1 → Tier 5)**: Upgradeable natively at ripperdocs from **Tier 1 (Common)** to **Tier 5 (Legendary)**, automatically unlocking new abilities at every tier.
- **28 Active Deck Skills**: Triggerable directly in-game through the DVRCF menu (`F8`), with crosshair auto-targeting, cooldowns, RAM costs, neural backlash, and vendor economy hooks.
- **12 Custom Quickhacks**: Slottable quickhack programs integrated into Cyberpunk 2077's native scanner with cyberware synergies (*Velvet Touch*, *NeverLock*, *RawDog*, *SmoothSkin*) and quickhack combos.
- **"Valued Customer" Delivery Quest (Joy Deck)**: Tracks *DollChip* installation, waits 3 in-game days, dispatches a courier to V's H10 apartment with a live world mappin, and delivers the Tier 1 **Joy Deck**, 500 Eddies, and Street Cred XP.
- **"Signal Beyond the Wall" Unlock Quest (Black Deck)**: Triggers automatically once **`[Dog Eat Dog]`** (`q301`) enters your Quest Journal. A rogue AI (**ECHO-09**) texts V to hack **4 access points** across Night City (Kabuki Market → Jig-Jig Street → Rancho Coronado → Pacifica Coastview), sending the next clue after each breach until pinpointing rogue broker **Vektor Vance** to kill and loot for the **Tier 1 Black Deck**.
- **48 World Quickhack Caches**: Collectible quickhack shards scattered across all **6 Night City districts** (Watson, Westbrook, City Center, Heywood, Santo Domingo, Pacifica), the **Badlands**, and **Dogtown** with 75m proximity loot mappins, Street Cred milestone tracking, and save-game persistence.
- **Night City Vendors & Ripperdocs**: Stock injected via TweakXL into Kabuki & Japantown netrunners and 8 Night City ripperdocs, with level-scaled dynamic quickhack pricing and Street Cred collection milestones.
- **Companion Mod Integration**: Syncs with *Negotiable Affection* (`JoyBedCredLevel`) and *DollChip* (`mordeak_dollchip_installed`), while remaining fully playable standalone via DVRCF settings.

---

## Cyberdecks & Tier-Unlocked Skills

Each deck starts at **Tier 1 (Common)** and upgrades through **Tier 2 (Uncommon)**, **Tier 3 (Rare)**, **Tier 4 (Epic)**, and **Tier 5 (Legendary)** at any ripperdoc. Skills unlock automatically when your equipped deck reaches the corresponding tier (or immediately in **Creative** difficulty mode).

### 1. Joy Deck (`Items.Mordeak_JoyDeck`)
*Playstyle: Social, Charm, Stealth & Economy — aligned with [Mordeak Technica - Joyware Line](https://www.nexusmods.com/cyberpunk2077/mods/33064). Joy Deck upgrades must be installed **at a ripperdoc** and are gated by **Bed Cred** from [Negotiable Affection](https://www.nexusmods.com/cyberpunk2077/mods/31612) (**Tier 2**: Bed Cred 2, **Tier 3**: Bed Cred 4, **Tier 4**: Bed Cred 7, **Tier 5**: Bed Cred 10). Mordeak Technica texts you when a new tier is authorized and reminds you to visit a chop-doc. Bypass the Bed Cred gate anytime in `F8` settings (**Require Bed Cred for Joy Deck Ripper Upgrades** / **Enable Negotiable Affection Integration** / **Enforce Requirements**).*

| Deck Tier | Skill | Effect |
| --- | --- | --- |
| **Tier 1** | **Sweet Talk** | `+3 Cool` for dialogue checks and `0.80x` visibility for 30s. |
| **Tier 1** | **Velvet Voice** | Calms target NPC out of combat, applies `Blind`, and grants `+5 Cool` for 30s. |
| **Tier 2** | **Negotiable Terms** | `20%` cheaper vendor purchases and `20%` higher sell prices for 120s. |
| **Tier 2** | **Charm Offensive** | Turns up to 10 nearby non-boss NPCs within 15m Friendly & Relaxed for 15s. |
| **Tier 3** | **Velvet Ropes** | Sets Jig-Jig VIP facts, reduces visibility by `85%`, and grants `+5 Cool` for 60s. |
| **Tier 3** | **Heart Stopper** | Converts a non-boss target NPC into a devoted ally fighting alongside V for 30s. |
| **Tier 4** | **Desire Machine** | `+50%` sell/payout value for 120s and grants `+150` Street Cred XP. |
| **Tier 4** | **Pure Joy** | Full emotional override: drops non-boss target out of combat and pacifies them non-lethally. |
| **Tier 5** | **Negotiable Fate** | Temporarily raises all 5 Attributes to `20` for 60s (unlocking every attribute dialogue check) and calms up to 12 nearby hostiles within 20m. |

### 2. Net Deck (`Items.Mordeak_NetDeck`)
*Playstyle: Precision Netrunning, Stealth Breach & Network Control (consumes RAM).*

| Deck Tier | Skill | RAM | Effect |
| --- | --- | --- | --- |
| **Tier 1** | **Scan Network** | 1 | Pings up to 24 NPCs and 24 devices within 25m through walls. |
| **Tier 1** | **Quick Intrusion** | 1 | `+4 Intelligence` and `+2.0/s` in-combat RAM regeneration for 30s. |
| **Tier 2** | **Full System Dump** | 2 | Extracts `350` Eddies + 2 Epic quickhack components and disables target (Memory Wipe / Device Off). |
| **Tier 2** | **Cascading Quickhack** | 2 | `-2` RAM cost reduction and `+2.0/s` RAM regeneration for 60s. |
| **Tier 3** | **Netrunner Mastery** | 3 | `+6` Max RAM, `+5 Intelligence`, and `+2.5/s` combat RAM regeneration for 60s. |
| **Tier 3** | **Silent Breach** | 2 | Clears active trace on V, `0.25x` visibility for 30s, and silently disables target device or wipes NPC memory. |
| **Tier 4** | **Phantom Trace** | 3 | Wipes trace on V, drops up to 20 enemies in 25m out of combat, and lowers visibility for 60s. |
| **Tier 4** | **Multi-Quickhack** | 4 | Uploads `Overheat` + `Weapon Glitch` + `Cripple Movement` to target NPC and refunds `2` RAM. |
| **Tier 5** | **Network Ghost** | 5 | Clears trace, powers off up to 30 devices in 25m, and grants `0.05x` visibility for 45s. |
| **Tier 5** | **Total System Control** | 6 | Converts nearby turrets/cameras (`SensorDevice`) in 20m to friendly, powers off hazards, and grants `+10` Max RAM + `-3` RAM cost for 60s. |

### 3. Black Deck (`Items.Mordeak_BlackDeck`)
*Playstyle: Rogue AI, Black ICE & Network Warfare (high-danger abilities inflict non-lethal neural HP backlash). To prevent early-game power spikes, Black Deck upgrades carry **3x–6x crafting component costs** and strict **Level + Street Cred** gates at ripperdocs (bypassed in Creative mode).*

| Deck Tier | Upgrade Gate (Cost Mult) | Skill | Danger | Effect |
| --- | --- | --- | --- | --- |
| **Tier 1** | Lv. 20 / Cred 20 (Quest Loot) | **Black ICE** | 2 | Deploys `Overload` + `Overheat` on target NPC (or powers off device) and grants `+4 Intelligence` for 15s. |
| **Tier 1** | Lv. 20 / Cred 20 (Quest Loot) | **Viral Attack** | 3 | Injects `Contagion` on target and spreads to up to 6 hostiles within 15m (`5%` HP backlash). |
| **Tier 2** | Lv. 30 / Cred 30 (**3x** Components) | **Corruption Spread** | 4 | Blinds & weapon-glitches up to 10 hostiles and powers off up to 24 devices within 20m. |
| **Tier 2** | Lv. 30 / Cred 30 (**3x** Components) | **Killer Application** | 5 | Applies `Cyberware Malfunction` + `Overload` (+ `System Collapse` on non-bosses), or powers off target device. |
| **Tier 3** | Lv. 40 / Cred 38 (**4x** Components) | **Netrunner Hunt** | 4 | Pings 40m radius, strikes up to 6 hostiles with `Overload` + `Overheat`, and grants `+4/s` combat RAM regen + `+5 Int` for 60s. |
| **Tier 3** | Lv. 40 / Cred 38 (**4x** Components) | **Data Theft** | 3 | Siphons `500–2500` Eddies (scaled by nearby hostiles & devices in 20m) + 1 Legendary quickhack component. |
| **Tier 4** | Lv. 48 / Cred 45 (**5x** Components) | **Suicide Run ICE** | 6 | Unleashes `Overload` + `Overheat` + `System Collapse` on target non-boss (`15%` HP backlash). |
| **Tier 4** | Lv. 48 / Cred 45 (**5x** Components) | **Network Fracture** | 7 | Shuts down up to 32 devices and hits up to 12 hostiles in 30m with `Overload`, `Blind`, and `Cripple Movement` (`10%` HP backlash). |
| **Tier 5** | Lv. 55 / Cred 50 (**6x** Components) | **THE BLACKWALL** | 10 | Unleashes `BlackwallHack` + `Overload` across up to 15 hostiles in 35m, shuts down all devices, grants `+12` Max RAM / `+8 Int` / `+4/s` RAM regen for 60s, and permanently marks `mordeak_blackwall_liberated = 1` (`20%` HP backlash). |

---

## 12 Custom Quickhacks & Cyberware Synergies

> *Not ready to part with your favorite stock chrome, valued customer? Every Mordeak Technica quickhack is **fully plug-and-play with any default or vanilla cyberdeck** — slip our Joyware programs straight into the deck you already wear and let the velvet do the talking.*

Available as slottable quickhack programs (`Items.Mordeak_*Program`) at **Kabuki Netrunners** (`Vendors.wat_kab_netrunner_01`), **Japantown / Jig-Jig Street Netrunners** (`Vendors.wbr_jpn_netrunner_01`), and as **48 collectible world caches** spanning Watson, Westbrook, City Center, Heywood, Santo Domingo, Pacifica, the Badlands, and Dogtown (6 caches per region, with 75m proximity loot mappins).

| Quickhack | Category | Rarity | RAM | Effect & Synergy |
| --- | --- | --- | --- | --- |
| **Phantom Pulse** | Covert | Uncommon | 1 | Auditory panic distraction (`Blind` + combat drop). **NeverLock**: spreads to up to 5 enemies in 10m. |
| **Skim Ledger** | Covert | Rare | 2 | Silently siphons `35%` of target's scaled Eddies without alert. **Velvet Touch**: `+50%` payout. Sets up **Chrome Tax** combo. |
| **Dead-Zone Ping** | Covert | Rare | 2 | Pings NPCs & devices within 30m and masks V (`0.15x` visibility, 10s). **NeverLock**: extends range to 45m. |
| **Siphon Charge** | Combat | Rare | 2 | Glitches weapon, drains `35%` target stamina, restores `+4` RAM & `+20%` HP. **RawDog**: `+4 Body` melee boost for 10s. |
| **Dollhouse Loop** | Control | Rare | 3 | `Memory Wipe` + `Blind` + `Cripple Movement`. **NeverLock**: stealth cloak & `+5 Cool` for 15s. |
| **Black-Market Spoof** | Utility | Rare | 3 | Tags non-boss target as stolen Arasaka tech (`Madness`). **SmoothSkin**: `0.15x` visibility for 20s. |
| **Chrome Tax** | Utility | Epic | 3 | `Cyberware Malfunction` + `Cripple Movement` + 2 Epic crafting components. **Skim Ledger Combo**: doubles components & awards `+400` Eddies. |
| **Friction Burn** | Combat | Epic | 4 | Thermal + Chemical DoT (`Overheat` + `Poisoned`) + `Weapon Glitch`. **RawDog**: `+100%` Thermal & Chemical resistance for 8s. |
| **Bad Batch** | Combat | Epic | 4 | Spreads `Blind`, `Weapon Glitch`, and `Contagion` within 6m (up to 8 targets). **SmoothSkin / RawDog**: `+25%` speed & stamina restore per target. |
| **Velvet Locking** | Control | Epic | 4 | Non-lethal freeze (`Cripple Movement` + `Memory Wipe`). **Velvet Touch**: adds `Blind` & `0.20x` visibility for silent grab setup. |
| **Alibi Spoof** | Covert | Legendary | 5 | Halts active netrunner trace, resets up to 24 enemies in 50m to `Relaxed` + `Memory Wipe`. **NeverLock**: pings nearby enemies. |
| **Blackout Tab** | Control | Legendary | 6 | Non-lethal memory-wiped knockout (`Unconscious`, excludes bosses). **Velvet Touch**: `0.35x` visibility for 15s. |

- **Complete Quickhack Suite (`Items.Mordeak_QuickhackSuite_Complete`)**: Sold at Japantown Netrunners (50,000 Eddies base); unpacks all 12 programs.
- **Collection Milestones**: Acquiring your first Mordeak quickhack grants `+75` Street Cred XP; collecting all 12 grants `+500` Street Cred XP.

---

## Vendors, Ripperdocs & Quest

- **8 Supported Ripperdocs**: Fingers (Japantown), Charles Bucks (Kabuki), West Wind Estate (Pacifica), Nomad Camp (Badlands), Arroyo (Santo Domingo), Wellsprings (Heywood), Downtown (City Center), and EBM Petrochem Stadium (Dogtown). High-tier clinics stock the **Net Deck**, while the **Tier 1 Black Deck** is unlocked via the *"Signal Beyond the Wall"* quest.
- **Dynamic Quickhack Pricing**: Scales by character level (`1.30x` under Lv.15, `1.15x` Lv.15–19, `1.00x` Lv.20–24, `0.85x` at Lv.25+) multiplied by your DVRCF Cost Multiplier.
- **"Valued Customer" Quest (Joy Deck)**: Triggered after installing the Mordeak *DollChip* (or automatically when DollChip integration is disabled in settings). Wait 3 in-game days for the Mordeak Technica dispatch, then 2 in-game hours for courier arrival, and follow the H10 Apartment mappin to claim your **Joy Deck**, `500` Eddies, and `100` Street Cred XP.
- **"Signal Beyond the Wall" Quest (Black Deck)**: Starts automatically once **`[Dog Eat Dog]`** (`q301`) appears in your Quest Journal:
  1. Receive an encrypted text from rogue AI **ECHO-09** pointing you to **Kabuki Market (Watson)**.
  2. Hack an access point at each of **4 locations** (*Kabuki Market → Jig-Jig Street → Rancho Coronado Substation → Pacifica Coastview*); after each breach, ECHO-09 texts the decoded clue and marks the next location.
  3. After the 4th breach, ECHO-09 locks onto **Vektor Vance // Rogue Broker** at the **Coastview Pier Lot (Pacifica)**.
  4. Eliminate Vance and loot the **Tier 1 Black Deck** (`Items.Mordeak_BlackDeck`) directly off his body (`+250` Street Cred XP; upgradeable to Tier 5 at ripperdocs). Use **Replay ECHO-09 Quest Clue** in the DVRCF **Black Deck** tab anytime to re-read your current clue.

---

## In-Game Configuration (DVRCF)

Press **`F8`** in-game to open the **Redscript Configuration Framework** hub and select **Mordeak Technica Deck**:

- **General**: Toggle mod, debug/verbose logging, performance mode, and Reset Defaults button.
- **Progression**: Choose difficulty presets (**Default**, **Hardcore**, **Casual**, **Creative**), tune Eddie Cost & Bed Cred multipliers, and toggle requirement enforcement.
- **Rippers & Features**: Configure ripperdoc location rules, *Valued Customer* quest, *Negotiable Affection* sync, and *DollChip* integration.
- **UI & Notifications**: Toggle notifications, style (*Text Message*, *Notification*, *Silent*), HUD position, opacity, and theme.
- **Joy Deck / Net Deck / Black Deck Tabs**: Activate any unlocked deck skill directly from the menu (single-target skills automatically target the NPC or device under your crosshair).

---

## Requirements

### Required
- **Cyberpunk 2077** v2.0+ **+ Phantom Liberty DLC** *(required for Black Deck base/Blackwall, `[Dog Eat Dog]` quest trigger, Level 55 cap, and Dogtown locations)*
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380)
- [ArchiveXL](https://www.nexusmods.com/cyberpunk2077/mods/4198)
- [TweakXL](https://www.nexusmods.com/cyberpunk2077/mods/4197)
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511)
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780)
- [Input Loader](https://www.nexusmods.com/cyberpunk2077/mods/4575)
- [RedFunctions](https://www.nexusmods.com/cyberpunk2077/mods/32312) *(required by DVRCF v3.0+)*
- [Redscript Configuration Framework (DVRCF)](https://www.nexusmods.com/cyberpunk2077/mods/30726)

### Optional Integrations
- [NightlyNow Core](https://www.nexusmods.com/cyberpunk2077/mods/28966) *(recommended — adds real in-game phone SMS contacts for **Mordeak Technica** and **ECHO-09** with push popups, persistent message threads, and interactive replies; automatically falls back to native HUD notifications if not installed)*
- [Negotiable Affection](https://www.nexusmods.com/cyberpunk2077/mods/31612) *(gates Joy Deck ripperdoc upgrades via `JoyBedCredLevel` — bypassable in DVRCF `F8` settings if playing standalone)*
- [Mordeak Technica - Joyware Line](https://www.nexusmods.com/cyberpunk2077/mods/33064) & **DollChip** *(triggers DollChip quest prerequisite and Velvet Touch / NeverLock / RawDog / SmoothSkin quickhack synergies — all safely degrade or can be bypassed in DVRCF if not installed)*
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

-- Spawn Complete Quickhack Suite Bundle
Game.AddToInventory("Items.Mordeak_QuickhackSuite_Complete", 1)
```

---

## Author & Version
- **Author**: Historic / Mordeak Technica Development Team
- **Version**: 1.0.0
