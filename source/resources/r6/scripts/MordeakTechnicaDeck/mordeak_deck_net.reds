// Mordeak Technica - Net Deck System
// Advanced netrunning and quickhack specialization for Cyberpunk 2077 2.x.
// Uses native StatPoolsSystem (RAM), StatsSystem, StatusEffectHelper,
// TargetingSystem, TransactionSystem, Device/SensorDevice PS, and DelaySystem.

module MordeakTechnica.Decks.Net

import MordeakTechnica.Settings.*

// ==============================================================================
// ABILITY METADATA & COOLDOWN TRACKING
// ==============================================================================

public class NetDeckAbility {
  public let abilityName: String;
  public let displayName: String;
  public let description: String;
  public let requiredTier: Int32;
  public let ramCost: Float;
  public let cooldown: Float;
  public let requiresTarget: Bool;
}

public class NetDeckCooldownEntry {
  public let abilityName: String;
  public let readyAtTime: Float;
}

// ==============================================================================
// DELAY CALLBACKS
// ==============================================================================

public class NetDeckRemoveStatModsCallback extends DelayCallback {
  private let m_game: GameInstance;
  private let m_entityID: EntityID;
  private let m_modifiers: array<ref<gameStatModifierData>>;

  public static func Create(game: GameInstance, entityID: EntityID, modifiers: array<ref<gameStatModifierData>>) -> ref<NetDeckRemoveStatModsCallback> {
    let callback = new NetDeckRemoveStatModsCallback();
    callback.m_game = game;
    callback.m_entityID = entityID;
    callback.m_modifiers = modifiers;
    return callback;
  }

  public func Call() -> Void {
    let stats = GameInstance.GetStatsSystem(this.m_game);
    if !IsDefined(stats) {
      return;
    }

    let statsID = Cast<StatsObjectID>(this.m_entityID);
    let i = 0;
    while i < ArraySize(this.m_modifiers) {
      stats.RemoveModifier(statsID, this.m_modifiers[i]);
      i += 1;
    }
  }
}

// ==============================================================================
// MAIN NET DECK SYSTEM
// ==============================================================================

public class NetDeck extends ScriptableSystem {
  private let m_deckName: String;
  private let m_deckID: TweakDBID;
  private let m_abilities: array<ref<NetDeckAbility>>;
  private let m_cooldowns: array<ref<NetDeckCooldownEntry>>;

