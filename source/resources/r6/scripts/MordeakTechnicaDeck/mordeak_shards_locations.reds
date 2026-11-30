// Mordeak Technica - Quickhack Shards World Spawn & Collection Manager
// Places 48 Mordeak Technica quickhack program caches across all 6 Night City
// districts, the Badlands, and Dogtown using coordinates from quest_and_world.yaml.
// Displays proximity loot mappins (75m reveal radius), grants Items.Mordeak_*Program
// via TransactionSystem on arrival, checks Street Cred milestones, and persists
// collected caches via QuestsSystem facts.

module MordeakTechnica.Shards

import MordeakTechnica.Settings.*
import MordeakTechnica.Vendors.*

// ==============================================================================
// DATA CLASSES
// ==============================================================================

public class MordeakShardData {
  public let shardName: String;
  public let displayName: String;
  public let quality: gamedataQuality;
  public let price: Int32;
  public let itemTDBID: TweakDBID;
}

public class MordeakShardSpawnPoint {
  public let spawnIndex: Int32;
  public let zoneName: String;
  public let shardName: String;
  public let itemTDBID: TweakDBID;
  public let position: Vector4;
  public let collected: Bool;
  public let hasMappin: Bool;
  public let mappinID: NewMappinID;
}

// ==============================================================================
// PROXIMITY POLLING CALLBACK
// ==============================================================================

public class MordeakShardScanCallback extends DelayCallback {
  private let m_manager: wref<MordeakShardsLocationManager>;

  public static func Create(manager: wref<MordeakShardsLocationManager>) -> ref<MordeakShardScanCallback> {
    let cb = new MordeakShardScanCallback();
    cb.m_manager = manager;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_manager) {
      this.m_manager.OnScanTick();
    }
  }
}

// ==============================================================================
// MAIN SHARD LOCATION MANAGER
// ==============================================================================

public class MordeakShardsLocationManager extends ScriptableSystem {
  private let m_shards: array<ref<MordeakShardData>>;
  private let m_spawnPoints: array<ref<MordeakShardSpawnPoint>>;
  private let m_scanDelayID: DelayID;
  private let m_isAttached: Bool;

  public static func Get(game: GameInstance) -> ref<MordeakShardsLocationManager> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Shards.MordeakShardsLocationManager") as MordeakShardsLocationManager;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    ArrayClear(this.m_shards);
    ArrayClear(this.m_spawnPoints);

