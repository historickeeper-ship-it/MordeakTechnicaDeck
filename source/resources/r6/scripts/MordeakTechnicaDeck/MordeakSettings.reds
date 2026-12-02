// Mordeak Technica Deck - Redscript Configuration Framework (DVRCF) Integration
// Nexus Mods #30726: Redscript Configuration Framework by DigitalVixen
// Persisted automatically by DVRCF to: r6\storages\RedscriptConfigFramework\MordeakTechnicaDeck.json

module MordeakTechnica.Settings

import RedscriptConfigFramework.*
import RedscriptConfigFramework.Api3_2_1.*
import MordeakTechnica.Decks.JoyRipper.*
import MordeakTechnica.Quests.JoyDeck.*
import MordeakTechnica.Quests.NetDeck.*
import MordeakTechnica.Quests.BlackDeck.*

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

public enum MordeakBossDifficulty {
  Standard = 0,
  Hardcore = 1,
  Nightmare = 2
}

public class MordeakSettingsLoadWarnCallback extends DelayCallback {
  private let m_settings: wref<MordeakDeckSettings>;

  public static func Create(settings: ref<MordeakDeckSettings>) -> ref<MordeakSettingsLoadWarnCallback> {
    let cb = new MordeakSettingsLoadWarnCallback();
    cb.m_settings = settings;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_settings) {
      this.m_settings.ShowCreativeModeWarningIfNeeded();
    }
  }
}

// ==============================================================================
// RUNTIME SETTINGS SYSTEM
// ==============================================================================

public class MordeakDeckSettings extends ScriptableSystem {
  // Core
  public let enabled: Bool = true;
  public let debugMode: Bool = false;
  public let verboseLogging: Bool = false;

  // Progression & Currency
  public let difficultyProfile: MordeakDifficultyProfile = MordeakDifficultyProfile.Default;
  public let bossDifficulty: MordeakBossDifficulty = MordeakBossDifficulty.Hardcore;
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
  public let unlockAnyQuestAnyOrder: Bool = false;
  public let enableNegotiableAffectionIntegration: Bool = true;
  public let enableDollChipIntegration: Bool = true;

  // UI & Notifications
  public let showUnlockNotifications: Bool = true;
  public let notificationStyle: MordeakNotificationStyle = MordeakNotificationStyle.TextMessage;
  public let hudPosition: MordeakHudPosition = MordeakHudPosition.TopRight;
  public let hudOpacity: Float = 1.0;
  public let showLevelProgressBar: Bool = true;
  public let showScannerSkillOutline: Bool = true;
  public let showVanillaScannerOutline: Bool = true;
  public let scannerDeckAccentColors: Bool = true;
  public let uiTheme: MordeakUiTheme = MordeakUiTheme.Dark;

  private let m_registeredWithDVRCF: Bool = false;
  private let m_isHydratingDVRCF: Bool = false;
  private let m_loadWarnDelayID: DelayID;

