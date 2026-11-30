// Mordeak Technica - Vendor Integration & Dynamic Pricing System
// Companion script to r6/tweaks/MordeakTechnicaDeck/vendors.yaml.
// Vendor stock injection is handled natively by TweakXL (!append on Vendors.*).
// This system applies level-based dynamic pricing to all 48 tiered Mordeak quickhack
// programs (12 quickhacks x Tier 2/3/4/5) and tracks collection milestones.

module MordeakTechnica.Vendors

import MordeakTechnica.Settings.*

// ==============================================================================
// DATA CLASS
// ==============================================================================

public class MordeakVendorShardEntry {
  public let shardName: String;
  public let itemTDBID: TweakDBID;
  public let itemT3TDBID: TweakDBID;
  public let itemT4TDBID: TweakDBID;
  public let itemT5TDBID: TweakDBID;
  public let basePrice: Int32;
}

// ==============================================================================
// MAIN VENDOR INTEGRATION SYSTEM
// ==============================================================================

public class MordeakVendorIntegration extends ScriptableSystem {
  private let m_kabukiVendorID: TweakDBID;
  private let m_jigJigVendorID: TweakDBID;
  private let m_shards: array<ref<MordeakVendorShardEntry>>;

  public static func Get(game: GameInstance) -> ref<MordeakVendorIntegration> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Vendors.MordeakVendorIntegration") as MordeakVendorIntegration;
  }

  private func OnAttach() -> Void {
    this.m_kabukiVendorID = t"Vendors.wat_kab_netrunner_01";
    this.m_jigJigVendorID = t"Vendors.wbr_jpn_netrunner_01";
    ArrayClear(this.m_shards);
    this.InitializeCatalog();
  }

  private func OnDetach() -> Void {
    ArrayClear(this.m_shards);
  }

  private func InitializeCatalog() -> Void {
    this.RegisterEntry(
      "PhantomPulse",
      t"Items.Mordeak_PhantomPulseProgram",
      t"Items.Mordeak_PhantomPulseProgram_Rare",
      t"Items.Mordeak_PhantomPulseProgram_Epic",
      t"Items.Mordeak_PhantomPulseProgram_Legendary",
      1500
    );
    this.RegisterEntry(
      "SkimLedger",
      t"Items.Mordeak_SkimLedgerProgram",
      t"Items.Mordeak_SkimLedgerProgram_Rare",
      t"Items.Mordeak_SkimLedgerProgram_Epic",
      t"Items.Mordeak_SkimLedgerProgram_Legendary",
      2000
    );
    this.RegisterEntry(
      "SiphonCharge",
      t"Items.Mordeak_SiphonChargeProgram",
      t"Items.Mordeak_SiphonChargeProgram_Rare",
      t"Items.Mordeak_SiphonChargeProgram_Epic",
      t"Items.Mordeak_SiphonChargeProgram_Legendary",
      2000
    );
    this.RegisterEntry(
      "DeadZonePing",
      t"Items.Mordeak_DeadZonePingProgram",
      t"Items.Mordeak_DeadZonePingProgram_Rare",
      t"Items.Mordeak_DeadZonePingProgram_Epic",
      t"Items.Mordeak_DeadZonePingProgram_Legendary",
      2200
    );
    this.RegisterEntry(
      "BlackMarketSpoof",
      t"Items.Mordeak_BlackMarketSpoofProgram",
      t"Items.Mordeak_BlackMarketSpoofProgram_Rare",
      t"Items.Mordeak_BlackMarketSpoofProgram_Epic",
      t"Items.Mordeak_BlackMarketSpoofProgram_Legendary",
      2200
    );
    this.RegisterEntry(
      "DollhouseLoop",
      t"Items.Mordeak_DollhouseLoopProgram",
      t"Items.Mordeak_DollhouseLoopProgram_Rare",
      t"Items.Mordeak_DollhouseLoopProgram_Epic",
      t"Items.Mordeak_DollhouseLoopProgram_Legendary",
      2500
    );
    this.RegisterEntry(
      "ChromeTax",
      t"Items.Mordeak_ChromeTaxProgram",
      t"Items.Mordeak_ChromeTaxProgram_Rare",
      t"Items.Mordeak_ChromeTaxProgram_Epic",
      t"Items.Mordeak_ChromeTaxProgram_Legendary",
      2800
    );
    this.RegisterEntry(
      "FrictionBurn",
      t"Items.Mordeak_FrictionBurnProgram",
      t"Items.Mordeak_FrictionBurnProgram_Rare",
      t"Items.Mordeak_FrictionBurnProgram_Epic",
      t"Items.Mordeak_FrictionBurnProgram_Legendary",
      3000
    );
    this.RegisterEntry(
      "BadBatch",
      t"Items.Mordeak_BadBatchProgram",
      t"Items.Mordeak_BadBatchProgram_Rare",
      t"Items.Mordeak_BadBatchProgram_Epic",
      t"Items.Mordeak_BadBatchProgram_Legendary",
      3200
    );
    this.RegisterEntry(
      "VelvetLocking",
      t"Items.Mordeak_VelvetLockingProgram",
      t"Items.Mordeak_VelvetLockingProgram_Rare",
      t"Items.Mordeak_VelvetLockingProgram_Epic",
      t"Items.Mordeak_VelvetLockingProgram_Legendary",
      3400
    );
    this.RegisterEntry(
      "AlibiSpoof",
      t"Items.Mordeak_AlibiSpoofProgram",
      t"Items.Mordeak_AlibiSpoofProgram_Rare",
      t"Items.Mordeak_AlibiSpoofProgram_Epic",
      t"Items.Mordeak_AlibiSpoofProgram_Legendary",
      3800
    );
    this.RegisterEntry(
      "BlackoutTab",
      t"Items.Mordeak_BlackoutTabProgram",
      t"Items.Mordeak_BlackoutTabProgram_Rare",
      t"Items.Mordeak_BlackoutTabProgram_Epic",
      t"Items.Mordeak_BlackoutTabProgram_Legendary",
      4000
    );
  }

  private func RegisterEntry(
    shardName: String,
    itemT2: TweakDBID,
    itemT3: TweakDBID,
    itemT4: TweakDBID,
    itemT5: TweakDBID,
    basePrice: Int32
  ) -> Void {
    let entry = new MordeakVendorShardEntry();
    entry.shardName = shardName;
    entry.itemTDBID = itemT2;
    entry.itemT3TDBID = itemT3;
    entry.itemT4TDBID = itemT4;
    entry.itemT5TDBID = itemT5;
    entry.basePrice = basePrice;
    ArrayPush(this.m_shards, entry);
  }

  // ============================================================================
  // CATALOG & DYNAMIC PRICING QUERIES
  // ============================================================================

  public func IsMordeakQuickhackItem(itemTDBID: TweakDBID) -> Bool {
    let i = 0;
    while i < ArraySize(this.m_shards) {
      let s = this.m_shards[i];
      if Equals(itemTDBID, s.itemTDBID)
        || Equals(itemTDBID, s.itemT3TDBID)
        || Equals(itemTDBID, s.itemT4TDBID)
        || Equals(itemTDBID, s.itemT5TDBID) {
        return true;
      }
      i += 1;
    }
    return false;
  }

  public func GetShardPrice(shardName: String) -> Int32 {
    let i = 0;
    while i < ArraySize(this.m_shards) {
      if Equals(this.m_shards[i].shardName, shardName) {
        return this.m_shards[i].basePrice;
      }
      i += 1;
    }
    return 0;
  }

  public func GetDynamicPriceMultiplier(playerLevel: Int32) -> Float {
    let levelMult = 1.0;
    if playerLevel < 15 {
      levelMult = 1.30;
    } else if playerLevel < 20 {
      levelMult = 1.15;
    } else if playerLevel < 25 {
      levelMult = 1.00;
    } else {
      levelMult = 0.85;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) {
      if !settings.enforceRequirements {
        return 0.0;
      }
      levelMult = levelMult * settings.costMultiplier;
    }

    return levelMult;
  }

  public func GetDynamicPrice(shardName: String, playerLevel: Int32) -> Int32 {
    let basePrice = this.GetShardPrice(shardName);
    let mult = this.GetDynamicPriceMultiplier(playerLevel);
    let adjusted = Cast<Int32>(Cast<Float>(basePrice) * mult);
    return adjusted > 0 ? adjusted : 0;
  }

  public func GetKabukiVendorID() -> TweakDBID {
    return this.m_kabukiVendorID;
  }

  public func GetJigJigVendorID() -> TweakDBID {
    return this.m_jigJigVendorID;
  }

  public func GetAllEntries() -> array<ref<MordeakVendorShardEntry>> {
    return this.m_shards;
  }

  // ============================================================================
  // COLLECTION MILESTONES (Counts any tier T2-T5 owned per quickhack)
  // ============================================================================

  public func CheckCollectionMilestones(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) {
      return;
    }

    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    let quests = GameInstance.GetQuestsSystem(game);
    if !IsDefined(ts) || !IsDefined(quests) {
      return;
    }

    let ownedCount = 0;
    let i = 0;
    while i < ArraySize(this.m_shards) {
      let s = this.m_shards[i];
      if ts.GetItemQuantity(player, ItemID.FromTDBID(s.itemTDBID)) > 0
        || ts.GetItemQuantity(player, ItemID.FromTDBID(s.itemT3TDBID)) > 0
        || ts.GetItemQuantity(player, ItemID.FromTDBID(s.itemT4TDBID)) > 0
        || ts.GetItemQuantity(player, ItemID.FromTDBID(s.itemT5TDBID)) > 0 {
        ownedCount += 1;
      }
      i += 1;
    }

    let devData = PlayerDevelopmentSystem.GetData(player);

    if ownedCount >= 1 && quests.GetFact(n"mordeak_milestone_first_shard") <= 0 {
      quests.SetFact(n"mordeak_milestone_first_shard", 1);
      if IsDefined(devData) {
        devData.AddExperience(75, gamedataProficiencyType.StreetCred, telemetryLevelGainReason.Gameplay);
      }
      this.ShowNotification("Mordeak Technica: First custom quickhack acquired (+75 Street Cred).");
    }

    if ownedCount >= ArraySize(this.m_shards) && quests.GetFact(n"mordeak_milestone_all_shards") <= 0 {
      quests.SetFact(n"mordeak_milestone_all_shards", 1);
      if IsDefined(devData) {
        devData.AddExperience(500, gamedataProficiencyType.StreetCred, telemetryLevelGainReason.Gameplay);
      }
      this.ShowNotification("Mordeak Technica: Complete 12-program quickhack catalog collected (+500 Street Cred)!");
    }
  }

  private func ShowNotification(message: String) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 4.5;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }
}

