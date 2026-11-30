// Mordeak Technica Deck - Redscript Configuration Framework (DVRCF) Integration
// Nexus Mods #30726: Redscript Configuration Framework by DigitalVixen
// Persisted automatically by DVRCF to: r6\storages\RedscriptConfigFramework\MordeakTechnicaDeck.json

module MordeakTechnica.Settings

import RedscriptConfigFramework.*
import RedscriptConfigFramework.Api3_2_1.*
import MordeakTechnica.Decks.Joy.*
import MordeakTechnica.Decks.JoyRipper.*
import MordeakTechnica.Decks.Net.*
import MordeakTechnica.Decks.Black.*
import MordeakTechnica.Quests.NetDeck.*
import MordeakTechnica.Quests.BlackDeck.*

public enum MordeakPerformanceMode {
  Low = 0,
  Balanced = 1,
  High = 2
}

public enum MordeakNotificationStyle {
  TextMessage = 0,
  Notification = 1,
  Silent = 2
}

public enum MordeakDifficultyProfile {
  Default = 0,
  Hardcore = 1,
  Casual = 2,
  Creative = 3
}

public enum MordeakHudPosition {
  TopLeft = 0,
  TopRight = 1,
  BottomLeft = 2,
  BottomRight = 3
}

public enum MordeakUiTheme {
  Dark = 0,
  NeonMagenta = 1,
  CyanTerminal = 2
}

// ==============================================================================
// RUNTIME SETTINGS SYSTEM
// ==============================================================================

public class MordeakDeckSettings extends ScriptableSystem {
  // Core
  public let enabled: Bool = true;
  public let debugMode: Bool = false;
  public let verboseLogging: Bool = false;
  public let performanceMode: MordeakPerformanceMode = MordeakPerformanceMode.Balanced;

  // Progression & Currency
  public let difficultyProfile: MordeakDifficultyProfile = MordeakDifficultyProfile.Default;
  public let autoUnlockLevels: Bool = true;
  public let requireBedCredForUnlock: Bool = true;
  public let allowLevelPurchase: Bool = true;
  public let costMultiplier: Float = 1.0;
  public let bedCredRequirementMultiplier: Float = 1.0;
  public let enforceRequirements: Bool = true;

  // Rippers & Features
  public let enableAllRippers: Bool = true;
  public let showUnavailableLevels: Bool = true;
  public let enforceLocationRequirements: Bool = true;
  public let enableQuestIntegration: Bool = true;
  public let enableNetDeckQuest: Bool = true;
  public let enableBlackDeckQuest: Bool = true;
  public let enableNegotiableAffectionIntegration: Bool = true;
  public let enableDollChipIntegration: Bool = true;

  // UI & Notifications
  public let showUnlockNotifications: Bool = true;
  public let notificationStyle: MordeakNotificationStyle = MordeakNotificationStyle.TextMessage;
  public let hudPosition: MordeakHudPosition = MordeakHudPosition.TopRight;
  public let hudOpacity: Float = 1.0;
  public let showLevelProgressBar: Bool = true;
  public let uiTheme: MordeakUiTheme = MordeakUiTheme.Dark;

  private let m_registeredWithDVRCF: Bool = false;

