// Mordeak Technica - Joy Deck Ripper System
// Negotiable Affection Integration with Ripper-Locked Installations & Upgrades.
// Bed Cred Levels (tracked via QuestsSystem fact "JoyBedCredLevel", NOT spent)
// + Eddie Costs (TransactionSystem) at 8 supported Night City ripperdocs.

module MordeakTechnica.Decks.JoyRipper

import MordeakTechnica.Settings.*

// ==============================================================================
// EVENT CLASS: Fired when Negotiable Affection Bed Cred level changes
// ==============================================================================

public class NegotiableAffectionBedCredChangeEvent extends Event {
  public let previousBedCredLevel: Int32;
  public let newBedCredLevel: Int32;
  public let bedCredGained: Int32;
}

// ==============================================================================
// DATA CLASS: Defines individual Joy Deck upgrade tier properties (Levels 1-10)
// ==============================================================================

public class JoyDeckUpgradeTier {
  public let level: Int32;
  public let bedCredLevelRequired: Int32;
  public let eddiesCost: Int32;
  public let ability: String;
  public let description: String;
  public let prerequisiteLevel: Int32;
}

// ==============================================================================
// DATA CLASS: Represents a single Ripper location across Night City
// ==============================================================================

public class RipperLocation {
  public let ripperKey: String;
  public let ripperName: String;
  public let ripperID: CName;
  public let vendorRecordID: TweakDBID;
  public let location: String;
  public let supportedDecks: array<String>;
  public let specializations: array<String>;
}

// ==============================================================================
// DATA CLASS: Tracks player's Negotiable Affection quest progression
// ==============================================================================

public class NegotiableAffectionData {
  public let bedCredLevel: Int32;
  public let totalBedCredEarned: Int32;
  public let questProgress: Float;
  public let hasInstalledDollChip: Bool;
  public let questStartDate: GameTime;

  public func GetProgressionLevel() -> String {
    switch this.bedCredLevel {
      case 0:
        return "New Customer";
      case 1:
        return "Regular Client";
      case 2:
        return "Valued Customer";
      case 3:
        return "Loyal Customer";
      case 4:
        return "Preferred Client";
      case 5:
        return "Elite Member";
      case 6:
        return "VIP Status";
      case 7:
        return "Platinum Tier";
      case 8:
        return "Diamond Tier";
      case 9:
        return "Legend Status";
      case 10:
        return "Godlike - Joyware Perfection";
      default:
        return "Unknown";
    }
  }
}

// ==============================================================================
// MAIN SYSTEM CLASS: Manages Joy Deck installations & upgrades at Rippers
// ==============================================================================

public class JoyDeckRipperSystem extends ScriptableSystem {
  private let m_rippers: array<ref<RipperLocation>>;
  private let m_upgradeTiers: array<ref<JoyDeckUpgradeTier>>;
  private let m_playerBedCredLevel: Int32;
  private let m_installedJoyDeckLevel: Int32;
  private let m_negotiableAffectionTracker: ref<NegotiableAffectionData>;
  private let m_bedCredListenerID: Uint32;