// ==============================================================================
// DYNAMIC PRICING HOOK (Applies level scaling to tiered Mordeak quickhacks)
// ==============================================================================

@wrapMethod(MarketSystem)
public final static func GetBuyPrice(vendorObject: wref<GameObject>, itemID: ItemID) -> Int32 {
  let basePrice = wrappedMethod(vendorObject, itemID);
  if !IsDefined(vendorObject) || !ItemID.IsValid(itemID) {
    return basePrice;
  }

  let game = vendorObject.GetGame();
  let settings = MordeakDeckSettings.Get(game);
  if IsDefined(settings) && !settings.enabled {
    return basePrice;
  }

  let vendorSys = MordeakVendorIntegration.Get(game);
  if !IsDefined(vendorSys) || !vendorSys.IsMordeakQuickhackItem(ItemID.GetTDBID(itemID)) {
    return basePrice;
  }

  let player = GetPlayer(game);
  if !IsDefined(player) {
    return basePrice;
  }

  let stats = GameInstance.GetStatsSystem(game);
  let playerLevel = IsDefined(stats)
    ? Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Level))
    : 20;

  let mult = vendorSys.GetDynamicPriceMultiplier(playerLevel);
  if mult != 1.0 {
    let adjusted = Cast<Int32>(Cast<Float>(basePrice) * mult);
    return adjusted > 1 ? adjusted : 1;
  }
  return basePrice;
}