  public static func Get(game: GameInstance) -> ref<MordeakDeckSettings> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Settings.MordeakDeckSettings") as MordeakDeckSettings;
  }

  private func OnAttach() -> Void {
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
  }

  private func OnDetach() -> Void {
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.UnregisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.m_registeredWithDVRCF = false;
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() || this.m_registeredWithDVRCF {
      return;
    }

    let provider = new MordeakDeckConfigProvider();
    provider.Init(this, this.GetGameInstance());

    DVRCF.Register(
      this.GetGameInstance(),
      "MordeakTechnicaDeck",
      "Mordeak Technica Deck",
      "Configure Mordeak Technica cyberdecks, quickhacks, ripperdocs, and Negotiable Affection progression.",
      provider
    );

    this.m_registeredWithDVRCF = true;
  }

  public func ApplyDifficultyProfile(profile: MordeakDifficultyProfile) -> Void {
    this.difficultyProfile = profile;
    switch profile {
      case MordeakDifficultyProfile.Hardcore:
        this.costMultiplier = 1.5;
        this.bedCredRequirementMultiplier = 1.3;
        this.enforceRequirements = true;
        break;
      case MordeakDifficultyProfile.Casual:
        this.costMultiplier = 0.7;
        this.bedCredRequirementMultiplier = 0.8;
        this.enforceRequirements = true;
        break;
      case MordeakDifficultyProfile.Creative:
        this.costMultiplier = 0.0;
        this.bedCredRequirementMultiplier = 0.0;
        this.enforceRequirements = false;
        break;
      default:
        this.costMultiplier = 1.0;
        this.bedCredRequirementMultiplier = 1.0;
        this.enforceRequirements = true;
        break;
    }
  }

  public func ResetToDefaults() -> Void {
    this.enabled = true;
    this.debugMode = false;
    this.verboseLogging = false;
    this.performanceMode = MordeakPerformanceMode.Balanced;

    this.difficultyProfile = MordeakDifficultyProfile.Default;
    this.autoUnlockLevels = true;
    this.requireBedCredForUnlock = true;
    this.allowLevelPurchase = true;
    this.costMultiplier = 1.0;
    this.bedCredRequirementMultiplier = 1.0;
    this.enforceRequirements = true;

    this.enableAllRippers = true;
    this.showUnavailableLevels = true;
    this.enforceLocationRequirements = true;
    this.enableQuestIntegration = true;
    this.enableNetDeckQuest = true;
    this.enableBlackDeckQuest = true;
    this.enableNegotiableAffectionIntegration = true;
    this.enableDollChipIntegration = true;

    this.showUnlockNotifications = true;
    this.notificationStyle = MordeakNotificationStyle.TextMessage;
    this.hudPosition = MordeakHudPosition.TopRight;
    this.hudOpacity = 1.0;
    this.showLevelProgressBar = true;
    this.uiTheme = MordeakUiTheme.Dark;
  }
}

// ==============================================================================
// DVRCF CONFIGURATION PROVIDER
// ==============================================================================

public class MordeakDeckConfigProvider extends DVRCF_Provider {
  private let m_settings: wref<MordeakDeckSettings>;
  private let m_game: GameInstance;

  public func Init(settings: ref<MordeakDeckSettings>, game: GameInstance) -> Void {
    this.m_settings = settings;
    this.m_game = game;
  }

