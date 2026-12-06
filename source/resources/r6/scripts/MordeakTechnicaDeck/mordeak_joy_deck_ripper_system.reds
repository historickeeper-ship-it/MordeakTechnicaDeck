// Mordeak Technica - Joy Deck Ripper System
// Negotiable Affection Integration with Ripper-Locked Installations & Upgrades.
// Bed Cred Levels (tracked via Negotiable Affection fact "na_bed_cred_level", NOT spent)
// + Eddie Costs (TransactionSystem) at 8 supported Night City ripperdocs.

module MordeakTechnica.Decks.JoyRipper

import MordeakTechnica.Settings.*
import MordeakTechnica.Phone.*

public class MordeakJoyStatusReplyDelegate extends MordeakPhoneReplyDelegate {
  private let m_ripperSys: wref<JoyDeckRipperSystem>;

  public static func Create(sys: ref<JoyDeckRipperSystem>) -> ref<MordeakJoyStatusReplyDelegate> {
    let d = new MordeakJoyStatusReplyDelegate();
    d.m_ripperSys = sys;
    return d;
  }

  public func BuildReply(player: wref<PlayerPuppet>) -> String {
    if IsDefined(this.m_ripperSys) && IsDefined(player) {
      return this.m_ripperSys.BuildJoyDeckStatusMessage(player);
    }
    return "";
  }
}

// ==============================================================================
// EVENT CLASS: Fired when Negotiable Affection Bed Cred level changes
// ==============================================================================

public class NegotiableAffectionBedCredChangeEvent extends Event {
  public let previousBedCredLevel: Int32;
  public let newBedCredLevel: Int32;
  public let bedCredGained: Int32;
}

// ==============================================================================
// PERIODIC REMINDER CALLBACK (Reminds V via Mordeak text when an upgrade awaits)
// ==============================================================================

public class MordeakJoyReminderCallback extends DelayCallback {
  private let m_ripperSys: wref<JoyDeckRipperSystem>;

  public static func Create(sys: wref<JoyDeckRipperSystem>) -> ref<MordeakJoyReminderCallback> {
    let callback = new MordeakJoyReminderCallback();
    callback.m_ripperSys = sys;
    return callback;
  }

  public func Call() -> Void {
    if IsDefined(this.m_ripperSys) {
      this.m_ripperSys.OnReminderTick();
    }
  }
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
  private let m_reminderDelayID: DelayID;
  private let m_isAttached: Bool;
  private let m_lastReminderTime: Float;

  public static func Get(game: GameInstance) -> ref<JoyDeckRipperSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Decks.JoyRipper.JoyDeckRipperSystem") as JoyDeckRipperSystem;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_lastReminderTime = -9999.0;
    ArrayClear(this.m_rippers);
    ArrayClear(this.m_upgradeTiers);
    this.m_negotiableAffectionTracker = new NegotiableAffectionData();
    this.m_bedCredListenerID = 0u;