  public static func Get(game: GameInstance) -> ref<MordeakDeckSettings> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Settings.MordeakDeckSettings") as MordeakDeckSettings;
  }

  public func IsHydratingDVRCF() -> Bool {
    return this.m_isHydratingDVRCF;
  }

  private func OnAttach() -> Void {
    this.m_registeredWithDVRCF = false;
    this.m_isHydratingDVRCF = false;
    this.unlockAnyQuestAnyOrder = false;
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
  }

  private func OnDetach() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_loadWarnDelayID);
    }
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.UnregisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.m_registeredWithDVRCF = false;
    this.m_isHydratingDVRCF = false;
    this.unlockAnyQuestAnyOrder = false;
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    // Always default the deck quest bypass toggle to OFF whenever loading a save
    // so quests are never forced onto a loaded save automatically.
    this.unlockAnyQuestAnyOrder = false;

    if event.IsPreGame() {
      return;
    }

    if !this.m_registeredWithDVRCF {
      let provider = new MordeakDeckConfigProvider();
      provider.Init(this, this.GetGameInstance());

      this.m_isHydratingDVRCF = true;
      DVRCF.Register(
        this.GetGameInstance(),
        "MordeakTechnicaDeck",
        "Mordeak Technica Deck",
        "Configure Mordeak Technica cyberdecks, quickhacks, ripperdocs, and Negotiable Affection progression.",
        provider
      );
      this.m_isHydratingDVRCF = false;
      this.unlockAnyQuestAnyOrder = false;
      this.m_registeredWithDVRCF = true;
    }

    this.ScheduleCreativeModeLoadWarning();
  }

  private func ScheduleCreativeModeLoadWarning() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_loadWarnDelayID);
      this.m_loadWarnDelayID = delaySys.DelayCallback(MordeakSettingsLoadWarnCallback.Create(this), 3.5, false);
    }
  }

  public func ShowCreativeModeWarningIfNeeded() -> Void {
    if !this.enabled {
      return;
    }

    let isCreative = Equals(this.difficultyProfile, MordeakDifficultyProfile.Creative);
    let reqsOff = !this.enforceRequirements;
    if !isCreative && !reqsOff {
      return;
    }

    let warnText = "";
    if isCreative {
      warnText = "MORDEAK TECHNICA: Creative profile active (0x costs & gates bypassed). Press F8 -> Progression to restore Default.";
    } else {
      warnText = "MORDEAK TECHNICA: Enforce Requirements is OFF (level/cred gates bypassed). Press F8 -> Progression to re-enable.";
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 7.5;
    msg.message = warnText;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
    FTLog("[MordeakSettings] Load warning displayed: " + warnText);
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
        if !this.m_isHydratingDVRCF {
          this.unlockAnyQuestAnyOrder = true;
        }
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

    this.difficultyProfile = MordeakDifficultyProfile.Default;
    this.bossDifficulty = MordeakBossDifficulty.Hardcore;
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
    this.unlockAnyQuestAnyOrder = false;
    this.enableNegotiableAffectionIntegration = true;
    this.enableDollChipIntegration = true;

    this.showUnlockNotifications = true;
    this.notificationStyle = MordeakNotificationStyle.TextMessage;
    this.hudPosition = MordeakHudPosition.TopRight;
    this.hudOpacity = 1.0;
    this.showLevelProgressBar = true;
    this.showScannerSkillOutline = true;
    this.showVanillaScannerOutline = true;
    this.scannerDeckAccentColors = true;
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
    let profileOptions: array<String> = ["Default", "Hardcore", "Casual", "Creative"];
    let bossDiffOptions: array<String> = ["Standard", "Hardcore", "Nightmare"];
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
        .Section("Maintenance")
          .Button("reset_defaults", "Reset to Defaults")
          .Tip("Restore every Mordeak Technica Deck setting to its default value.")
      .Tab("Progression")
        .Section("Difficulty & Scaling")
          .Dropdown("difficulty_profile", "Difficulty Profile", profileOptions)
          .Tip("Preset multiplier profile for upgrade costs and Bed Cred requirements.")
          .Dropdown("boss_difficulty", "Black Deck Boss Difficulty", bossDiffOptions)
          .Tip("Tunes Vektor Vance's HP, armor, kill-squad size, reinforcement waves, and Blackwall counter-hack intensity (Standard / Hardcore / Nightmare).")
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
          .Toggle("show_scanner_outline", "Show Scanner Skill Outline")
          .Tip("Display a brief unlocked-only summary of the selected quickhack or cyberdeck skill beneath the Cyberdeck RAM bar.")
          .Toggle("show_vanilla_scanner_outline", "Include Vanilla Quickhacks in Outline")
          .Tip("Also display the brief scanner outline beneath the RAM bar when highlighting vanilla quickhacks and device hacks.")
          .Toggle("scanner_deck_accent_colors", "Deck-Matched Scanner Accent Colors")
          .Tip("Tints the scanner outline border and header to match each cyberdeck (Joy: Magenta, Net: Cyan, Black: Crimson) and highlights active cyberware synergies in gold.")
          .Dropdown("ui_theme", "UI Theme", themeOptions)
          .Tip("Color palette used by Mordeak Technica UI elements.")
      .Tab("Quests & Status")
        .Section("Quest Testing & Order Bypass")
          .Toggle("unlock_any_quest_any_order", "Allow Any Quest at Any Level / Order")
          .Tip("Bypasses level requirements, DollChip, Dog Eat Dog, 36h wait, and sequential quest order for the current session. Always resets to OFF when loading a save so deck quests are never forced onto another save.")
          .Button("start_joy_quest", "Start Joy Quest")
          .Tip("Immediately launches or restarts Valued Customer (Joy Deck parcel quest at Megabuilding H10) regardless of level or prerequisites.")
          .Button("start_net_quest", "Start Net Quest")
          .Tip("Immediately launches or restarts Dark Relay (Nix's Net Deck quest in Northside) regardless of level or prerequisites.")
          .Button("start_black_quest", "Start Black Quest")
          .Tip("Immediately launches or restarts Signal Beyond the Wall (ECHO-09's Black Deck quest) regardless of level, Dog Eat Dog, or prior quests.")
        .Section("Cyberdeck Status & Active Objectives")
          .Button("joy_bedcred_status", "Joy Deck Status")
          .Tip("Checks whether your Joy Deck is cleared for its next ripperdoc upgrade (T2: Cred 2, T3: Cred 4, T4: Cred 7, T5: Cred 10).")
          .Button("net_quest_status", "Net Quest Status")
          .Tip("Re-displays your active Net Deck (Dark Relay) quest objective if one is currently underway.")
          .Button("black_quest_clue", "Black Quest Status")
          .Tip("Re-displays your active Black Deck (Signal Beyond the Wall) quest objective if one is currently underway.")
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
      case "unlock_any_quest_any_order":
        return this.m_settings.unlockAnyQuestAnyOrder;
      case "enable_na":
        return this.m_settings.enableNegotiableAffectionIntegration;
      case "enable_dollchip":
        return this.m_settings.enableDollChipIntegration;
      case "show_unlock_notifications":
        return this.m_settings.showUnlockNotifications;
      case "show_progress_bar":
        return this.m_settings.showLevelProgressBar;
      case "show_scanner_outline":
        return this.m_settings.showScannerSkillOutline;
      case "show_vanilla_scanner_outline":
        return this.m_settings.showVanillaScannerOutline;
      case "scanner_deck_accent_colors":
        return this.m_settings.scannerDeckAccentColors;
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
      case "unlock_any_quest_any_order":
        if this.m_settings.IsHydratingDVRCF() {
          this.m_settings.unlockAnyQuestAnyOrder = false;
          break;
        }
        this.m_settings.unlockAnyQuestAnyOrder = value;
        if value {
          let jq = MordeakJoyDeckQuest.Get(this.m_game);
          if IsDefined(jq) { jq.OnTick(); }
          let nq = MordeakNetDeckQuest.Get(this.m_game);
          if IsDefined(nq) { nq.OnTick(); }
          let bq = MordeakBlackDeckQuest.Get(this.m_game);
          if IsDefined(bq) { bq.OnTick(); }
        }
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
      case "show_scanner_outline":
        this.m_settings.showScannerSkillOutline = value;
        break;
      case "show_vanilla_scanner_outline":
        this.m_settings.showVanillaScannerOutline = value;
        break;
      case "scanner_deck_accent_colors":
        this.m_settings.scannerDeckAccentColors = value;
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
      case "difficulty_profile":
        return EnumInt(this.m_settings.difficultyProfile);
      case "boss_difficulty":
        return EnumInt(this.m_settings.bossDifficulty);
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
      case "difficulty_profile":
        this.m_settings.ApplyDifficultyProfile(IntEnum<MordeakDifficultyProfile>(value));
        break;
      case "boss_difficulty":
        this.m_settings.bossDifficulty = IntEnum<MordeakBossDifficulty>(value);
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

    switch key {
      case "start_joy_quest":
        let jq = MordeakJoyDeckQuest.Get(this.m_game);
        if IsDefined(jq) { jq.ForceStartForTesting(); }
        break;
      case "start_net_quest":
        let nq = MordeakNetDeckQuest.Get(this.m_game);
        if IsDefined(nq) { nq.ForceStartForTesting(); }
        break;
      case "start_black_quest":
        let bq = MordeakBlackDeckQuest.Get(this.m_game);
        if IsDefined(bq) { bq.ForceStartForTesting(); }
        break;
      case "joy_bedcred_status":
        let joyRipper = JoyDeckRipperSystem.Get(this.m_game);
        let player = GetPlayer(this.m_game);
        if IsDefined(joyRipper) && IsDefined(player) {
          joyRipper.SendJoyDeckUpgradeStatusText(player);
        }
        break;
      case "net_quest_status":
        let netQuest = MordeakNetDeckQuest.Get(this.m_game);
        if IsDefined(netQuest) { netQuest.RepeatCurrentObjective(); }
        break;
      case "black_quest_clue":
        let blackQuest = MordeakBlackDeckQuest.Get(this.m_game);
        if IsDefined(blackQuest) { blackQuest.RepeatCurrentClue(); }
        break;
    }
  }
}