  public func BuildSchema() -> ref<DVRCF_Schema> {
    let perfOptions: array<String> = ["Low", "Balanced", "High"];
    let profileOptions: array<String> = ["Default", "Hardcore", "Casual", "Creative"];
    let notifOptions: array<String> = ["Text Message", "Notification", "Silent"];
    let hudPosOptions: array<String> = ["Top Left", "Top Right", "Bottom Left", "Bottom Right"];
    let themeOptions: array<String> = ["Dark", "Neon Magenta", "Cyan Terminal"];

    return DVRCF_SchemaBuilder.New("Mordeak Technica Deck")
      .Tab("General")
        .Section("Core")
          .Toggle("enabled", "Enable Mod")
          .Tip("Toggle Mordeak Technica Deck systems on or off.")
          .Toggle("debug_mode", "Debug Mode")
          .Tip("Enable diagnostic logging for Mordeak Technica systems.")
          .Toggle("verbose_logging", "Verbose Logging")
          .Tip("Log detailed progression, synergy, and ripperdoc events.")
          .Dropdown("performance_mode", "Performance Mode", perfOptions)
          .Tip("Controls background polling and update overhead.")
        .Section("Maintenance")
          .Button("reset_defaults", "Reset All Settings to Defaults")
          .Tip("Restore every Mordeak Technica Deck setting to its default value.")
      .Tab("Progression")
        .Section("Difficulty & Scaling")
          .Dropdown("difficulty_profile", "Difficulty Profile", profileOptions)
          .Tip("Preset multiplier profile for upgrade costs and Bed Cred requirements.")
          .Slider("cost_multiplier", "Eddie Cost Multiplier", 0.0, 3.0, 0.1, false)
          .Tip("Multiplier applied to Eddie costs for deck upgrades.")
          .Slider("bed_cred_multiplier", "Bed Cred Requirement Multiplier", 0.0, 2.0, 0.1, false)
          .Tip("Multiplier applied to Negotiable Affection Bed Cred level gates.")
        .Section("Unlock Rules")
          .Toggle("auto_unlock_levels", "Send Mordeak Upgrade Reminder Texts")
          .Tip("Send Mordeak Technica reminder texts when your Negotiable Affection Bed Cred unlocks a new Joy Deck tier at ripperdocs (2 / 4 / 7 / 10).")
          .Toggle("require_bed_cred", "Require Bed Cred for Joy Deck Ripper Upgrades")
          .Tip("When ON, upgrading the Joy Deck at ripperdocs requires Negotiable Affection Bed Cred (T2: 2, T3: 4, T4: 7, T5: 10). Turn OFF to bypass and upgrade freely at ripperdocs.")
          .Toggle("allow_level_purchase", "Allow Level Purchase")
          .Tip("Allow purchasing Joy Deck upgrades with Eddies at ripperdocs.")
          .Toggle("enforce_requirements", "Enforce Requirements")
          .Tip("Enforce level, Bed Cred, and prerequisite checks (disable to bypass all gates for Creative play).")
      .Tab("Rippers & Features")
        .Section("Ripperdocs")
          .Toggle("enable_all_rippers", "Enable All Supported Rippers")
          .Tip("Allow all 8 supported Night City ripperdocs to install Joy Deck upgrades.")
          .Toggle("show_unavailable_levels", "Show Unavailable Upgrade Tiers")
          .Tip("Display locked Joy Deck tiers with their missing requirements.")
          .Toggle("enforce_location_reqs", "Enforce Ripper Location Requirements")
          .Tip("Require specific districts/rippers for higher-tier upgrades.")
        .Section("Integrations")
          .Toggle("enable_quest", "Enable Joy Deck Unlock Quest")
          .Tip("Enables the narrative quest that unlocks the Tier 1 Joy Deck.")
          .Toggle("enable_net_quest", "Enable Net Deck Unlock Quest")
          .Tip("Enables the narrative quest that unlocks the Tier 1 Net Deck.")
          .Toggle("enable_black_quest", "Enable Black Deck Unlock Quest")
          .Tip("Enables the narrative quest that unlocks the Tier 1 Black Deck.")
          .Toggle("enable_na", "Enable Negotiable Affection Integration")
          .Tip("Sync Bed Cred progression with the Negotiable Affection mod.")
          .Toggle("enable_dollchip", "Enable DollChip Integration")
          .Tip("Track Mordeak Technica DollChip installation and synergies.")
      .Tab("UI & Notifications")
        .Section("Notifications")
          .Toggle("show_unlock_notifications", "Show Unlock Notifications")
          .Tip("Notify the player when new Joy Deck tiers become available.")
          .Dropdown("notification_style", "Notification Style", notifOptions)
          .Tip("Choose between Mordeak SMS messages, HUD notifications, or silent unlocks.")
        .Section("HUD & Theme")
          .Dropdown("hud_position", "HUD Position", hudPosOptions)
          .Tip("Screen corner used for the Joy Deck progression HUD.")
          .Slider("hud_opacity", "HUD Opacity", 0.1, 1.0, 0.05, false)
          .Tip("Transparency of the Joy Deck HUD overlay.")
          .Toggle("show_progress_bar", "Show Level Progress Bar")
          .Tip("Display the Bed Cred / Joy Deck progress bar on the HUD.")
          .Dropdown("ui_theme", "UI Theme", themeOptions)
          .Tip("Color palette used by Mordeak Technica UI elements.")
      .Tab("Joy Deck")
        .Section("Bed Cred Ripper Upgrade Status (Negotiable Affection)")
          .Button("joy_bedcred_status", "Check Bed Cred Upgrade Status (Mordeak Text)")
          .Tip("Sends a Mordeak Technica text showing whether your Joy Deck is cleared for its next ripperdoc upgrade (T2: Cred 2, T3: Cred 4, T4: Cred 7, T5: Cred 10).")
        .Section("Tier 1 (Common) - Street-Level Charm")
          .Button("joy_sweet_talk", "Activate: Sweet Talk (+3 Cool, Stealth)")
          .Tip("Unlocks at Tier 1 Joy Deck. Boosts Cool (+3) for dialogue checks and lowers detection speed for 30s.")
          .Button("joy_velvet_voice", "Activate: Velvet Voice (Calm Target +5 Cool)")
          .Tip("Unlocks at Tier 1 Joy Deck. Calms targeted NPC out of combat, dazes them, and boosts Cool (+5) for 30s.")
        .Section("Tier 2 (Uncommon) - Professional Negotiation")
          .Button("joy_negotiable_terms", "Activate: Negotiable Terms (20% Vendor Bonus)")
          .Tip("Unlocks at Tier 2 Joy Deck. 20% cheaper vendor buys and 20% higher sell prices for 120s.")
          .Button("joy_charm_offensive", "Activate: Charm Offensive (15m Mass Charm)")
          .Tip("Unlocks at Tier 2 Joy Deck. Turns up to 10 nearby NPCs within 15m Friendly and Relaxed for 15s.")
        .Section("Tier 3 (Rare) - VIP & Loyalty")
          .Button("joy_velvet_ropes", "Activate: Velvet Ropes (VIP Facts & Stealth)")
          .Tip("Unlocks at Tier 3 Joy Deck. Sets Jig-Jig VIP facts and reduces V's visibility by 85% for 60s.")
          .Button("joy_heart_stopper", "Activate: Heart Stopper (30s Ally)")
          .Tip("Unlocks at Tier 3 Joy Deck. Converts targeted non-boss NPC into a devoted ally fighting for V for 30s.")
        .Section("Tier 4 (Epic) - Elite Joyware")
          .Button("joy_desire_machine", "Activate: Desire Machine (+50% Sell & Cred)")
          .Tip("Unlocks at Tier 4 Joy Deck. Boosts sell prices by +50% for 120s and grants Street Cred XP.")
          .Button("joy_pure_joy", "Activate: Pure Joy (Non-Lethal Override)")
          .Tip("Unlocks at Tier 4 Joy Deck. Drops targeted non-boss NPC out of combat and pacifies them non-lethally.")
        .Section("Tier 5 (Legendary) - Joyware Mastery")
          .Button("joy_negotiable_fate", "Activate: Negotiable Fate (All Attributes 20)")
          .Tip("Unlocks at Tier 5 Joy Deck. Temporarily raises all 5 Attributes to 20 for 60s and pacifies nearby hostiles.")
      .Tab("Net Deck")
        .Section("Unlock Quest")
          .Button("net_quest_status", "Replay Active Quest Objective")
          .Tip("Re-displays your latest Net Deck quest text and active objective.")
        .Section("Tier 1 (Common) - Basic Hacking")
          .Button("net_scan_network", "Activate: Scan Network (1 RAM)")
          .Tip("Unlocks at Tier 1 Net Deck. Pings and reveals all NPCs and devices within 25m through walls.")
          .Button("net_quick_intrusion", "Activate: Quick Intrusion (1 RAM)")
          .Tip("Unlocks at Tier 1 Net Deck. Boosts Intelligence (+4) and in-combat RAM regen (+2.0/s) for 30s.")
        .Section("Tier 2 (Uncommon) - System Breach")
          .Button("net_full_system_dump", "Activate: Full System Dump (2 RAM)")
          .Tip("Unlocks at Tier 2 Net Deck. Extracts eddies & epic quickhack components from target and takes it offline.")
          .Button("net_cascading_quickhack", "Activate: Cascading Quickhack (2 RAM)")
          .Tip("Unlocks at Tier 2 Net Deck. Reduces quickhack RAM cost (-2) and boosts RAM regen for 60s.")
        .Section("Tier 3 (Rare) - Professional Netrunning")
          .Button("net_netrunner_mastery", "Activate: Netrunner Mastery (3 RAM)")
          .Tip("Unlocks at Tier 3 Net Deck. Grants +6 Max RAM, +5 Intelligence, and +2.5/s combat RAM regen for 60s.")
          .Button("net_silent_breach", "Activate: Silent Breach (2 RAM)")
          .Tip("Unlocks at Tier 3 Net Deck. Clears trace on V, lowers visibility, and disables target device or wipes NPC memory.")
        .Section("Tier 4 (Epic) - Elite Hacking")
          .Button("net_phantom_trace", "Activate: Phantom Trace (3 RAM)")
          .Tip("Unlocks at Tier 4 Net Deck. Wipes active trace on V and drops enemies within 25m out of combat.")
          .Button("net_multi_quickhack", "Activate: Multi-Quickhack (4 RAM)")
          .Tip("Unlocks at Tier 4 Net Deck. Uploads Overheat + Weapon Glitch + Cripple Movement on target NPC and refunds 2 RAM.")
        .Section("Tier 5 (Legendary) - Netrunner Mastery")
          .Button("net_network_ghost", "Activate: Network Ghost (5 RAM)")
          .Tip("Unlocks at Tier 5 Net Deck. Powers off all devices in 25m, clears traces, and grants 0.05x visibility for 45s.")
          .Button("net_total_system_control", "Activate: Total System Control (6 RAM)")
          .Tip("Unlocks at Tier 5 Net Deck. Turns sensors friendly / powers off hazards within 20m and grants +10 Max RAM for 60s.")
      .Tab("Black Deck")
        .Section("Unlock Quest")
          .Button("black_quest_clue", "Replay Active Quest Objective")
          .Tip("Re-displays your latest Black Deck quest text and active objective.")
        .Section("Tier 1 (Common, Lv.35 / Cred 20) - Aggressive ICE")
          .Button("black_black_ice", "Activate: Black ICE (Danger 2)")
          .Tip("Unlocks at Tier 1 Black Deck (Lv.35 / Street Cred 20). Deploys Overload + Overheat on target and grants +4 Intelligence for 15s.")
          .Button("black_viral_attack", "Activate: Viral Attack (Danger 3)")
          .Tip("Unlocks at Tier 1 Black Deck (Lv.35 / Street Cred 20). Injects Contagion on target and spreads to up to 6 hostiles (5% HP backlash).")
        .Section("Tier 2 (Uncommon, Lv.40 / Cred 30, 3x Upgrade Cost) - Rogue Code")
          .Button("black_corruption_spread", "Activate: Corruption Spread (Danger 4)")
          .Tip("Unlocks at Tier 2 Black Deck (Lv.40 / Street Cred 30). Blinds & weapon-glitches up to 10 hostiles and powers off devices within 20m.")
          .Button("black_killer_application", "Activate: Killer Application (Danger 5)")
          .Tip("Unlocks at Tier 2 Black Deck (Lv.40 / Street Cred 30). Applies Cyberware Malfunction + Overload + System Collapse on target non-boss.")
        .Section("Tier 3 (Rare, Lv.45 / Cred 38, 4x Upgrade Cost) - Hunter Protocols")
          .Button("black_netrunner_hunt", "Activate: Netrunner Hunt (Danger 4)")
          .Tip("Unlocks at Tier 3 Black Deck (Lv.45 / Street Cred 38). Pings 40m radius, strikes up to 6 hostiles with Overload + Overheat, boosts RAM regen.")
          .Button("black_data_theft", "Activate: Data Theft (Danger 3)")
          .Tip("Unlocks at Tier 3 Black Deck (Lv.45 / Street Cred 38). Siphons eddies & legendary quickhack components from nearby network nodes.")
        .Section("Tier 4 (Epic, Lv.50 / Cred 45, 5x Upgrade Cost) - Rogue Entity")
          .Button("black_suicide_run_ice", "Activate: Suicide Run ICE (Danger 6)")
          .Tip("Unlocks at Tier 4 Black Deck (Lv.50 / Street Cred 45). Massive multi-payload strike on target non-boss (15% HP backlash).")
          .Button("black_network_fracture", "Activate: Network Fracture (Danger 7)")
          .Tip("Unlocks at Tier 4 Black Deck (Lv.50 / Street Cred 45). Shuts down all devices and hits up to 12 hostiles in 30m (10% HP backlash).")
        .Section("Tier 5 (Legendary, Lv.55 / Cred 50, 6x Upgrade Cost) - Rogue AI Ultimate")
          .Button("black_the_blackwall", "Activate: THE BLACKWALL (Danger 10)")
          .Tip("Unlocks at Tier 5 Black Deck (Lv.55 / Street Cred 50). WARNING: Unleashes Blackwall Gateway across 35m, shuts down devices, and marks world state.")
      .Build();
  }