  public static func Get(game: GameInstance) -> ref<JoyDeckRipperSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Decks.JoyRipper.JoyDeckRipperSystem") as JoyDeckRipperSystem;
  }

  private func OnAttach() -> Void {
    ArrayClear(this.m_rippers);
    ArrayClear(this.m_upgradeTiers);
    this.m_negotiableAffectionTracker = new NegotiableAffectionData();
    this.m_bedCredListenerID = 0u;

    this.SetupRippers();
    this.SetupUpgradeTiers();
    this.SyncFromQuestFacts();
    this.SubscribeToBedCredFact();
  }

  private func OnDetach() -> Void {
    this.UnsubscribeFromBedCredFact();
    ArrayClear(this.m_rippers);
    ArrayClear(this.m_upgradeTiers);
  }

  // ============================================================================
  // INITIALIZATION: 8 Supported Night City Ripperdocs
  // ============================================================================

  private func SetupRippers() -> Void {
    this.AddRipper(
      "fingers_japantown",
      "Fingers' Ripperdoc",
      n"wbr_jpn_ripperdoc_02",
      t"Vendors.wbr_jpn_ripperdoc_02",
      "Westbrook, Japantown",
      ["JoyDeck"],
      ["JoyDeck", "LuxuryCyberware"]
    );
    this.AddRipper(
      "charles_bucks_kabuki",
      "Charles Bucks' Ripperdoc",
      n"wat_kab_ripperdoc_02",
      t"Vendors.wat_kab_ripperdoc_02",
      "Watson, Kabuki",
      ["JoyDeck", "NetDeck"],
      ["JoyDeck", "StandardCyberware"]
    );
    this.AddRipper(
      "rony_lafleur_pacifica",
      "Rony LaFleur's Ripperdoc",
      n"pac_wwd_ripperdoc_01",
      t"Vendors.pac_wwd_ripperdoc_01",
      "Pacifica, West Wind Estate",
      ["JoyDeck"],
      ["JoyDeck", "StandardCyberware"]
    );
    this.AddRipper(
      "hutch_spindler_badlands",
      "Hutch Spindler's Nomad Clinic",
      n"bls_ina_se1_ripperdoc_01",
      t"Vendors.bls_ina_se1_ripperdoc_01",
      "Badlands, Nomad Outskirts",
      ["JoyDeck"],
      ["JoyDeck", "FrontierCyberware"]
    );
    this.AddRipper(
      "rafael_perez_arroyo",
      "Rafael Perez's Ripperdoc",
      n"std_arr_ripperdoc_01",
      t"Vendors.std_arr_ripperdoc_01",
      "Santo Domingo, Arroyo",
      ["JoyDeck"],
      ["JoyDeck", "StandardCyberware"]
    );
    this.AddRipper(
      "santiago_molina_wellsprings",
      "Santiago Molina's Clinic",
      n"hey_spr_ripperdoc_01",
      t"Vendors.hey_spr_ripperdoc_01",
      "Heywood, Wellsprings",
      ["JoyDeck"],
      ["JoyDeck", "StandardCyberware"]
    );
    this.AddRipper(
      "darius_clarke_downtown",
      "Darius Clarke's Elite Ripperdoc",
      n"cct_dtn_ripdoc_01",
      t"Vendors.cct_dtn_ripdoc_01",
      "City Center, Downtown",
      ["JoyDeck", "NetDeck", "BlackDeck"],
      ["JoyDeck", "PremiumCyberware"]
    );
    this.AddRipper(
      "dogtown_stadium",
      "EBM Petrochem Stadium Ripperdoc",
      n"cz_stadium_ripperdoc_01",
      t"Vendors.cz_stadium_ripperdoc_01",
      "Dogtown, EBM Petrochem Stadium",
      ["JoyDeck", "NetDeck", "BlackDeck"],
      ["JoyDeck", "LegendaryCyberware"]
    );
  }

  private func AddRipper(
    key: String,
    name: String,
    ripperID: CName,
    vendorRecordID: TweakDBID,
    location: String,
    decks: array<String>,
    specs: array<String>
  ) -> Void {
    let loc = new RipperLocation();
    loc.ripperKey = key;
    loc.ripperName = name;
    loc.ripperID = ripperID;
    loc.vendorRecordID = vendorRecordID;
    loc.location = location;
    loc.supportedDecks = decks;
    loc.specializations = specs;
    ArrayPush(this.m_rippers, loc);
  }

  private func SetupUpgradeTiers() -> Void {
    this.AddTier(1, 0, 500, "SweetTalk", "Initial Joy Deck installation and Sweet Talk module.", 0);
    this.AddTier(2, 1, 1500, "VelvetVoice", "Upgraded vocal dampeners and Velvet Voice module.", 1);
    this.AddTier(3, 2, 3000, "NegotiableTerms", "Vendor negotiation subroutines (+20% buy/sell favor).", 2);
    this.AddTier(4, 3, 5500, "CharmOffensive", "Wide-band charm emitter (15m radius).", 3);
    this.AddTier(5, 4, 8000, "VelvetRopes", "Jig-Jig VIP credentials and bio-signature cloak.", 4);
    this.AddTier(6, 5, 11000, "HeartStopper", "Deep neural loyalty override (30s ally).", 5);
    this.AddTier(7, 6, 14500, "DesireMachine", "Economic amplifier (+50% payouts and Street Cred).", 6);
    this.AddTier(8, 7, 18000, "PureJoy", "Full non-lethal emotional pacification override.", 7);
    this.AddTier(9, 8, 22000, "JoywareOverclock", "Pre-mastery cortex stabilization and cooldown tuning.", 8);
    this.AddTier(10, 10, 26000, "NegotiableFate", "Ultimate Joyware Perfection: all Attributes temporarily 20.", 9);
  }

  private func AddTier(
    level: Int32,
    reqBedCred: Int32,
    eddies: Int32,
    ability: String,
    desc: String,
    prereqLevel: Int32
  ) -> Void {
    let tier = new JoyDeckUpgradeTier();
    tier.level = level;
    tier.bedCredLevelRequired = reqBedCred;
    tier.eddiesCost = eddies;
    tier.ability = ability;
    tier.description = desc;
    tier.prerequisiteLevel = prereqLevel;
    ArrayPush(this.m_upgradeTiers, tier);
  }

  // ============================================================================
  // RIPPER QUERIES
  // ============================================================================

  public func GetAvailableRippers() -> array<ref<RipperLocation>> {
    return this.m_rippers;
  }

  public func GetRipperLocation(ripperKey: String) -> ref<RipperLocation> {
    let i = 0;
    while i < ArraySize(this.m_rippers) {
      if Equals(this.m_rippers[i].ripperKey, ripperKey) {
        return this.m_rippers[i];
      }
      i += 1;
    }
    return null;
  }

  public func CanInstallAtRipper(ripperKey: String, deckType: String) -> Bool {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.enforceLocationRequirements {
      return true;
    }

    let ripperLoc = this.GetRipperLocation(ripperKey);
    if !IsDefined(ripperLoc) {
      return false;
    }

    let i = 0;
    while i < ArraySize(ripperLoc.supportedDecks) {
      if Equals(ripperLoc.supportedDecks[i], deckType) {
        return true;
      }
      i += 1;
    }
    return false;
  }

  // ============================================================================
  // COST & REQUIREMENT CALCULATIONS (Respects DVRCF MordeakDeckSettings)
  // ============================================================================

  public func GetBaseInstallationCost(level: Int32) -> Int32 {
    let i = 0;
    while i < ArraySize(this.m_upgradeTiers) {
      if this.m_upgradeTiers[i].level == level {
        return this.m_upgradeTiers[i].eddiesCost;
      }
      i += 1;
    }
    return 0;
  }

  public func GetInstallationCost(level: Int32) -> Int32 {
    let baseCost = this.GetBaseInstallationCost(level);
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) {
      if !settings.enforceRequirements {
        return 0;
      }
      return Cast<Int32>(Cast<Float>(baseCost) * settings.costMultiplier);
    }
    return baseCost;
  }

  public func GetBedCredLevelRequired(level: Int32) -> Int32 {
    let baseReq = 0;
    let i = 0;
    while i < ArraySize(this.m_upgradeTiers) {
      if this.m_upgradeTiers[i].level == level {
        baseReq = this.m_upgradeTiers[i].bedCredLevelRequired;
        break;
      }
      i += 1;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) {
      if !settings.enforceRequirements || !settings.requireBedCredForUnlock {
        return 0;
      }
      let scaled = CeilF(Cast<Float>(baseReq) * settings.bedCredRequirementMultiplier);
      return scaled > 10 ? 10 : scaled;
    }
    return baseReq;
  }

  public func CanUpgradeAtRipper(playerLevel: Int32, bedCredLevel: Int32, playerMoney: Int32, upgradeLevel: Int32) -> Bool {
    if upgradeLevel < 1 || upgradeLevel > 10 {
      return false;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) {
      if !settings.enabled || !settings.allowLevelPurchase {
        return false;
      }
      if !settings.enforceRequirements {
        return true;
      }
    }

    let requiredBedCred = this.GetBedCredLevelRequired(upgradeLevel);
    let upgradeCost = this.GetInstallationCost(upgradeLevel);

    if bedCredLevel < requiredBedCred {
      return false;
    }
    if playerMoney < upgradeCost {
      return false;
    }
    if playerLevel < upgradeLevel {
      return false;
    }

    return true;
  }

  // ============================================================================
  // UPGRADE EXECUTION (Uses real TransactionSystem, StatsSystem, QuestsSystem)
  // ============================================================================

  public func ProcessUpgradeAtRipper(ripperKey: String, upgradeLevel: Int32, player: wref<PlayerPuppet>) -> Bool {
    if !IsDefined(player) || upgradeLevel < 1 || upgradeLevel > 10 {
      return false;
    }

    if !this.CanInstallAtRipper(ripperKey, "JoyDeck") {
      this.ShowNotification("This ripperdoc does not service Mordeak Joy Decks.");
      return false;
    }

    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    let stats = GameInstance.GetStatsSystem(game);
    if !IsDefined(ts) || !IsDefined(stats) {
      return false;
    }

    let playerLevel = Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Level));
    let playerMoney = ts.GetItemQuantity(player, MarketSystem.Money());
    let bedCredLevel = this.FetchBedCredLevelFromFacts();

    if !this.CanUpgradeAtRipper(playerLevel, bedCredLevel, playerMoney, upgradeLevel) {
      let reqBedCred = this.GetBedCredLevelRequired(upgradeLevel);
      let reqCost = this.GetInstallationCost(upgradeLevel);
      if bedCredLevel < reqBedCred {
        this.ShowNotification("Requires Negotiable Affection Bed Cred Level " + IntToString(reqBedCred) + ".");
      } else if playerMoney < reqCost {
        this.ShowNotification("Insufficient Eddies (" + IntToString(reqCost) + " required).");
      } else {
        this.ShowNotification("Requires character Level " + IntToString(upgradeLevel) + ".");
      }
      return false;
    }

    // Deduct Eddies
    let cost = this.GetInstallationCost(upgradeLevel);
    if cost > 0 {
      ts.RemoveItem(player, MarketSystem.Money(), cost);
    }

    // Grant the physical Joy Deck cyberware item on first install if missing
    let deckItemID = ItemID.FromTDBID(t"Items.Mordeak_JoyDeck");
    if ts.GetItemQuantity(player, deckItemID) <= 0 {
      ts.GiveItem(player, deckItemID, 1);
    }

    // Persist installed Joy Deck level to save-game QuestsSystem fact
    this.m_installedJoyDeckLevel = upgradeLevel;
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_joy_deck_level", upgradeLevel);
    }

    // Grant Master Certificate at max Level 10
    if upgradeLevel >= 10 {
      let certID = ItemID.FromTDBID(t"Items.Mordeak_JoyDeck_MasterCertificate");
      if ts.GetItemQuantity(player, certID) <= 0 {
        ts.GiveItem(player, certID, 1);
      }
    }

    this.LogRipperInstallation(ripperKey, upgradeLevel);
    this.ShowNotification("Joy Deck upgraded to Level " + IntToString(upgradeLevel) + "!");
    return true;
  }

  private func LogRipperInstallation(ripperKey: String, level: Int32) -> Void {
    let ripperLoc = this.GetRipperLocation(ripperKey);
    if IsDefined(ripperLoc) {
      LogChannel(n"JoyDeck", "Upgraded Joy Deck Level " + IntToString(level) + " at " + ripperLoc.ripperName);
    }
  }

  // ============================================================================
  // NEGOTIABLE AFFECTION FACT LISTENER (Real-time Bed Cred tracking)
  // ============================================================================

  private func SyncFromQuestFacts() -> Void {
    let game = this.GetGameInstance();
    let quests = GameInstance.GetQuestsSystem(game);
    if !IsDefined(quests) {
      return;
    }

    this.m_playerBedCredLevel = this.ClampBedCred(quests.GetFact(n"JoyBedCredLevel"));
    this.m_installedJoyDeckLevel = quests.GetFact(n"mordeak_joy_deck_level");

    if IsDefined(this.m_negotiableAffectionTracker) {
      this.m_negotiableAffectionTracker.bedCredLevel = this.m_playerBedCredLevel;
      this.m_negotiableAffectionTracker.questProgress = Cast<Float>(this.m_playerBedCredLevel) / 10.0;
      this.m_negotiableAffectionTracker.questStartDate = GameInstance.GetTimeSystem(game).GetGameTime();
    }
  }

  private func SubscribeToBedCredFact() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    this.m_bedCredListenerID = quests.RegisterListener(n"JoyBedCredLevel", this, n"OnBedCredFactChanged");
  }

  private func UnsubscribeFromBedCredFact() -> Void {
    if this.m_bedCredListenerID == 0u {
      return;
    }

    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.UnregisterListener(n"JoyBedCredLevel", this.m_bedCredListenerID);
    }
    this.m_bedCredListenerID = 0u;
  }

  // Fired automatically by QuestsSystem whenever "JoyBedCredLevel" changes
  public func OnBedCredFactChanged(val: Int32) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.enabled || !settings.enableNegotiableAffectionIntegration) {
      return;
    }

    let oldLevel = this.m_playerBedCredLevel;
    let newLevel = this.ClampBedCred(val);

    if newLevel != oldLevel {
      this.HandleBedCredLevelChange(oldLevel, newLevel);
    }
  }

  public func FetchBedCredLevelFromFacts() -> Int32 {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return 0;
    }

    return this.ClampBedCred(quests.GetFact(n"JoyBedCredLevel"));
  }

  private func ClampBedCred(val: Int32) -> Int32 {
    if val < 0 {
      return 0;
    }
    if val > 10 {
      return 10;
    }
    return val;
  }

  private func HandleBedCredLevelChange(oldLevel: Int32, newLevel: Int32) -> Void {
    this.m_playerBedCredLevel = newLevel;

    if IsDefined(this.m_negotiableAffectionTracker) {
      this.m_negotiableAffectionTracker.bedCredLevel = newLevel;
      if newLevel > oldLevel {
        this.m_negotiableAffectionTracker.totalBedCredEarned += (newLevel - oldLevel);
      }
      this.m_negotiableAffectionTracker.questProgress = Cast<Float>(newLevel) / 10.0;
    }

    // Queue event on player so other mods/systems can react to Bed Cred changes
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      let evt = new NegotiableAffectionBedCredChangeEvent();
      evt.previousBedCredLevel = oldLevel;
      evt.newBedCredLevel = newLevel;
      evt.bedCredGained = newLevel - oldLevel;
      player.QueueEvent(evt);
    }

    LogChannel(n"JoyDeck", "Bed Cred Level Changed: " + IntToString(oldLevel) + " -> " + IntToString(newLevel));

    if newLevel > oldLevel {
      this.CheckNewlyUnlockedJoyDeckLevels(oldLevel, newLevel);
    }
  }

  private func CheckNewlyUnlockedJoyDeckLevels(oldBedCred: Int32, newBedCred: Int32) -> Void {
    let level = 1;
    while level <= 10 {
      let requiredBedCred = this.GetBedCredLevelRequired(level);
      if newBedCred >= requiredBedCred && oldBedCred < requiredBedCred {
        this.OnJoyDeckLevelUnlocked(level);
      }
      level += 1;
    }
  }

  private func OnJoyDeckLevelUnlocked(joyDeckLevel: Int32) -> Void {
    let textMessage = this.GetMordeakTextForLevel(joyDeckLevel);
    LogChannel(n"JoyDeck", "MORDEAK TECHNICA [Lv." + IntToString(joyDeckLevel) + "]: " + textMessage);
    this.ShowNotification("Mordeak Technica: " + textMessage);
  }

  // ============================================================================
  // MORDEAK TECHNICA FLAVOR TEXT & NOTIFICATIONS
  // ============================================================================

  public func GetMordeakTextForLevel(level: Int32) -> String {
    switch level {
      case 1:
        return "Welcome to the Family, Choom. Level 1 Joyware unlocked. Visit any supported ripper. Let's get you wired.";
      case 2:
        return "You're making smart moves. Level 2 Joyware is live. Your cortex is ready for more. The rippers are waiting.";
      case 3:
        return "Negotiating like a pro. Level 3 Joyware unlocked. Your affection game is worth the upgrade. We noticed.";
      case 4:
        return "You're one of us now. Level 4 Joyware ready for install. That Negotiable Affection? Our bread and butter.";
      case 5:
        return "Elite tier reached. Level 5 Joyware — mid-game threshold. This is where the real money moves.";
      case 6:
        return "VIP Status. Level 6 Joyware unlocked. You're not just a customer anymore, choom. You're a valued asset.";
      case 7:
        return "Platinum Tier. Level 7 Joyware is yours. This chrome is the stuff legends are wired with.";
      case 8:
        return "Diamond Tier activated. Level 8 Joyware — late-game excellence. Rippers reserve their best work for clients like you.";
      case 9:
        return "Legend Status approaching. Level 9 Joyware ready. One upgrade away from Godlike tier. Make it count.";
      case 10:
        return "GODLIKE. Level 10 Joyware — Joyware Perfection unlocked. You didn't just buy chrome, choom. You became it.";
      default:
        return "Joyware upgrade available. Visit your local ripper. Mordeak Technica has what you need.";
    }
  }

  private func ShowNotification(message: String) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 5.0;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }

  // ============================================================================
  // GETTERS
  // ============================================================================

  public func GetPlayerBedCredLevel() -> Int32 {
    return this.m_playerBedCredLevel;
  }

  public func GetInstalledJoyDeckLevel() -> Int32 {
    return this.m_installedJoyDeckLevel;
  }

  public func GetNegotiableAffectionData() -> ref<NegotiableAffectionData> {
    return this.m_negotiableAffectionTracker;
  }

  public func GetUpgradeTiers() -> array<ref<JoyDeckUpgradeTier>> {
    return this.m_upgradeTiers;
  }
}