    this.InitializeShards();
    this.InitializeSpawnPoints();
    this.SyncCollectedFacts();
    this.ScheduleNextScan();
  }

  private func OnDetach() -> Void {
    this.m_isAttached = false;
    this.CancelScan();
    this.ClearAllMappins();
    ArrayClear(this.m_shards);
    ArrayClear(this.m_spawnPoints);
  }

  // ============================================================================
  // SHARD CATALOG (Aligned 1:1 with quickhacks.yaml)
  // ============================================================================

  private func InitializeShards() -> Void {
    this.RegisterShard("SkimLedger", "Quickhack Shard: Skim Ledger", gamedataQuality.Rare, 5000, t"Items.Mordeak_SkimLedgerProgram");
    this.RegisterShard("PhantomPulse", "Quickhack Shard: Phantom Pulse", gamedataQuality.Uncommon, 2000, t"Items.Mordeak_PhantomPulseProgram");
    this.RegisterShard("DeadZonePing", "Quickhack Shard: Dead-Zone Ping", gamedataQuality.Rare, 5500, t"Items.Mordeak_DeadZonePingProgram");
    this.RegisterShard("SiphonCharge", "Quickhack Shard: Siphon Charge", gamedataQuality.Rare, 5000, t"Items.Mordeak_SiphonChargeProgram");
    this.RegisterShard("DollhouseLoop", "Quickhack Shard: Dollhouse Loop", gamedataQuality.Rare, 6000, t"Items.Mordeak_DollhouseLoopProgram");
    this.RegisterShard("BlackMarketSpoof", "Quickhack Shard: Black-Market Spoof", gamedataQuality.Rare, 5500, t"Items.Mordeak_BlackMarketSpoofProgram");
    this.RegisterShard("FrictionBurn", "Quickhack Shard: Friction Burn", gamedataQuality.Epic, 8500, t"Items.Mordeak_FrictionBurnProgram");
    this.RegisterShard("ChromeTax", "Quickhack Shard: Chrome Tax", gamedataQuality.Epic, 8000, t"Items.Mordeak_ChromeTaxProgram");
    this.RegisterShard("BadBatch", "Quickhack Shard: Bad Batch", gamedataQuality.Epic, 9000, t"Items.Mordeak_BadBatchProgram");
    this.RegisterShard("VelvetLocking", "Quickhack Shard: Velvet Locking", gamedataQuality.Epic, 9500, t"Items.Mordeak_VelvetLockingProgram");
    this.RegisterShard("AlibiSpoof", "Quickhack Shard: Alibi Spoof", gamedataQuality.Legendary, 15000, t"Items.Mordeak_AlibiSpoofProgram");
    this.RegisterShard("BlackoutTab", "Quickhack Shard: Blackout Tab", gamedataQuality.Legendary, 16000, t"Items.Mordeak_BlackoutTabProgram");
  }

  private func RegisterShard(
    name: String,
    displayName: String,
    quality: gamedataQuality,
    price: Int32,
    itemTDBID: TweakDBID
  ) -> Void {
    let shard = new MordeakShardData();
    shard.shardName = name;
    shard.displayName = displayName;
    shard.quality = quality;
    shard.price = price;
    shard.itemTDBID = itemTDBID;
    ArrayPush(this.m_shards, shard);
  }

  // ============================================================================
  // SPAWN POINTS (Reads 48 caches across 8 zones from quest_and_world.yaml)
  // ============================================================================

  private func InitializeSpawnPoints() -> Void {
    let positions = TweakDBInterface.GetVector3Array(t"MordeakTechnica.WorldSpawns.CachePositions");
    let programNames = TweakDBInterface.GetStringArray(t"MordeakTechnica.WorldSpawns.CacheProgramNames");
    let zoneNames = TweakDBInterface.GetStringArray(t"MordeakTechnica.WorldSpawns.CacheZones");

    let count = ArraySize(positions);
    if ArraySize(programNames) < count {
      count = ArraySize(programNames);
    }

    let i = 0;
    while i < count {
      let shard = this.GetShard(programNames[i]);
      if IsDefined(shard) {
        let p = positions[i];
        let zone = i < ArraySize(zoneNames) ? zoneNames[i] : "Night City";
        this.AddSpawnPoint(i, zone, shard, new Vector4(p.X, p.Y, p.Z, 1.0));
      }
      i += 1;
    }
  }

  private func AddSpawnPoint(index: Int32, zoneName: String, shard: ref<MordeakShardData>, pos: Vector4) -> Void {
    let sp = new MordeakShardSpawnPoint();
    sp.spawnIndex = index;
    sp.zoneName = zoneName;
    sp.shardName = shard.shardName;
    sp.itemTDBID = shard.itemTDBID;
    sp.position = pos;
    sp.collected = false;
    sp.hasMappin = false;
    ArrayPush(this.m_spawnPoints, sp);
  }

  private func GetCollectedFactName(spawnIndex: Int32) -> CName {
    return StringToName("mordeak_shard_cache_" + IntToString(spawnIndex));
  }

  private func SyncCollectedFacts() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    let i = 0;
    while i < ArraySize(this.m_spawnPoints) {
      let factName = this.GetCollectedFactName(this.m_spawnPoints[i].spawnIndex);
      this.m_spawnPoints[i].collected = quests.GetFact(factName) > 0;
      i += 1;
    }
  }

  // ============================================================================
  // PROXIMITY SCANNING, MAPPINS & COLLECTION
  // ============================================================================

  private func ScheduleNextScan() -> Void {
    if !this.m_isAttached {
      return;
    }

    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      this.m_scanDelayID = delaySys.DelayCallback(MordeakShardScanCallback.Create(this), 3.0, false);
    }
  }

  private func CancelScan() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_scanDelayID);
    }
  }

  public func OnScanTick() -> Void {
    if !this.m_isAttached {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && !settings.enabled {
      this.ScheduleNextScan();
      return;
    }

    let player = GetPlayer(game);
    if !IsDefined(player) {
      this.ScheduleNextScan();
      return;
    }

    let revealRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.WorldSpawns.mappinRevealRadius", 75.0);
    let hideRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.WorldSpawns.mappinHideRadius", 95.0);
    let pickupRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.WorldSpawns.pickupRadius", 3.5);

    let playerPos = player.GetWorldPosition();
    let i = 0;
    while i < ArraySize(this.m_spawnPoints) {
      let sp = this.m_spawnPoints[i];
      if !sp.collected {
        let dist2D = Vector4.Distance2D(playerPos, sp.position);
        if dist2D <= pickupRadius {
          this.CollectSpawnPoint(sp, player);
        } else if dist2D <= revealRadius {
          this.ShowMappinForSpawn(sp);
        } else if sp.hasMappin && dist2D > hideRadius {
          this.HideMappinForSpawn(sp);
        }
      }
      i += 1;
    }

    this.ScheduleNextScan();
  }

  private func CollectSpawnPoint(sp: ref<MordeakShardSpawnPoint>, player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      ts.GiveItem(player, ItemID.FromTDBID(sp.itemTDBID), 1);
    }

    sp.collected = true;
    this.HideMappinForSpawn(sp);

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(this.GetCollectedFactName(sp.spawnIndex), 1);
    }

    let displayName = this.GetShardDisplayName(sp.shardName);
    this.ShowPickupNotification("Acquired " + displayName + " (" + sp.zoneName + ")");
    LogChannel(n"MordeakShards", "Collected " + sp.shardName + " at " + sp.zoneName);

    let vendorSys = MordeakVendorIntegration.Get(game);
    if IsDefined(vendorSys) {
      vendorSys.CheckCollectionMilestones(player);
    }
  }

  private func ShowMappinForSpawn(sp: ref<MordeakShardSpawnPoint>) -> Void {
    if sp.hasMappin {
      return;
    }

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if !IsDefined(mappinSys) {
      return;
    }

    let data: MappinData;
    data.mappinType = t"Mappins.DefaultStaticMappin";
    data.variant = gamedataMappinVariant.LootVariant;
    data.visibleThroughWalls = true;

    sp.mappinID = mappinSys.RegisterMappin(data, sp.position);
    sp.hasMappin = true;
  }

  private func HideMappinForSpawn(sp: ref<MordeakShardSpawnPoint>) -> Void {
    if !sp.hasMappin {
      return;
    }

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if IsDefined(mappinSys) {
      mappinSys.UnregisterMappin(sp.mappinID);
    }
    sp.hasMappin = false;
  }

  private func ClearAllMappins() -> Void {
    let i = 0;
    while i < ArraySize(this.m_spawnPoints) {
      this.HideMappinForSpawn(this.m_spawnPoints[i]);
      i += 1;
    }
  }

  private func ShowPickupNotification(message: String) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 4.0;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }

  // ============================================================================
  // PUBLIC QUERIES
  // ============================================================================

  public func GetShard(shardName: String) -> ref<MordeakShardData> {
    let i = 0;
    while i < ArraySize(this.m_shards) {
      if Equals(this.m_shards[i].shardName, shardName) {
        return this.m_shards[i];
      }
      i += 1;
    }
    return null;
  }

  public func GetShardPrice(shardName: String) -> Int32 {
    let shard = this.GetShard(shardName);
    return IsDefined(shard) ? shard.price : 0;
  }

  public func GetShardDisplayName(shardName: String) -> String {
    let shard = this.GetShard(shardName);
    return IsDefined(shard) ? shard.displayName : "";
  }

  public func GetAllShards() -> array<ref<MordeakShardData>> {
    return this.m_shards;
  }

  public func GetShardCount() -> Int32 {
    return ArraySize(this.m_shards);
  }

  public func GetCollectedCacheCount() -> Int32 {
    let count = 0;
    let i = 0;
    while i < ArraySize(this.m_spawnPoints) {
      if this.m_spawnPoints[i].collected {
        count += 1;
      }
      i += 1;
    }
    return count;
  }
}