  public func GetBool(key: String) -> Bool {
    if !IsDefined(this.m_settings) {
      return false;
    }

    switch key {
      case "enabled":
        return this.m_settings.enabled;
      case "debug_mode":
        return this.m_settings.debugMode;
      case "verbose_logging":
        return this.m_settings.verboseLogging;
      case "auto_unlock_levels":
        return this.m_settings.autoUnlockLevels;
      case "require_bed_cred":
        return this.m_settings.requireBedCredForUnlock;
      case "allow_level_purchase":
        return this.m_settings.allowLevelPurchase;
      case "enforce_requirements":
        return this.m_settings.enforceRequirements;
      case "enable_all_rippers":
        return this.m_settings.enableAllRippers;
      case "show_unavailable_levels":
        return this.m_settings.showUnavailableLevels;
      case "enforce_location_reqs":
        return this.m_settings.enforceLocationRequirements;
      case "enable_quest":
        return this.m_settings.enableQuestIntegration;
      case "enable_net_quest":
        return this.m_settings.enableNetDeckQuest;
      case "enable_black_quest":
        return this.m_settings.enableBlackDeckQuest;
      case "enable_na":
        return this.m_settings.enableNegotiableAffectionIntegration;
      case "enable_dollchip":
        return this.m_settings.enableDollChipIntegration;
      case "show_unlock_notifications":
        return this.m_settings.showUnlockNotifications;
      case "show_progress_bar":
        return this.m_settings.showLevelProgressBar;
    }
    return false;
  }