  public static func Get(game: GameInstance) -> ref<NetDeck> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Decks.Net.NetDeck") as NetDeck;
  }

  private func OnAttach() -> Void {
    this.m_deckName = "Net Deck";
    this.m_deckID = t"Items.Mordeak_NetDeck";
    ArrayClear(this.m_abilities);
    ArrayClear(this.m_cooldowns);
    this.InitializeNetAbilities();
  }

  private func OnDetach() -> Void {
    ArrayClear(this.m_abilities);
    ArrayClear(this.m_cooldowns);
  }

  private func InitializeNetAbilities() -> Void {
    // Tier 1 (Common): Basic Hacking
    this.RegisterAbility(
      "ScanNetwork",
      "Scan Network",
      "Pings and reveals NPCs and devices within 20m through walls.",
      1, 2.0, 8.0, false
    );
    this.RegisterAbility(
      "QuickIntrusion",
      "Quick Intrusion",
      "Boosts Intelligence (+3) and in-combat RAM regeneration (+1.0/s) for 25s.",
      1, 2.0, 20.0, false
    );

    // Tier 2 (Uncommon): System Breach
    this.RegisterAbility(
      "FullSystemDump",
      "Full System Dump",
      "Extracts eddies & quickhack components from target and takes it offline (Memory Wipe / Device Off).",
      2, 4.0, 35.0, true
    );
    this.RegisterAbility(
      "CascadingQuickhack",
      "Cascading Quickhack",
      "Boosts quickhack upload speed (+15%) and RAM regeneration (+1.0/s) for 45s.",
      2, 3.0, 45.0, false
    );

    // Tier 3 (Rare): Professional Netrunning
    this.RegisterAbility(
      "NetrunnerMastery",
      "Netrunner Mastery",
      "Grants +4 Max RAM, +3 Intelligence, and +1.5/s combat RAM regen for 45s.",
      3, 5.0, 60.0, false
    );
    this.RegisterAbility(
      "SilentBreach",
      "Silent Breach",
      "Clears active trace on V, reduces visibility (0.35x for 20s), and silently disables target device or wipes NPC memory.",
      3, 4.0, 45.0, false
    );

    // Tier 4 (Epic): Elite Hacking
    this.RegisterAbility(
      "PhantomTrace",
      "Phantom Trace",
      "Wipes active trace on V, resets up to 10 nearby enemies in 18m out of combat, and lowers visibility for 35s.",
      4, 6.0, 90.0, false
    );
    this.RegisterAbility(
      "MultiQuickhack",
      "Multi-Quickhack",
      "Uploads a triple payload (Overheat + Weapon Glitch + Cripple Movement) to target NPC.",
      4, 7.0, 120.0, true
    );

    // Tier 5 (Legendary): Netrunner Mastery
    this.RegisterAbility(
      "NetworkGhost",
      "Network Ghost",
      "Shuts down up to 20 devices/cameras within 20m, clears traces, and grants stealth (0.15x visibility) for 30s.",
      5, 8.0, 150.0, false
    );
    this.RegisterAbility(
      "TotalSystemControl",
      "Total System Control",
      "Overrides sensors & hazards within 16m and grants +6 Max RAM and +20% upload speed for 45s.",
      5, 10.0, 180.0, false
    );
  }

  private func RegisterAbility(
    id: String,
    displayName: String,
    description: String,
    requiredTier: Int32,
    ramCost: Float,
    cooldown: Float,
    requiresTarget: Bool
  ) -> Void {
    let ability = new NetDeckAbility();
    ability.abilityName = id;
    ability.displayName = displayName;
    ability.description = description;
    ability.requiredTier = requiredTier;
    ability.ramCost = ramCost;
    ability.cooldown = cooldown;
    ability.requiresTarget = requiresTarget;
    ArrayPush(this.m_abilities, ability);
  }

  // ============================================================================
  // PUBLIC ACTIVATION API
  // ============================================================================

  public func ActivateAbilityOnLookAt(abilityName: String) -> Bool {
    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if !IsDefined(player) {
      return false;
    }

    let lookAt = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, false, false);
    return this.ActivateAbility(player, abilityName, lookAt);
  }

  public func ActivateAbility(player: wref<PlayerPuppet>, abilityName: String, target: wref<GameObject>) -> Bool {
    return this.ExecuteAbilityInternal(player, abilityName, target, true);
  }

  public static func IsNetDeckCodeUnlocked(game: GameInstance) -> Bool {
    let quests = GameInstance.GetQuestsSystem(game);
    if !IsDefined(quests) {
      return true;
    }
    let phase = quests.GetFact(n"mordeak_nd_quest_phase");
    let unlocked = quests.GetFact(n"mordeak_net_deck_unlocked");
    // Firmware-locked while Dark Relay is in progress (phases 1..3 or 5=WaitingForNixDecrypt) until unlocked
    if phase != 0 && phase != 4 && unlocked <= 0 {
      return false;
    }
    return true;
  }

  private func ExecuteAbilityInternal(player: wref<PlayerPuppet>, abilityName: String, target: wref<GameObject>, consumeRam: Bool) -> Bool {
    if !IsDefined(player) {
      return false;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && !settings.enabled {
      return false;
    }

    if !NetDeck.IsNetDeckCodeUnlocked(game) {
      this.ShowFeedback(player, "NetWatch Firmware Lock Active — Hack the NetWatch van's Access Point to extract the Net Deck unlock code.");
      return false;
    }

    let ability = this.GetAbility(abilityName);
    if !IsDefined(ability) {
      return false;
    }

    // Check Net Deck equipped and meets ability's deck tier requirement
    let enforceReqs = !IsDefined(settings) || settings.enforceRequirements;
    if enforceReqs {
      let deckTier = this.GetEquippedDeckTier(player);
      if deckTier <= 0 {
        this.ShowFeedback(player, "Net Deck not equipped.");
        return false;
      }
      if deckTier < ability.requiredTier {
        this.ShowFeedback(player, ability.displayName + " unlocks at Tier " + IntToString(ability.requiredTier) + " Net Deck (equipped: Tier " + IntToString(deckTier) + ").");
        return false;
      }
    }

    // Check target requirement
    if ability.requiresTarget && !IsDefined(target) {
      this.ShowFeedback(player, ability.displayName + " requires a target under your crosshair.");
      return false;
    }

    // Check cooldown
    let remainingCD = this.GetRemainingCooldown(abilityName);
    if remainingCD > 0.0 {
      this.ShowFeedback(player, ability.displayName + " on cooldown (" + IntToString(CeilF(remainingCD)) + "s).");
      return false;
    }

    // Check RAM only for direct API calls (Tab scanner deducts RAM natively on upload)
    if consumeRam && enforceReqs && !this.HasEnoughRam(player, ability.ramCost) {
      this.ShowFeedback(player, "Insufficient RAM for " + ability.displayName + " (" + IntToString(Cast<Int32>(ability.ramCost)) + " RAM required).");
      return false;
    }

    let success = false;
    switch abilityName {
      case "ScanNetwork":
        success = this.ExecuteScanNetwork(player);
        break;
      case "QuickIntrusion":
        success = this.ExecuteQuickIntrusion(player);
        break;
      case "FullSystemDump":
        success = this.ExecuteFullSystemDump(target, player);
        break;
      case "CascadingQuickhack":
        success = this.ExecuteCascadingQuickhack(player);
        break;
      case "NetrunnerMastery":
        success = this.ExecuteNetrunnerMastery(player);
        break;
      case "SilentBreach":
        success = this.ExecuteSilentBreach(target, player);
        break;
      case "PhantomTrace":
        success = this.ExecutePhantomTrace(player);
        break;
      case "MultiQuickhack":
        success = this.ExecuteMultiQuickhack(target, player);
        break;
      case "NetworkGhost":
        success = this.ExecuteNetworkGhost(player);
        break;
      case "TotalSystemControl":
        success = this.ExecuteTotalSystemControl(target, player);
        break;
    }

    if success {
      if consumeRam && enforceReqs && ability.ramCost > 0.0 {
        this.ModifyPlayerRam(player, -ability.ramCost);
      }
      this.StartCooldown(abilityName, ability.cooldown);
      this.ShowFeedback(player, "Net Deck: " + ability.displayName + " executed.");
    }

    return success;
  }

  // ============================================================================
  // SKILL IMPLEMENTATIONS (All 10 adapted to real Cyberpunk 2077 2.x systems)
  // ============================================================================

  // 1. SCAN NETWORK: Reveals all NPCs & devices within 25m via Ping status effect
  private func ExecuteScanNetwork(player: wref<PlayerPuppet>) -> Bool {
    let npcs = this.GetNearbyNPCs(player, 25.0, 24);
    let i = 0;
    while i < ArraySize(npcs) {
      StatusEffectHelper.ApplyStatusEffect(npcs[i], t"BaseStatusEffect.PingLvl2MarkStatusEffect");
      i += 1;
    }

    let devices = this.GetNearbyDevices(player, 25.0, 24);
    let j = 0;
    while j < ArraySize(devices) {
      StatusEffectHelper.ApplyStatusEffect(devices[j], t"BaseStatusEffect.PingLvl2MarkStatusEffect");
      j += 1;
    }

    return true;
  }

  // 2. QUICK INTRUSION: +4 Intelligence and +2.0/s in-combat RAM regen for 30s
  private func ExecuteQuickIntrusion(player: wref<PlayerPuppet>) -> Bool {
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Intelligence, gameStatModifierType.Additive, 4.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MemoryRegenRate, gameStatModifierType.Additive, 2.0));
    this.ApplyTimedStatModifiers(player, mods, 30.0);
    return true;
  }

  // 3. FULL SYSTEM DUMP: Extracts eddies & quickhack components + disables target
  private func ExecuteFullSystemDump(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      ts.GiveItem(player, MarketSystem.Money(), 350);
      ts.GiveItem(player, ItemID.FromTDBID(t"Items.QuickHackEpicMaterial1"), 2);
    }

    let npc = target as NPCPuppet;
    if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) {
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.MemoryWipeLevel2");
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.DisableCyberwareAndCyberwareStatusEffects");
      return true;
    }

    let device = target as Device;
    if IsDefined(device) {
      this.DisableDevice(device);
      return true;
    }

    return true;
  }

  // 4. CASCADING QUICKHACK: Faster upload speed + RAM regen for 45s (never reduces cost below 1 / never gives RAM)
  private func ExecuteCascadingQuickhack(player: wref<PlayerPuppet>) -> Bool {
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.QuickHackUploadTimeDecrease, gameStatModifierType.Additive, 15.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MemoryRegenRate, gameStatModifierType.Additive, 1.0));
    this.ApplyTimedStatModifiers(player, mods, 45.0);
    return true;
  }

  // 5. NETRUNNER MASTERY: +4 Max RAM, +3 Intelligence, +1.5/s combat RAM regen for 45s
  private func ExecuteNetrunnerMastery(player: wref<PlayerPuppet>) -> Bool {
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Memory, gameStatModifierType.Additive, 4.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Intelligence, gameStatModifierType.Additive, 3.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MemoryRegenRate, gameStatModifierType.Additive, 1.5));
    this.ApplyTimedStatModifiers(player, mods, 45.0);
    return true;
  }

  // 6. SILENT BREACH: Clears trace on V, lowers visibility, silently disables target
  private func ExecuteSilentBreach(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.RevealInterrupted");
    player.SetIsBeingRevealed(false);

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.35));
    this.ApplyTimedStatModifiers(player, mods, 20.0);

    let npc = target as NPCPuppet;
    if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) {
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.MemoryWipeLevel2");
      NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Relaxed);
    }

    let device = target as Device;
    if IsDefined(device) {
      this.DisableDevice(device);
    }

    return true;
  }

  // 7. PHANTOM TRACE: Clears active trace, resets nearby enemy alerts, stealth buff for 35s
  private func ExecutePhantomTrace(player: wref<PlayerPuppet>) -> Bool {
    StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.RevealInterrupted");
    player.SetIsBeingRevealed(false);

    let npcs = this.GetNearbyNPCs(player, 18.0, 10);
    let i = 0;
    while i < ArraySize(npcs) {
      if !npcs[i].IsBoss() {
        StatusEffectHelper.ApplyStatusEffect(npcs[i], t"BaseStatusEffect.MemoryWipeLevel2");
        NPCPuppet.ChangeHighLevelState(npcs[i], gamedataNPCHighLevelState.Relaxed);
      }
      i += 1;
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.30));
    this.ApplyTimedStatModifiers(player, mods, 35.0);
    return true;
  }

  // 8. MULTI-QUICKHACK: Uploads 3 quickhacks onto target NPC (no RAM refund)
  private func ExecuteMultiQuickhack(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let npc = target as NPCPuppet;
    if !IsDefined(npc) || !ScriptedPuppet.IsAlive(npc) {
      this.ShowFeedback(player, "Multi-Quickhack requires a living NPC target.");
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.OverheatLevel4");
    StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.WeaponMalfunction");
    StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.LocomotionMalfunction");
    return true;
  }

  // 9. NETWORK GHOST: Disables devices in 20m, clears traces, stealth for 30s
  private func ExecuteNetworkGhost(player: wref<PlayerPuppet>) -> Bool {
    StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.RevealInterrupted");
    player.SetIsBeingRevealed(false);

    let devices = this.GetNearbyDevices(player, 20.0, 20);
    let i = 0;
    while i < ArraySize(devices) {
      this.DisableDevice(devices[i]);
      i += 1;
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.15));
    this.ApplyTimedStatModifiers(player, mods, 30.0);
    return true;
  }

  // 10. TOTAL SYSTEM CONTROL: Overrides nearby sensors/devices + grants +6 Max RAM & +20% upload speed for 45s
  private func ExecuteTotalSystemControl(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let playerAttitude = player.GetAttitudeAgent();

    // Override targeted device first if any
    let targetDevice = target as Device;
    if IsDefined(targetDevice) {
      this.OverrideDevice(targetDevice, playerAttitude);
    }

    // Override devices within 16m
    let devices = this.GetNearbyDevices(player, 16.0, 16);
    let i = 0;
    while i < ArraySize(devices) {
      this.OverrideDevice(devices[i], playerAttitude);
      i += 1;
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Memory, gameStatModifierType.Additive, 6.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.QuickHackUploadTimeDecrease, gameStatModifierType.Additive, 20.0));
    this.ApplyTimedStatModifiers(player, mods, 45.0);
    return true;
  }

  // ============================================================================
  // ENGINE HELPERS
  // ============================================================================

  private func OverrideDevice(device: wref<Device>, playerAttitude: wref<AttitudeAgent>) -> Void {
    let sensor = device as SensorDevice;
    if IsDefined(sensor) {
      let sensorAtt = sensor.GetAttitudeAgent();
      if IsDefined(sensorAtt) {
        sensorAtt.SetAttitudeGroup(n"player");
        if IsDefined(playerAttitude) {
          sensorAtt.SetAttitudeTowards(playerAttitude, EAIAttitude.AIA_Friendly);
        }
      }
      return;
    }

    this.DisableDevice(device);
  }

  private func DisableDevice(device: wref<Device>) -> Void {
    if !IsDefined(device) {
      return;
    }
    let ps = device.GetDevicePS();
    if IsDefined(ps) {
      let offEvt = new SetDeviceOFF();
      GameInstance.GetPersistencySystem(this.GetGameInstance()).QueuePSEvent(ps.GetID(), ps.GetClassName(), offEvt);
    }
  }

  private func ApplyTimedStatModifiers(
    player: wref<PlayerPuppet>,
    modifiers: array<ref<gameStatModifierData>>,
    duration: Float
  ) -> Void {
    let game = this.GetGameInstance();
    let stats = GameInstance.GetStatsSystem(game);
    if !IsDefined(stats) {
      return;
    }

    let entityID = player.GetEntityID();
    let statsID = Cast<StatsObjectID>(entityID);

    let i = 0;
    while i < ArraySize(modifiers) {
      stats.AddModifier(statsID, modifiers[i]);
      i += 1;
    }

    GameInstance.GetDelaySystem(game).DelayCallback(
      NetDeckRemoveStatModsCallback.Create(game, entityID, modifiers),
      duration,
      false
    );
  }

  private func HasEnoughRam(player: wref<PlayerPuppet>, ramCost: Float) -> Bool {
    if ramCost <= 0.0 {
      return true;
    }
    let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
    if !IsDefined(pools) {
      return true;
    }
    let currentRam = pools.GetStatPoolValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatPoolType.Memory, false);
    return currentRam >= ramCost;
  }

  private func ModifyPlayerRam(player: wref<PlayerPuppet>, delta: Float) -> Void {
    let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
    if !IsDefined(pools) {
      return;
    }
    pools.RequestChangingStatPoolValue(
      Cast<StatsObjectID>(player.GetEntityID()),
      gamedataStatPoolType.Memory,
      delta,
      player,
      false,
      false
    );
  }

  private func GetNearbyNPCs(player: wref<PlayerPuppet>, range: Float, maxCount: Int32) -> array<wref<NPCPuppet>> {
    let result: array<wref<NPCPuppet>>;
    let targeting = GameInstance.GetTargetingSystem(this.GetGameInstance());
    if !IsDefined(targeting) {
      return result;
    }

    let searchQuery: TargetSearchQuery;
    searchQuery.searchFilter = TSF_All(TSFMV.Obj_Puppet);
    searchQuery.maxDistance = range;

    let parts: array<TS_TargetPartInfo>;
    targeting.GetTargetParts(player, searchQuery, parts);

    let seenIDs: array<EntityID>;
    let i = 0;
    while i < ArraySize(parts) && ArraySize(result) < maxCount {
      let comp = TS_TargetPartInfo.GetComponent(parts[i]);
      if IsDefined(comp) {
        let npc = comp.GetEntity() as NPCPuppet;
        if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) && !ArrayContains(seenIDs, npc.GetEntityID()) {
          ArrayPush(seenIDs, npc.GetEntityID());
          ArrayPush(result, npc);
        }
      }
      i += 1;
    }

    return result;
  }

  private func GetNearbyDevices(player: wref<PlayerPuppet>, range: Float, maxCount: Int32) -> array<wref<Device>> {
    let result: array<wref<Device>>;
    let targeting = GameInstance.GetTargetingSystem(this.GetGameInstance());
    if !IsDefined(targeting) {
      return result;
    }

    let searchQuery: TargetSearchQuery;
    searchQuery.searchFilter = TSF_All(TSFMV.Obj_Device);
    searchQuery.maxDistance = range;

    let parts: array<TS_TargetPartInfo>;
    targeting.GetTargetParts(player, searchQuery, parts);

    let seenIDs: array<EntityID>;
    let i = 0;
    while i < ArraySize(parts) && ArraySize(result) < maxCount {
      let comp = TS_TargetPartInfo.GetComponent(parts[i]);
      if IsDefined(comp) {
        let device = comp.GetEntity() as Device;
        if IsDefined(device) && !ArrayContains(seenIDs, device.GetEntityID()) {
          ArrayPush(seenIDs, device.GetEntityID());
          ArrayPush(result, device);
        }
      }
      i += 1;
    }

    return result;
  }

  public func HasNetDeckEquipped(player: wref<PlayerPuppet>) -> Bool {
    return this.GetEquippedDeckTier(player) > 0;
  }

  // Returns 1-5 matching equipped Net Deck cyberware quality tier (0 if not equipped)
  public func GetEquippedDeckTier(player: wref<PlayerPuppet>) -> Int32 {
    let equipData = EquipmentSystem.GetData(player);
    if !IsDefined(equipData) {
      return 0;
    }

    let activeDeck = equipData.GetActiveItem(gamedataEquipmentArea.SystemReplacementCW);
    if !ItemID.IsValid(activeDeck) {
      return 0;
    }

    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if !IsDefined(ts) {
      return 0;
    }

    let itemData = ts.GetItemData(player, activeDeck);
    if !IsDefined(itemData) || !itemData.HasTag(n"NetDeck") {
      return 0;
    }

    let tdbid = ItemID.GetTDBID(activeDeck);
    if tdbid == t"Items.Mordeak_NetDeck" {
      return 1;
    }
    if tdbid == t"Items.Mordeak_NetDeck_Uncommon" {
      return 2;
    }
    if tdbid == t"Items.Mordeak_NetDeck_Rare" {
      return 3;
    }
    if tdbid == t"Items.Mordeak_NetDeck_Epic" {
      return 4;
    }
    if tdbid == t"Items.Mordeak_NetDeck_Legendary" {
      return 5;
    }

    return this.QualityToTier(RPGManager.GetItemDataQuality(itemData));
  }

  public func IsAbilityUnlocked(player: wref<PlayerPuppet>, abilityName: String) -> Bool {
    let ability = this.GetAbility(abilityName);
    if !IsDefined(ability) {
      return false;
    }
    return this.GetEquippedDeckTier(player) >= ability.requiredTier;
  }

  private func QualityToTier(quality: gamedataQuality) -> Int32 {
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

  private func ShowFeedback(player: wref<PlayerPuppet>, message: String) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.showUnlockNotifications {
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
  // COOLDOWN & QUERY HELPERS
  // ============================================================================

  private func GetNow() -> Float {
    return EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
  }

  public func GetRemainingCooldown(abilityName: String) -> Float {
    let now = this.GetNow();
    let i = 0;
    while i < ArraySize(this.m_cooldowns) {
      if Equals(this.m_cooldowns[i].abilityName, abilityName) {
        let diff = this.m_cooldowns[i].readyAtTime - now;
        return diff > 0.0 ? diff : 0.0;
      }
      i += 1;
    }
    return 0.0;
  }

  private func StartCooldown(abilityName: String, duration: Float) -> Void {
    let readyAt = this.GetNow() + duration;
    let i = 0;
    while i < ArraySize(this.m_cooldowns) {
      if Equals(this.m_cooldowns[i].abilityName, abilityName) {
        this.m_cooldowns[i].readyAtTime = readyAt;
        return;
      }
      i += 1;
    }

    let entry = new NetDeckCooldownEntry();
    entry.abilityName = abilityName;
    entry.readyAtTime = readyAt;
    ArrayPush(this.m_cooldowns, entry);
  }

  public func GetUpgradeCostMultiplierForCurrentQuality(quality: gamedataQuality) -> Float {
    let nextTier = this.QualityToTier(quality) + 1;
    let mult = 4.25;

    switch nextTier {
      case 2:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.NetDeck.Tiers.Tier2.upgradeCostMultiplier", 2.0);
        break;
      case 3:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.NetDeck.Tiers.Tier3.upgradeCostMultiplier", 2.75);
        break;
      case 4:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.NetDeck.Tiers.Tier4.upgradeCostMultiplier", 3.5);
        break;
      default:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.NetDeck.Tiers.Tier5.upgradeCostMultiplier", 4.25);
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

  public func GetDeckName() -> String {
    return this.m_deckName;
  }

  public func GetAbility(abilityName: String) -> ref<NetDeckAbility> {
    let i = 0;
    while i < ArraySize(this.m_abilities) {
      if Equals(this.m_abilities[i].abilityName, abilityName) {
        return this.m_abilities[i];
      }
      i += 1;
    }
    return null;
  }

  public func GetAllAbilities() -> array<ref<NetDeckAbility>> {
    return this.m_abilities;
  }

  // Triggered natively when a Net Deck skill is uploaded via Cyberpunk's Tab scanner
  public func HandleNativeScannerAction(player: wref<PlayerPuppet>, target: wref<GameObject>, actionName: CName) -> Bool {
    switch actionName {
      case n"Mordeak_Deck_ScanNetwork":
        return this.ExecuteAbilityInternal(player, "ScanNetwork", target, false);
      case n"Mordeak_Deck_QuickIntrusion":
        return this.ExecuteAbilityInternal(player, "QuickIntrusion", target, false);
      case n"Mordeak_Deck_FullSystemDump":
        return this.ExecuteAbilityInternal(player, "FullSystemDump", target, false);
      case n"Mordeak_Deck_CascadingQuickhack":
        return this.ExecuteAbilityInternal(player, "CascadingQuickhack", target, false);
      case n"Mordeak_Deck_NetrunnerMastery":
        return this.ExecuteAbilityInternal(player, "NetrunnerMastery", target, false);
      case n"Mordeak_Deck_SilentBreach":
        return this.ExecuteAbilityInternal(player, "SilentBreach", target, false);
      case n"Mordeak_Deck_PhantomTrace":
        return this.ExecuteAbilityInternal(player, "PhantomTrace", target, false);
      case n"Mordeak_Deck_MultiQuickhack":
        return this.ExecuteAbilityInternal(player, "MultiQuickhack", target, false);
      case n"Mordeak_Deck_NetworkGhost":
        return this.ExecuteAbilityInternal(player, "NetworkGhost", target, false);
      case n"Mordeak_Deck_TotalSystemControl":
        return this.ExecuteAbilityInternal(player, "TotalSystemControl", target, false);
      default:
        return false;
    }
  }
}

// ==============================================================================
// NATIVE TAB SCANNER COMPLETION HOOK (Net Deck Built-In Skills)
// ==============================================================================

@wrapMethod(BaseScriptableAction)
public func CompleteAction(gameInstance: GameInstance) -> Void {
  wrappedMethod(gameInstance);

  let record = this.GetObjectActionRecord();
  if !IsDefined(record) {
    return;
  }

  let netDeck = NetDeck.Get(gameInstance);
  if !IsDefined(netDeck) {
    return;
  }

  let player = this.GetExecutor() as PlayerPuppet;
  if !IsDefined(player) {
    player = GetPlayer(gameInstance);
  }
  let target = GameInstance.FindEntityByID(gameInstance, this.GetRequesterID()) as GameObject;
  netDeck.HandleNativeScannerAction(player, target, record.ActionName());
}

// ==============================================================================
// RIPPERDOC / CRAFTING UPGRADE COST MULTIPLIER FOR NET DECK (2.0x -> 4.25x)
// ==============================================================================

@wrapMethod(CraftingSystem)
public final const func GetItemFinalUpgradeCost(itemData: wref<gameItemData>) -> array<IngredientData> {
  let ingredients = wrappedMethod(itemData);
  if !IsDefined(itemData) || !itemData.HasTag(n"NetDeck") {
    return ingredients;
  }

  let netDeck = NetDeck.Get(this.GetGameInstance());
  if !IsDefined(netDeck) {
    return ingredients;
  }

  let mult = netDeck.GetUpgradeCostMultiplierForCurrentQuality(RPGManager.GetItemDataQuality(itemData));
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

// ==============================================================================
// NETWATCH FIRMWARE LOCK GATE (Blocks Ripperdoc Install Until Van AP Is Hacked)
// ==============================================================================

@wrapMethod(RipperDocGameController)
private final func EquipCyberware(itemData: wref<gameItemData>) -> Bool {
  if IsDefined(itemData) && itemData.HasTag(n"NetDeck") {
    let game = GetGameInstance();
    if !NetDeck.IsNetDeckCodeUnlocked(game) {
      let player = GetPlayer(game);
      if IsDefined(player) {
        GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");
      }
      let quests = GameInstance.GetQuestsSystem(game);
      let waitingNix = IsDefined(quests) && quests.GetFact(n"mordeak_nd_quest_phase") == 5;
      let msg: SimpleScreenMessage;
      msg.isShown = true;
      msg.duration = 6.0;
      msg.message = waitingNix
        ? "NETWATCH FIRMWARE LOCK — Wait for Nix to crack the Net Deck unlock code (24h timer active)."
        : "NETWATCH FIRMWARE LOCK — Hack the NetWatch van's Access Point to unlock the Net Deck code first.";
      GameInstance.GetBlackboardSystem(game)
        .Get(GetAllBlackboardDefs().UI_Notifications)
        .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
      return false;
    }
  }
  return wrappedMethod(itemData);
}