    this.SetupRippers();
    this.SetupUpgradeTiers();

    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
  }

  private func OnDetach() -> Void {
    this.m_isAttached = false;
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.UnregisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.CancelReminderTick();
    this.UnsubscribeFromBedCredFact();
    ArrayClear(this.m_rippers);
    ArrayClear(this.m_upgradeTiers);
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      return;
    }

    this.CancelReminderTick();
    this.UnsubscribeFromBedCredFact();
    this.SyncFromQuestFacts();
    this.SubscribeToBedCredFact();
    this.ScheduleReminderTick(600.0);

    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SetMordeakReplyDelegate(MordeakJoyStatusReplyDelegate.Create(this));
    }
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

    // Joy Deck is a quest reward only — require V to already own it before upgrading
    if this.GetOwnedJoyDeckTier(player) <= 0 {
      this.ShowNotification("No Joy Deck detected. Complete the Joy Deck unlock quest first.");
      return false;
    }

    // Deduct Eddies
    let cost = this.GetInstallationCost(upgradeLevel);
    if cost > 0 {
      ts.RemoveItem(player, MarketSystem.Money(), cost);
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
      FTLog("[JoyDeck] Upgraded Joy Deck Level " + IntToString(level) + " at " + ripperLoc.ripperName);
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

    this.m_playerBedCredLevel = this.FetchBedCredLevelFromFacts();
    this.m_installedJoyDeckLevel = quests.GetFact(n"mordeak_joy_deck_level");

    if IsDefined(this.m_negotiableAffectionTracker) {
      this.m_negotiableAffectionTracker.bedCredLevel = this.m_playerBedCredLevel;
      this.m_negotiableAffectionTracker.questProgress = ClampF(Cast<Float>(this.m_playerBedCredLevel) / 10.0, 0.0, 1.0);
      this.m_negotiableAffectionTracker.questStartDate = GameInstance.GetTimeSystem(game).GetGameTime();
    }
  }

  private func SubscribeToBedCredFact() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    this.m_bedCredListenerID = quests.RegisterListener(n"na_bed_cred_level", this, n"OnBedCredFactChanged");
  }

  private func UnsubscribeFromBedCredFact() -> Void {
    if this.m_bedCredListenerID == 0u {
      return;
    }

    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.UnregisterListener(n"na_bed_cred_level", this.m_bedCredListenerID);
    }
    this.m_bedCredListenerID = 0u;
  }

  // Fired automatically by QuestsSystem whenever "na_bed_cred_level" changes
  public func OnBedCredFactChanged(val: Int32) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.enabled || !settings.enableNegotiableAffectionIntegration) {
      return;
    }

    let oldLevel = this.m_playerBedCredLevel;
    let newLevel = this.FetchBedCredLevelFromFacts();

    if newLevel != oldLevel {
      this.HandleBedCredLevelChange(oldLevel, newLevel);
    }
  }

  public func FetchBedCredLevelFromFacts() -> Int32 {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return 0;
    }

    // Negotiable Affection stores live Bed Cred in "na_bed_cred_level"
    // (fallback to legacy "JoyBedCredLevel" if manually set)
    let naLevel = quests.GetFact(n"na_bed_cred_level");
    let legacyLevel = quests.GetFact(n"JoyBedCredLevel");
    let best = naLevel > legacyLevel ? naLevel : legacyLevel;
    return this.ClampBedCred(best);
  }

  private func ClampBedCred(val: Int32) -> Int32 {
    if val < 0 {
      return 0;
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

    FTLog("[JoyDeck] Bed Cred Level Changed: " + IntToString(oldLevel) + " -> " + IntToString(newLevel));

    if newLevel > oldLevel {
      let oldTier = this.GetUnlockedDeckTierForBedCred(oldLevel);
      let newTier = this.GetUnlockedDeckTierForBedCred(newLevel);

      if newTier > oldTier && IsDefined(player) && this.IsBedCredUpgradeGateActive() {
        let ownedTier = this.GetOwnedJoyDeckTier(player);
        if ownedTier > 0 && ownedTier < newTier {
          this.SendMordeakText(this.GetTierUnlockMordeakText(newTier, newLevel));
          this.m_lastReminderTime = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        } else {
          this.CheckNewlyUnlockedJoyDeckLevels(oldLevel, newLevel);
        }
      } else {
        this.CheckNewlyUnlockedJoyDeckLevels(oldLevel, newLevel);
      }
    }
  }

  // ============================================================================
  // BED CRED-GATED RIPPERDOC UPGRADE SYSTEM (Negotiable Affection #31612)
  // Joy Deck MUST be upgraded at a ripperdoc, gated by Negotiable Affection
  // Bed Cred levels (T2: 2, T3: 4, T4: 7, T5: 10).
  // Turn OFF "Require Bed Cred for Joy Deck Upgrades", "Enforce Requirements",
  // or "Enable Negotiable Affection Integration" in F8 settings to bypass.
  // ============================================================================

  public func IsBedCredUpgradeGateActive() -> Bool {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if !IsDefined(settings) {
      return true;
    }
    return settings.enabled
      && settings.enforceRequirements
      && settings.requireBedCredForUnlock
      && settings.enableNegotiableAffectionIntegration;
  }

  public func QualityToTier(quality: gamedataQuality) -> Int32 {
    switch quality {
      case gamedataQuality.Common:
      case gamedataQuality.CommonPlus:
        return 1;
      case gamedataQuality.Uncommon:
      case gamedataQuality.UncommonPlus:
        return 2;
      case gamedataQuality.Rare:
      case gamedataQuality.RarePlus:
        return 3;
      case gamedataQuality.Epic:
      case gamedataQuality.EpicPlus:
        return 4;
      case gamedataQuality.Legendary:
      case gamedataQuality.LegendaryPlus:
      case gamedataQuality.LegendaryPlusPlus:
        return 5;
      default:
        return 1;
    }
  }

  public func GetRequiredBedCredForDeckTier(tier: Int32) -> Int32 {
    if tier <= 1 {
      return 0;
    }
    if !this.IsBedCredUpgradeGateActive() {
      return 0;
    }

    let baseReq = 10;
    switch tier {
      case 2:
        baseReq = 2;
        break;
      case 3:
        baseReq = 4;
        break;
      case 4:
        baseReq = 7;
        break;
      default:
        baseReq = 10;
        break;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) {
      let scaled = CeilF(Cast<Float>(baseReq) * settings.bedCredRequirementMultiplier);
      if scaled < 1 {
        return 1;
      }
      return scaled > 10 ? 10 : scaled;
    }
    return baseReq;
  }

  public func GetUnlockedDeckTierForBedCred(bedCred: Int32) -> Int32 {
    let unlocked = 1;
    let t = 2;
    while t <= 5 {
      if bedCred >= this.GetRequiredBedCredForDeckTier(t) {
        unlocked = t;
      }
      t += 1;
    }
    return unlocked;
  }

  public func CanPlayerUpgradeJoyDeckFromQuality(currentQuality: gamedataQuality) -> Bool {
    if !this.IsBedCredUpgradeGateActive() {
      return true;
    }

    let nextTier = this.QualityToTier(currentQuality) + 1;
    if nextTier > 5 {
      return false;
    }

    let bedCred = this.FetchBedCredLevelFromFacts();
    let reqCred = this.GetRequiredBedCredForDeckTier(nextTier);
    return bedCred >= reqCred;
  }

  public func GetJoyDeckTDBIDForTier(tier: Int32) -> TweakDBID {
    switch tier {
      case 2:
        return t"Items.Mordeak_JoyDeck_Uncommon";
      case 3:
        return t"Items.Mordeak_JoyDeck_Rare";
      case 4:
        return t"Items.Mordeak_JoyDeck_Epic";
      case 5:
        return t"Items.Mordeak_JoyDeck_Legendary";
      default:
        return t"Items.Mordeak_JoyDeck";
    }
  }

  public func GetTierForJoyDeckTDBID(tdbid: TweakDBID) -> Int32 {
    if tdbid == t"Items.Mordeak_JoyDeck_Legendary" {
      return 5;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Epic" {
      return 4;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Rare" {
      return 3;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Uncommon" {
      return 2;
    }
    if tdbid == t"Items.Mordeak_JoyDeck" {
      return 1;
    }
    return 0;
  }

  private func ResolveJoyDeckItemTier(itemData: wref<gameItemData>) -> Int32 {
    if !IsDefined(itemData) {
      return 0;
    }
    let idTier = this.GetTierForJoyDeckTDBID(ItemID.GetTDBID(itemData.GetID()));
    if !itemData.HasTag(n"JoyDeck") && idTier <= 0 {
      return 0;
    }
    let qualityTier = this.QualityToTier(RPGManager.GetItemDataQuality(itemData));
    return qualityTier > idTier ? qualityTier : idTier;
  }

  public func GetOwnedJoyDeckTier(player: wref<PlayerPuppet>) -> Int32 {
    if !IsDefined(player) {
      return 0;
    }

    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    if !IsDefined(ts) {
      return 0;
    }

    let bestTier = 0;

    // 1. Check all equipped SystemReplacementCW slots directly (seed-agnostic; catches ripperdoc-upgraded decks)
    let eqData = EquipmentSystem.GetData(player);
    if IsDefined(eqData) {
      let slotCount = eqData.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true);
      let slotIdx = 0;
      while slotIdx < slotCount {
        let equippedID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.SystemReplacementCW, slotIdx);
        if ItemID.IsValid(equippedID) {
          let equippedData = ts.GetItemData(player, equippedID);
          let eqTier = this.ResolveJoyDeckItemTier(equippedData);
          if eqTier > bestTier {
            bestTier = eqTier;
          }
        }
        slotIdx += 1;
      }
    }

    // 2. Check all inventory/equipped items tagged "JoyDeck" (seed-agnostic for upgraded/plus tiers)
    let ownedDecks: array<wref<gameItemData>>;
    ts.GetItemListByTag(player, n"JoyDeck", ownedDecks);
    let i = 0;
    while i < ArraySize(ownedDecks) {
      let itemTier = this.ResolveJoyDeckItemTier(ownedDecks[i]);
      if itemTier > bestTier {
        bestTier = itemTier;
      }
      i += 1;
    }

    if bestTier > 0 {
      return bestTier;
    }

    // 3. Fallback unseeded TDBID check
    let t = 5;
    while t >= 1 {
      let deckID = ItemID.FromTDBID(this.GetJoyDeckTDBIDForTier(t));
      if ts.GetItemQuantity(player, deckID) > 0 {
        return t;
      }
      t -= 1;
    }
    return 0;
  }

  // ============================================================================
  // MORDEAK TECHNICA TEXT REMINDERS (Joyware Line #33064 Voice)
  // ============================================================================

  private func ScheduleReminderTick(delaySeconds: Float) -> Void {
    if !this.m_isAttached {
      return;
    }
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      this.m_reminderDelayID = delaySys.DelayCallback(MordeakJoyReminderCallback.Create(this), delaySeconds, false);
    }
  }

  private func CancelReminderTick() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_reminderDelayID);
    }
  }

  public func GetEquippedJoyDeckTier(player: wref<PlayerPuppet>) -> Int32 {
    if !IsDefined(player) {
      return 0;
    }

    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    let eqData = EquipmentSystem.GetData(player);
    if !IsDefined(ts) || !IsDefined(eqData) {
      return 0;
    }

    let bestTier = 0;
    let slotCount = eqData.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true);
    let slotIdx = 0;
    while slotIdx < slotCount {
      let equippedID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.SystemReplacementCW, slotIdx);
      if ItemID.IsValid(equippedID) {
        let equippedData = ts.GetItemData(player, equippedID);
        let eqTier = this.ResolveJoyDeckItemTier(equippedData);
        if eqTier > bestTier {
          bestTier = eqTier;
        }
      }
      slotIdx += 1;
    }
    return bestTier;
  }

  public func OnReminderTick() -> Void {
    if !this.m_isAttached {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    let player = GetPlayer(game);

    if IsDefined(player) && (!IsDefined(settings) || (settings.enabled && settings.autoUnlockLevels)) {
      let equippedTier = this.GetEquippedJoyDeckTier(player);

      // Only send Joy Deck upgrade & Tier 5 verification texts while the Joy Deck is equipped
      if equippedTier >= 5 {
        let ts = GameInstance.GetTransactionSystem(game);
        let certID = ItemID.FromTDBID(t"Items.Mordeak_JoyDeck_MasterCertificate");
        if IsDefined(ts) && ts.GetItemQuantity(player, certID) <= 0 {
          ts.GiveItem(player, certID, 1);
          this.SendMordeakText("Tier 5 (Legendary) Joy Deck install verified. Enclosed: your Mordeak Technica Master Certificate. Welcome to the top shelf, choom. - MT");
        }
      } else if equippedTier > 0 && this.IsBedCredUpgradeGateActive() {
        this.CheckAndSendUpgradeReminder(player, false);
      }
    }

    // Re-check every 10 minutes
    this.ScheduleReminderTick(600.0);
  }

  public func CheckAndSendUpgradeReminder(player: wref<PlayerPuppet>, forceSend: Bool) -> Void {
    if !IsDefined(player) || !this.IsBedCredUpgradeGateActive() {
      return;
    }

    let equippedTier = this.GetEquippedJoyDeckTier(player);
    if equippedTier <= 0 || equippedTier >= 5 {
      return;
    }

    let bedCred = this.FetchBedCredLevelFromFacts();
    let unlockedTier = this.GetUnlockedDeckTierForBedCred(bedCred);
    if unlockedTier <= equippedTier {
      return;
    }

    let now = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
    if !forceSend && (now - this.m_lastReminderTime) < 1200.0 {
      return;
    }

    this.m_lastReminderTime = now;
    this.SendMordeakText(this.GetTierReminderMordeakText(equippedTier, unlockedTier, bedCred));
  }

  public func BuildJoyDeckStatusMessage(player: wref<PlayerPuppet>) -> String {
    if !IsDefined(player) {
      return "";
    }

    let ownedTier = this.GetOwnedJoyDeckTier(player);
    if ownedTier <= 0 {
      return "No registered Joy Deck detected on your neural port, valued client. Complete your Mordeak Technica invitation first to receive Tier 1 hardware, then visit any ripperdoc for upgrades. - MT";
    }

    if ownedTier >= 5 {
      return "Tier 5 (Legendary) Joy Deck confirmed. Peak Joyware Perfection — even our back-alley chop-docs have nothing left to sell you, choom. - MT";
    }

    if !this.IsBedCredUpgradeGateActive() {
      return "Velvet-line bypass active in settings — your Tier " + IntToString(ownedTier) + " Joy Deck is cleared for Tier " + IntToString(ownedTier + 1) + " upgrades at any ripperdoc, no Bed Cred required. - MT";
    }

    let bedCred = this.FetchBedCredLevelFromFacts();
    let unlockedTier = this.GetUnlockedDeckTierForBedCred(bedCred);
    if unlockedTier > ownedTier {
      this.m_lastReminderTime = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
      return this.GetTierReminderMordeakText(ownedTier, unlockedTier, bedCred);
    }

    let nextTier = ownedTier + 1;
    let reqCred = this.GetRequiredBedCredForDeckTier(nextTier);
    return "Account check complete — your Tier " + IntToString(ownedTier) + " Joy Deck needs Negotiable Affection Bed Cred Level " + IntToString(reqCred) + " for Tier " + IntToString(nextTier) + " ripperdoc authorization (Current: " + IntToString(bedCred) + "). Put in a few more shifts around Night City and check back with us. - MT";
  }

  public func SendJoyDeckUpgradeStatusText(player: wref<PlayerPuppet>) -> Void {
    let text = this.BuildJoyDeckStatusMessage(player);
    if Equals(text, "") {
      return;
    }

    // Do not unlock Mordeak Technica in the phone book before V owns a Joy Deck
    if this.GetOwnedJoyDeckTier(player) <= 0 {
      let msg: SimpleScreenMessage;
      msg.isShown = true;
      msg.duration = 7.0;
      msg.message = "Mordeak Technica: " + text;
      GameInstance.GetBlackboardSystem(this.GetGameInstance())
        .Get(GetAllBlackboardDefs().UI_Notifications)
        .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
      return;
    }

    this.SendMordeakText(text);
  }

  public func GetTierUnlockMordeakText(unlockedTier: Int32, bedCred: Int32) -> String {
    switch unlockedTier {
      case 2:
        return "Word travels fast down Jig-Jig Street, valued client. Bed Cred " + IntToString(bedCred) + " logged — your Joy Deck is cleared for a Tier 2 (Uncommon) firmware flash. Drop by your favorite back-alley chop-doc to install the upgrade. Discretion guaranteed; warranty still void in six districts. - MT";
      case 3:
        return "High-friction performance noted, choom. Bed Cred " + IntToString(bedCred) + " puts you on our VIP roster — Tier 3 (Rare) Joy Deck hardware is now authorized. Slide into any trusted ripperdoc chair to get chipped up. Velvet Ropes and Heart Stopper don't install themselves. - MT";
      case 4:
        return "Platinum clientele only. Bed Cred " + IntToString(bedCred) + " verified — your Joy Deck is approved for Tier 4 (Epic) Joyware tuning. Book a chair at your local chop-doc (Fingers, Bucks, or Stadium) and upgrade your chrome. Keep the clientele smiling and the eddies flowing. - MT";
      case 5:
        return "Bed Cred " + IntToString(bedCred) + " — certified Night City legend. Your Joy Deck is cleared for our flagship Tier 5 (Legendary) Joyware Perfection build. Hit a ripperdoc to finish the install and unlock Negotiable Fate. You didn't just buy Mordeak chrome, choom — you're the brochure. - MT";
      default:
        return "Your Joy Deck is cleared for an upgrade at any supported Night City ripperdoc. Smooth operators don't leave firmware on the table. - MT";
    }
  }

  public func GetTierReminderMordeakText(ownedTier: Int32, unlockedTier: Int32, bedCred: Int32) -> String {
    return "Still running Tier " + IntToString(ownedTier) + " chrome on Bed Cred " + IntToString(bedCred) + ", valued client? You're cleared for a Tier " + IntToString(unlockedTier) + " Joy Deck upgrade — swing by any Night City chop-doc before your competition catches on. Smooth operators don't leave firmware on the table. - MT";
  }

  // Routes through NightlyNow Core phone SMS (Mordeak Technica contact) with native HUD fallback
  public func SendMordeakText(message: String) -> Void {
    FTLog("[JoyDeck] " + message);
    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SendMordeakSMS(message);
      return;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 8.0;
    msg.message = "Mordeak Technica: " + message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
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
    FTLog("[JoyDeck] MORDEAK TECHNICA [Lv." + IntToString(joyDeckLevel) + "]: " + textMessage);
    this.SendMordeakText(textMessage);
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

  public func GetUpgradeCostMultiplierForCurrentQuality(quality: gamedataQuality) -> Float {
    let nextTier = this.QualityToTier(quality) + 1;
    let mult = 3.25;

    switch nextTier {
      case 2:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.JoyDeck.Tiers.Tier2.upgradeCostMultiplier", 1.75);
        break;
      case 3:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.JoyDeck.Tiers.Tier3.upgradeCostMultiplier", 2.25);
        break;
      case 4:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.JoyDeck.Tiers.Tier4.upgradeCostMultiplier", 2.75);
        break;
      default:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.JoyDeck.Tiers.Tier5.upgradeCostMultiplier", 3.25);
        break;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) {
      if !settings.enforceRequirements {
        return 1.0;
      }
      mult = mult * settings.costMultiplier;
    }

    return mult > 1.0 ? mult : 1.0;
  }

  public func GetUpgradeTiers() -> array<ref<JoyDeckUpgradeTier>> {
    return this.m_upgradeTiers;
  }
}

// ==============================================================================
// CRAFTING / RIPPERDOC UPGRADE GATE & COST MULTIPLIER FOR JOY DECK
// Joy Deck MUST be upgraded at a ripperdoc, gated by Negotiable Affection
// Bed Cred levels (T2: 2, T3: 4, T4: 7, T5: 10) unless bypassed in DVRCF settings.
// ==============================================================================

@wrapMethod(CraftingSystem)
public final const func GetItemFinalUpgradeCost(itemData: wref<gameItemData>) -> array<IngredientData> {
  let ingredients = wrappedMethod(itemData);
  if !IsDefined(itemData) || !itemData.HasTag(n"JoyDeck") {
    return ingredients;
  }

  let joyRipper = JoyDeckRipperSystem.Get(this.GetGameInstance());
  if !IsDefined(joyRipper) {
    return ingredients;
  }

  let mult = joyRipper.GetUpgradeCostMultiplierForCurrentQuality(RPGManager.GetItemDataQuality(itemData));
  if mult <= 1.0 {
    return ingredients;
  }

  let i = 0;
  while i < ArraySize(ingredients) {
    ingredients[i].quantity = CeilF(Cast<Float>(ingredients[i].quantity) * mult);
    i += 1;
  }
  return ingredients;
}

@wrapMethod(CraftingSystem)
public final const func CanItemBeUpgraded(itemData: wref<gameItemData>) -> Bool {
  let canUpgrade = wrappedMethod(itemData);
  if !canUpgrade || !IsDefined(itemData) || !itemData.HasTag(n"JoyDeck") {
    return canUpgrade;
  }

  let joyRipper = JoyDeckRipperSystem.Get(this.GetGameInstance());
  if !IsDefined(joyRipper) {
    return canUpgrade;
  }

  return joyRipper.CanPlayerUpgradeJoyDeckFromQuality(RPGManager.GetItemDataQuality(itemData));
}