  public func SetBool(key: String, value: Bool) -> Void {
    if !IsDefined(this.m_settings) {
      return;
    }

    switch key {
      case "enabled":
        this.m_settings.enabled = value;
        break;
      case "debug_mode":
        this.m_settings.debugMode = value;
        break;
      case "verbose_logging":
        this.m_settings.verboseLogging = value;
        break;
      case "auto_unlock_levels":
        this.m_settings.autoUnlockLevels = value;
        break;
      case "require_bed_cred":
        this.m_settings.requireBedCredForUnlock = value;
        break;
      case "allow_level_purchase":
        this.m_settings.allowLevelPurchase = value;
        break;
      case "enforce_requirements":
        this.m_settings.enforceRequirements = value;
        break;
      case "enable_all_rippers":
        this.m_settings.enableAllRippers = value;
        break;
      case "show_unavailable_levels":
        this.m_settings.showUnavailableLevels = value;
        break;
      case "enforce_location_reqs":
        this.m_settings.enforceLocationRequirements = value;
        break;
      case "enable_quest":
        this.m_settings.enableQuestIntegration = value;
        break;
      case "enable_net_quest":
        this.m_settings.enableNetDeckQuest = value;
        break;
      case "enable_black_quest":
        this.m_settings.enableBlackDeckQuest = value;
        break;
      case "enable_na":
        this.m_settings.enableNegotiableAffectionIntegration = value;
        break;
      case "enable_dollchip":
        this.m_settings.enableDollChipIntegration = value;
        break;
      case "show_unlock_notifications":
        this.m_settings.showUnlockNotifications = value;
        break;
      case "show_progress_bar":
        this.m_settings.showLevelProgressBar = value;
        break;
    }
  }

  public func GetFloat(key: String) -> Float {
    if !IsDefined(this.m_settings) {
      return 0.0;
    }

    switch key {
      case "cost_multiplier":
        return this.m_settings.costMultiplier;
      case "bed_cred_multiplier":
        return this.m_settings.bedCredRequirementMultiplier;
      case "hud_opacity":
        return this.m_settings.hudOpacity;
    }
    return 0.0;
  }

  public func SetFloat(key: String, value: Float) -> Void {
    if !IsDefined(this.m_settings) {
      return;
    }

    switch key {
      case "cost_multiplier":
        this.m_settings.costMultiplier = value;
        break;
      case "bed_cred_multiplier":
        this.m_settings.bedCredRequirementMultiplier = value;
        break;
      case "hud_opacity":
        this.m_settings.hudOpacity = value;
        break;
    }
  }

  public func GetInt(key: String) -> Int32 {
    if !IsDefined(this.m_settings) {
      return 0;
    }

    switch key {
      case "performance_mode":
        return EnumInt(this.m_settings.performanceMode);
      case "difficulty_profile":
        return EnumInt(this.m_settings.difficultyProfile);
      case "notification_style":
        return EnumInt(this.m_settings.notificationStyle);
      case "hud_position":
        return EnumInt(this.m_settings.hudPosition);
      case "ui_theme":
        return EnumInt(this.m_settings.uiTheme);
    }
    return 0;
  }

  public func SetInt(key: String, value: Int32) -> Void {
    if !IsDefined(this.m_settings) {
      return;
    }

    switch key {
      case "performance_mode":
        this.m_settings.performanceMode = IntEnum<MordeakPerformanceMode>(value);
        break;
      case "difficulty_profile":
        this.m_settings.ApplyDifficultyProfile(IntEnum<MordeakDifficultyProfile>(value));
        break;
      case "notification_style":
        this.m_settings.notificationStyle = IntEnum<MordeakNotificationStyle>(value);
        break;
      case "hud_position":
        this.m_settings.hudPosition = IntEnum<MordeakHudPosition>(value);
        break;
      case "ui_theme":
        this.m_settings.uiTheme = IntEnum<MordeakUiTheme>(value);
        break;
    }
  }

  public func OnButton(key: String) -> Void {
    if !IsDefined(this.m_settings) {
      return;
    }

    if Equals(key, "reset_defaults") {
      this.m_settings.ResetToDefaults();
      return;
    }

    let joyDeck = JoyDeck.Get(this.m_game);
    let netDeck = NetDeck.Get(this.m_game);
    let blackDeck = BlackDeck.Get(this.m_game);

    switch key {
      // Joy Deck Bed Cred Upgrade Status Text
      case "joy_bedcred_status":
        let joyRipper = JoyDeckRipperSystem.Get(this.m_game);
        let player = GetPlayer(this.m_game);
        if IsDefined(joyRipper) && IsDefined(player) {
          joyRipper.SendJoyDeckUpgradeStatusText(player);
        }
        break;

      // Joy Deck
      case "joy_sweet_talk":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("SweetTalk"); }
        break;
      case "joy_velvet_voice":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("VelvetVoice"); }
        break;
      case "joy_negotiable_terms":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("NegotiableTerms"); }
        break;
      case "joy_charm_offensive":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("CharmOffensive"); }
        break;
      case "joy_velvet_ropes":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("VelvetRopes"); }
        break;
      case "joy_heart_stopper":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("HeartStopper"); }
        break;
      case "joy_desire_machine":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("DesireMachine"); }
        break;
      case "joy_pure_joy":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("PureJoy"); }
        break;
      case "joy_negotiable_fate":
        if IsDefined(joyDeck) { joyDeck.ActivateAbilityOnLookAt("NegotiableFate"); }
        break;

      // Net Deck Quest
      case "net_quest_status":
        let netQuest = MordeakNetDeckQuest.Get(this.m_game);
        if IsDefined(netQuest) { netQuest.RepeatCurrentObjective(); }
        break;

      // Net Deck
      case "net_scan_network":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("ScanNetwork"); }
        break;
      case "net_quick_intrusion":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("QuickIntrusion"); }
        break;
      case "net_full_system_dump":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("FullSystemDump"); }
        break;
      case "net_cascading_quickhack":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("CascadingQuickhack"); }
        break;
      case "net_netrunner_mastery":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("NetrunnerMastery"); }
        break;
      case "net_silent_breach":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("SilentBreach"); }
        break;
      case "net_phantom_trace":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("PhantomTrace"); }
        break;
      case "net_multi_quickhack":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("MultiQuickhack"); }
        break;
      case "net_network_ghost":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("NetworkGhost"); }
        break;
      case "net_total_system_control":
        if IsDefined(netDeck) { netDeck.ActivateAbilityOnLookAt("TotalSystemControl"); }
        break;

      // Black Deck Quest
      case "black_quest_clue":
        let blackQuest = MordeakBlackDeckQuest.Get(this.m_game);
        if IsDefined(blackQuest) { blackQuest.RepeatCurrentClue(); }
        break;

      // Black Deck
      case "black_black_ice":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("BlackICE"); }
        break;
      case "black_viral_attack":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("ViralAttack"); }
        break;
      case "black_corruption_spread":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("CorruptionSpread"); }
        break;
      case "black_killer_application":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("KillerApplication"); }
        break;
      case "black_netrunner_hunt":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("NetrunnerHunt"); }
        break;
      case "black_data_theft":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("DataTheft"); }
        break;
      case "black_suicide_run_ice":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("SuicideRunICE"); }
        break;
      case "black_network_fracture":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("NetworkFracture"); }
        break;
      case "black_the_blackwall":
        if IsDefined(blackDeck) { blackDeck.ActivateAbilityOnLookAt("TheBlackwall"); }
        break;
    }
  }
}
