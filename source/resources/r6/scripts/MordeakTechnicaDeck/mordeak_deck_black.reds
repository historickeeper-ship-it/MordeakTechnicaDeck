// Mordeak Technica - Black Deck (Dark Deck) System
// Rogue AI compilation featuring aggressive Black ICE and THE BLACKWALL protocol.
// Adapted to native Cyberpunk 2077 2.x systems: StatusEffectHelper, StatPoolsSystem,
// StatsSystem, TargetingSystem, Device PS, TransactionSystem, QuestsSystem, and DelaySystem.

module MordeakTechnica.Decks.Black

import MordeakTechnica.Settings.*

// ==============================================================================
// ABILITY METADATA & COOLDOWN TRACKING
// ==============================================================================

public class BlackDeckAbility {
  public let abilityName: String;
  public let displayName: String;
  public let description: String;
  public let requiredTier: Int32;
  public let dangerLevel: Int32;
  public let ramCost: Float;
  public let cooldown: Float;
  public let requiresTarget: Bool;
}

public class BlackDeckCooldownEntry {
  public let abilityName: String;
  public let readyAtTime: Float;
}

// ==============================================================================
// DELAY CALLBACKS
// ==============================================================================

public class BlackDeckRemoveStatModsCallback extends DelayCallback {
  private let m_game: GameInstance;
  private let m_entityID: EntityID;
  private let m_modifiers: array<ref<gameStatModifierData>>;

  public static func Create(game: GameInstance, entityID: EntityID, modifiers: array<ref<gameStatModifierData>>) -> ref<BlackDeckRemoveStatModsCallback> {
    let callback = new BlackDeckRemoveStatModsCallback();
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
// MAIN BLACK DECK SYSTEM
// ==============================================================================

public class BlackDeck extends ScriptableSystem {
  private let m_deckName: String;
  private let m_deckID: TweakDBID;
  private let m_abilities: array<ref<BlackDeckAbility>>;
  private let m_cooldowns: array<ref<BlackDeckCooldownEntry>>;

  public static func Get(game: GameInstance) -> ref<BlackDeck> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Decks.Black.BlackDeck") as BlackDeck;
  }

  private func OnAttach() -> Void {
    this.m_deckName = "Black Deck";
    this.m_deckID = t"Items.Mordeak_BlackDeck";
    ArrayClear(this.m_abilities);
    ArrayClear(this.m_cooldowns);
    this.InitializeBlackAbilities();
  }

  private func OnDetach() -> Void {
    ArrayClear(this.m_abilities);
    ArrayClear(this.m_cooldowns);
  }

  private func InitializeBlackAbilities() -> Void {
    // Tier 1 (Common): Aggressive ICE
    this.RegisterAbility(
      "BlackICE",
      "Black ICE",
      "Deploys Overload + Overheat on target (or disables device) & +4 Int (15s).",
      1, 2, 4.0, 20.0, true
    );
    this.RegisterAbility(
      "ViralAttack",
      "Viral Attack",
      "Poisons target and spreads to up to 6 hostiles in 15m (5% HP backlash).",
      1, 3, 5.0, 30.0, true
    );

    // Tier 2 (Uncommon): Rogue Code
    this.RegisterAbility(
      "CorruptionSpread",
      "Corruption Spread",
      "Blinds & glitches up to 10 hostiles and disables devices within 20m.",
      2, 4, 6.0, 45.0, false
    );
    this.RegisterAbility(
      "KillerApplication",
      "Killer Application",
      "Cyberware Malfunction + Overload (+ System Collapse on non-bosses).",
      2, 5, 8.0, 60.0, true
    );

    // Tier 3 (Rare): Hunter Protocols
    this.RegisterAbility(
      "NetrunnerHunt",
      "Netrunner Hunt",
      "Pings 40m, strikes up to 6 hostiles (Overload + Overheat), +4/s RAM regen.",
      3, 4, 7.0, 75.0, false
    );
    this.RegisterAbility(
      "DataTheft",
      "Data Theft",
      "Siphons 500-2500 Eddies + 1 Legendary quickhack component from nearby nodes.",
      3, 3, 5.0, 50.0, false
    );

    // Tier 4 (Epic): Rogue Entity
    this.RegisterAbility(
      "SuicideRunICE",
      "Suicide Run ICE",
      "Overload + Overheat + System Collapse on non-boss target (15% HP backlash).",
      4, 6, 10.0, 120.0, true
    );
    this.RegisterAbility(
      "NetworkFracture",
      "Network Fracture",
      "Disables devices & hits up to 12 hostiles in 30m (Overload/Blind/Cripple).",
      3, 7, 11.0, 150.0, false
    );

    // Tier 5 (Legendary): THE BLACKWALL (Ultimate)
    this.RegisterAbility(
      "TheBlackwall",
      "THE BLACKWALL",
      "Unleashes Blackwall Gateway across 15 hostiles in 35m + AI overcharge (20% HP).",
      5, 10, 14.0, 300.0, false
    );
  }

  private func RegisterAbility(
    id: String,
    displayName: String,
    description: String,
    requiredTier: Int32,
    danger: Int32,
    ramCost: Float,
    cooldown: Float,
    requiresTarget: Bool
  ) -> Void {
    let ability = new BlackDeckAbility();
    ability.abilityName = id;
    ability.displayName = displayName;
    ability.description = description;
    ability.requiredTier = requiredTier;
    ability.dangerLevel = danger;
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
    return this.ActivateAbilityInternal(player, abilityName, target, true);
  }

  private func ActivateAbilityInternal(player: wref<PlayerPuppet>, abilityName: String, target: wref<GameObject>, consumeRam: Bool) -> Bool {
    if !IsDefined(player) {
      return false;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && !settings.enabled {
      return false;
    }

    let ability = this.GetAbility(abilityName);
    if !IsDefined(ability) {
      return false;
    }

    // Check Black Deck equipped, deck tier, and endgame Level/Street Cred requirements
    let enforceReqs = !IsDefined(settings) || settings.enforceRequirements;
    if enforceReqs {
      let deckTier = this.GetEquippedDeckTier(player);
      if deckTier <= 0 {
        this.ShowFeedback(player, "Black Deck not equipped.");
        return false;
      }
      if deckTier < ability.requiredTier {
        this.ShowFeedback(player, ability.displayName + " unlocks at Tier " + IntToString(ability.requiredTier) + " Black Deck (equipped: Tier " + IntToString(deckTier) + ").");
        return false;
      }

      let reqLevel = this.GetRequiredLevelForTier(ability.requiredTier);
      let reqCred = this.GetRequiredStreetCredForTier(ability.requiredTier);
      let playerLevel = this.GetPlayerLevel(player);
      let playerCred = this.GetPlayerStreetCred(player);

      if playerLevel < reqLevel || playerCred < reqCred {
        this.ShowFeedback(player, ability.displayName + " requires Level " + IntToString(reqLevel) + " & Street Cred " + IntToString(reqCred) + ".");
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

    // Check RAM only for direct API calls (native Tab scanner deducts RAM on upload)
    if consumeRam && enforceReqs && !this.HasEnoughRam(player, ability.ramCost) {
      this.ShowFeedback(player, "Insufficient RAM for " + ability.displayName + " (" + IntToString(Cast<Int32>(ability.ramCost)) + " RAM required).");
      return false;
    }

    let success = false;
    switch abilityName {
      case "BlackICE":
        success = this.ExecuteBlackICE(target, player);
        break;
      case "ViralAttack":
        success = this.ExecuteViralAttack(target, player);
        break;
      case "CorruptionSpread":
        success = this.ExecuteCorruptionSpread(player);
        break;
      case "KillerApplication":
        success = this.ExecuteKillerApplication(target, player);
        break;
      case "NetrunnerHunt":
        success = this.ExecuteNetrunnerHunt(player);
        break;
      case "DataTheft":
        success = this.ExecuteDataTheft(player);
        break;
      case "SuicideRunICE":
        success = this.ExecuteSuicideRunICE(target, player);
        break;
      case "NetworkFracture":
        success = this.ExecuteNetworkFracture(player);
        break;
      case "TheBlackwall":
        success = this.ExecuteTheBlackwall(player);
        break;
    }

    if success {
      if consumeRam && enforceReqs && ability.ramCost > 0.0 {
        this.ModifyPlayerRam(player, -ability.ramCost);
      }
      this.StartCooldown(abilityName, ability.cooldown);
      if !Equals(abilityName, "TheBlackwall") {
        this.ShowFeedback(player, "Black Deck: " + ability.displayName + " deployed.");
      }
    }

    return success;
  }

  // ============================================================================
  // SKILL IMPLEMENTATIONS (All 9 adapted to real Cyberpunk 2077 2.x systems)
  // ============================================================================

  // 1. BLACK ICE: Overload + Overheat on target NPC (or fries device) + +4 Int for 15s
  private func ExecuteBlackICE(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let npc = target as NPCPuppet;
    if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) {
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.Overload");
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.OverheatLevel4");
    } else {
      let device = target as Device;
      if IsDefined(device) && IsDefined(device.GetDevicePS()) {
        this.DisableDevice(device);
      } else {
        this.ShowFeedback(player, "Black ICE requires an NPC or device target.");
        return false;
      }
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Intelligence, gameStatModifierType.Additive, 4.0));
    this.ApplyTimedStatModifiers(player, mods, 15.0);
    return true;
  }

  // 2. VIRAL ATTACK: Contagion on target + spreads to up to 6 nearby enemies (5% HP backlash)
  private func ExecuteViralAttack(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let primaryNpc = target as NPCPuppet;
    if !IsDefined(primaryNpc) || !ScriptedPuppet.IsAlive(primaryNpc) {
      this.ShowFeedback(player, "Viral Attack requires a living NPC target.");
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(primaryNpc, t"BaseStatusEffect.Poisoned");

    let nearby = this.GetNearbyHostileNPCs(player, 15.0, 6);
    let i = 0;
    while i < ArraySize(nearby) {
      if nearby[i].GetEntityID() != primaryNpc.GetEntityID() {
        StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.Poisoned");
      }
      i += 1;
    }

    this.ApplyNeuralBacklash(player, 5.0);
    return true;
  }

  // 3. CORRUPTION SPREAD: Blinds + glitches up to 10 enemies and shuts down devices in 20m
  private func ExecuteCorruptionSpread(player: wref<PlayerPuppet>) -> Bool {
    let hostiles = this.GetNearbyHostileNPCs(player, 20.0, 10);
    let i = 0;
    while i < ArraySize(hostiles) {
      StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.Blind");
      StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.WeaponMalfunction");
      i += 1;
    }

    let devices = this.GetNearbyDevices(player, 20.0, 24);
    let j = 0;
    while j < ArraySize(devices) {
      this.DisableDevice(devices[j]);
      j += 1;
    }

    return true;
  }

  // 4. KILLER APPLICATION: Fries cyberware & AI subroutines on target
  private func ExecuteKillerApplication(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let npc = target as NPCPuppet;
    if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) {
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.DisableCyberwareAndCyberwareStatusEffects");
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.Overload");
      if !npc.IsBoss() {
        StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.SystemCollapse");
      }
      return true;
    }

    let device = target as Device;
    if IsDefined(device) && IsDefined(device.GetDevicePS()) {
      this.DisableDevice(device);
      return true;
    }

    this.ShowFeedback(player, "Killer Application requires an NPC or device target.");
    return false;
  }

  // 5. NETRUNNER HUNT: Pings 40m radius, counter-strikes up to 6 hostiles, boosts RAM regen 60s
  private func ExecuteNetrunnerHunt(player: wref<PlayerPuppet>) -> Bool {
    let hostiles = this.GetNearbyHostileNPCs(player, 40.0, 12);
    let struck = 0;
    let i = 0;
    while i < ArraySize(hostiles) {
      StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.PingLvl2MarkStatusEffect");
      if struck < 6 {
        StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.Overload");
        StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.OverheatLevel4");
        struck += 1;
      }
      i += 1;
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MemoryRegenRate, gameStatModifierType.Additive, 4.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Intelligence, gameStatModifierType.Additive, 5.0));
    this.ApplyTimedStatModifiers(player, mods, 60.0);
    return true;
  }

  // 6. DATA THEFT: Siphons eddies & legendary quickhack components from nearby network nodes
  private func ExecuteDataTheft(player: wref<PlayerPuppet>) -> Bool {
    let hostiles = this.GetNearbyHostileNPCs(player, 20.0, 10);
    let devices = this.GetNearbyDevices(player, 20.0, 10);
    let nodeCount = ArraySize(hostiles) + ArraySize(devices);
    let payout = 500 + (nodeCount * 150);
    if payout > 2500 {
      payout = 2500;
    }

    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if IsDefined(ts) {
      ts.GiveItem(player, MarketSystem.Money(), payout);
      ts.GiveItem(player, ItemID.FromTDBID(t"Items.QuickHackLegendaryMaterial1"), 1);
    }

    return true;
  }

  // 7. SUICIDE RUN ICE: Massive multi-payload strike on target non-boss (15% HP backlash)
  private func ExecuteSuicideRunICE(target: wref<GameObject>, player: wref<PlayerPuppet>) -> Bool {
    let npc = target as NPCPuppet;
    if !IsDefined(npc) || !ScriptedPuppet.IsAlive(npc) {
      this.ShowFeedback(player, "Suicide Run ICE requires a living NPC target.");
      return false;
    }
    if npc.IsBoss() {
      this.ShowFeedback(player, "Suicide Run ICE cannot instantly terminate boss-tier ICE.");
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.Overload");
    StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.OverheatLevel4");
    StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.SystemCollapse");
    this.ApplyNeuralBacklash(player, 15.0);
    return true;
  }

  // 8. NETWORK FRACTURE: Shatters all devices & up to 12 hostiles in 30m
  private func ExecuteNetworkFracture(player: wref<PlayerPuppet>) -> Bool {
    let devices = this.GetNearbyDevices(player, 30.0, 32);
    let i = 0;
    while i < ArraySize(devices) {
      this.DisableDevice(devices[i]);
      i += 1;
    }

    let hostiles = this.GetNearbyHostileNPCs(player, 30.0, 12);
    let j = 0;
    while j < ArraySize(hostiles) {
      StatusEffectHelper.ApplyStatusEffect(hostiles[j], t"BaseStatusEffect.Overload");
      StatusEffectHelper.ApplyStatusEffect(hostiles[j], t"BaseStatusEffect.Blind");
      StatusEffectHelper.ApplyStatusEffect(hostiles[j], t"BaseStatusEffect.LocomotionMalfunction");
      j += 1;
    }

    this.ApplyNeuralBacklash(player, 10.0);
    return true;
  }

  // 9. THE BLACKWALL: Permanent world fact + Blackwall Gateway across up to 15 enemies in 35m
  private func ExecuteTheBlackwall(player: wref<PlayerPuppet>) -> Bool {
    // Mark permanent world-state contamination fact
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_blackwall_liberated", 1);
    }

    // Unleash Blackwall Gateway + Overload on up to 15 enemies within 35m
    let hostiles = this.GetNearbyHostileNPCs(player, 35.0, 15);
    let i = 0;
    while i < ArraySize(hostiles) {
      StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.Overload");
      if !hostiles[i].IsBoss() {
        StatusEffectHelper.ApplyStatusEffect(hostiles[i], t"BaseStatusEffect.SoMi_Q306_BlackwallHackUpload");
      }
      i += 1;
    }

    // Shut down all connected devices in 35m
    let devices = this.GetNearbyDevices(player, 35.0, 32);
    let j = 0;
    while j < ArraySize(devices) {
      this.DisableDevice(devices[j]);
      j += 1;
    }

    // Grant temporary Rogue AI overcharge (+12 Max RAM, +8 Int, +4/s RAM regen for 60s)
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Memory, gameStatModifierType.Additive, 12.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Intelligence, gameStatModifierType.Additive, 8.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MemoryRegenRate, gameStatModifierType.Additive, 4.0));
    this.ApplyTimedStatModifiers(player, mods, 60.0);

    this.ApplyNeuralBacklash(player, 20.0);
    this.ShowFeedback(player, "WARNING: BLACKWALL PROTOCOL LIBERATED — LOCAL NETWORKS CONTAMINATED.");
    return true;
  }

  // ============================================================================
  // ENGINE HELPERS
  // ============================================================================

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

  private func ApplyNeuralBacklash(player: wref<PlayerPuppet>, healthPercentLoss: Float) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.enforceRequirements {
      return;
    }

    let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
    if !IsDefined(pools) {
      return;
    }

    // Never kill the player outright from backlash — keep at least 15% HP
    let statsID = Cast<StatsObjectID>(player.GetEntityID());
    let currentHP = pools.GetStatPoolValue(statsID, gamedataStatPoolType.Health, true);
    if currentHP - healthPercentLoss < 15.0 {
      healthPercentLoss = currentHP - 15.0;
    }
    if healthPercentLoss > 0.0 {
      pools.RequestChangingStatPoolValue(statsID, gamedataStatPoolType.Health, -healthPercentLoss, player, false, true);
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
      BlackDeckRemoveStatModsCallback.Create(game, entityID, modifiers),
      duration,
      false
    );
  }

  private func GetNearbyHostileNPCs(player: wref<PlayerPuppet>, range: Float, maxCount: Int32) -> array<wref<NPCPuppet>> {
    let result: array<wref<NPCPuppet>>;
    let targeting = GameInstance.GetTargetingSystem(this.GetGameInstance());
    if !IsDefined(targeting) {
      return result;
    }

    let playerAtt = player.GetAttitudeAgent();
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
          let isHostile = true;
          let npcAtt = npc.GetAttitudeAgent();
          if IsDefined(npcAtt) && IsDefined(playerAtt) {
            isHostile = Equals(npcAtt.GetAttitudeTowards(playerAtt), EAIAttitude.AIA_Hostile);
          }
          if isHostile {
            ArrayPush(seenIDs, npc.GetEntityID());
            ArrayPush(result, npc);
          }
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

  public func HasBlackDeckEquipped(player: wref<PlayerPuppet>) -> Bool {
    return this.GetEquippedDeckTier(player) > 0;
  }

  // Returns 1-5 matching equipped Black Deck cyberware quality tier (0 if not equipped)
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
    if !IsDefined(itemData) || !itemData.HasTag(n"BlackDeck") {
      return 0;
    }

    let tdbid = ItemID.GetTDBID(activeDeck);
    if tdbid == t"Items.Mordeak_BlackDeck" {
      return 1;
    }
    if tdbid == t"Items.Mordeak_BlackDeck_Uncommon" {
      return 2;
    }
    if tdbid == t"Items.Mordeak_BlackDeck_Rare" {
      return 3;
    }
    if tdbid == t"Items.Mordeak_BlackDeck_Epic" {
      return 4;
    }
    if tdbid == t"Items.Mordeak_BlackDeck_Legendary" {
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
    msg.duration = 4.5;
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

    let entry = new BlackDeckCooldownEntry();
    entry.abilityName = abilityName;
    entry.readyAtTime = readyAt;
    ArrayPush(this.m_cooldowns, entry);
  }

  public func IsBlackwallLiberated() -> Bool {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    return IsDefined(quests) && quests.GetFact(n"mordeak_blackwall_liberated") > 0;
  }

  public func GetDeckName() -> String {
    return this.m_deckName;
  }

  public func GetAbility(abilityName: String) -> ref<BlackDeckAbility> {
    let i = 0;
    while i < ArraySize(this.m_abilities) {
      if Equals(this.m_abilities[i].abilityName, abilityName) {
        return this.m_abilities[i];
      }
      i += 1;
    }
    return null;
  }

  public func GetAllAbilities() -> array<ref<BlackDeckAbility>> {
    return this.m_abilities;
  }

  public func GetDangerLevel(abilityName: String) -> Int32 {
    let ability = this.GetAbility(abilityName);
    if IsDefined(ability) {
      return ability.dangerLevel;
    }
    return 0;
  }

  // ============================================================================
  // ENDGAME TIER UPGRADE GATING & COST SCALING
  // ============================================================================

  public func GetRequiredLevelForTier(tier: Int32) -> Int32 {
    switch tier {
      case 1:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier1.requiredPlayerLevel", 35);
      case 2:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier2.requiredPlayerLevel", 40);
      case 3:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier3.requiredPlayerLevel", 45);
      case 4:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier4.requiredPlayerLevel", 50);
      case 5:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier5.requiredPlayerLevel", 55);
      default:
        return 55;
    }
  }

  public func GetRequiredStreetCredForTier(tier: Int32) -> Int32 {
    switch tier {
      case 1:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier1.requiredStreetCred", 20);
      case 2:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier2.requiredStreetCred", 30);
      case 3:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier3.requiredStreetCred", 38);
      case 4:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier4.requiredStreetCred", 45);
      case 5:
        return TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier5.requiredStreetCred", 50);
      default:
        return 50;
    }
  }

  public func GetUpgradeCostMultiplierForCurrentQuality(quality: gamedataQuality) -> Float {
    let currentTier = this.QualityToTier(quality);
    let nextTier = currentTier + 1;
    let mult = 7.0;

    switch nextTier {
      case 2:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.BlackDeck.Tiers.Tier2.upgradeCostMultiplier", 3.5);
        break;
      case 3:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.BlackDeck.Tiers.Tier3.upgradeCostMultiplier", 4.5);
        break;
      case 4:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.BlackDeck.Tiers.Tier4.upgradeCostMultiplier", 5.5);
        break;
      default:
        mult = TweakDBInterface.GetFloat(t"MordeakTechnica.BlackDeck.Tiers.Tier5.upgradeCostMultiplier", 7.0);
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

  public func CanPlayerUpgradeBlackDeckFromQuality(player: wref<PlayerPuppet>, currentQuality: gamedataQuality) -> Bool {
    if !IsDefined(player) {
      return false;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.enforceRequirements {
      return true;
    }

    let nextTier = this.QualityToTier(currentQuality) + 1;
    if nextTier > 5 {
      nextTier = 5;
    }

    let playerLevel = this.GetPlayerLevel(player);
    let playerCred = this.GetPlayerStreetCred(player);
    return playerLevel >= this.GetRequiredLevelForTier(nextTier)
      && playerCred >= this.GetRequiredStreetCredForTier(nextTier);
  }

  private func GetPlayerLevel(player: wref<PlayerPuppet>) -> Int32 {
    let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
    if !IsDefined(stats) {
      return 1;
    }
    return Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Level));
  }

  private func GetPlayerStreetCred(player: wref<PlayerPuppet>) -> Int32 {
    let devData = PlayerDevelopmentSystem.GetData(player);
    if !IsDefined(devData) {
      return 1;
    }
    return devData.GetProficiencyLevel(gamedataProficiencyType.StreetCred);
  }

  // Triggered natively when a Black Deck skill is uploaded via Cyberpunk's Tab scanner
  public func HandleNativeScannerAction(player: wref<PlayerPuppet>, target: wref<GameObject>, actionName: CName) -> Bool {
    switch actionName {
      case n"Mordeak_Deck_BlackICE":
        return this.ActivateAbilityInternal(player, "BlackICE", target, false);
      case n"Mordeak_Deck_ViralAttack":
        return this.ActivateAbilityInternal(player, "ViralAttack", target, false);
      case n"Mordeak_Deck_CorruptionSpread":
        return this.ActivateAbilityInternal(player, "CorruptionSpread", target, false);
      case n"Mordeak_Deck_KillerApplication":
        return this.ActivateAbilityInternal(player, "KillerApplication", target, false);
      case n"Mordeak_Deck_NetrunnerHunt":
        return this.ActivateAbilityInternal(player, "NetrunnerHunt", target, false);
      case n"Mordeak_Deck_DataTheft":
        return this.ActivateAbilityInternal(player, "DataTheft", target, false);
      case n"Mordeak_Deck_SuicideRunICE":
        return this.ActivateAbilityInternal(player, "SuicideRunICE", target, false);
      case n"Mordeak_Deck_NetworkFracture":
        return this.ActivateAbilityInternal(player, "NetworkFracture", target, false);
      case n"Mordeak_Deck_TheBlackwall":
        return this.ActivateAbilityInternal(player, "TheBlackwall", target, false);
      default:
        return false;
    }
  }
}

// ==============================================================================
// NATIVE TAB SCANNER COMPLETION HOOK (Black Deck Built-In Skills)
// ==============================================================================

@wrapMethod(BaseScriptableAction)
public func CompleteAction(gameInstance: GameInstance) -> Void {
  wrappedMethod(gameInstance);

  let record = this.GetObjectActionRecord();
  if !IsDefined(record) {
    return;
  }

  let blackDeck = BlackDeck.Get(gameInstance);
  if !IsDefined(blackDeck) {
    return;
  }

  let player = this.GetExecutor() as PlayerPuppet;
  if !IsDefined(player) {
    player = GetPlayer(gameInstance);
  }
  let target = GameInstance.FindEntityByID(gameInstance, this.GetRequesterID()) as GameObject;
  blackDeck.HandleNativeScannerAction(player, target, record.ActionName());
}

// ==============================================================================
// RIPPERDOC / CRAFTING UPGRADE HOOKS FOR BLACK DECK
// Enforces high component upgrade costs (3x-6x) and Level + Street Cred gates
// so the Black Deck scales strictly into late-game / endgame.
// ==============================================================================

@wrapMethod(CraftingSystem)
public final const func GetItemFinalUpgradeCost(itemData: wref<gameItemData>) -> array<IngredientData> {
  let ingredients = wrappedMethod(itemData);
  if !IsDefined(itemData) || !itemData.HasTag(n"BlackDeck") {
    return ingredients;
  }

  let blackDeck = BlackDeck.Get(this.GetGameInstance());
  if !IsDefined(blackDeck) {
    return ingredients;
  }

  let mult = blackDeck.GetUpgradeCostMultiplierForCurrentQuality(RPGManager.GetItemDataQuality(itemData));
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
  if !canUpgrade || !IsDefined(itemData) || !itemData.HasTag(n"BlackDeck") {
    return canUpgrade;
  }

  let game = this.GetGameInstance();
  let blackDeck = BlackDeck.Get(game);
  let player = GetPlayer(game);
  if !IsDefined(blackDeck) || !IsDefined(player) {
    return canUpgrade;
  }

  return blackDeck.CanPlayerUpgradeBlackDeckFromQuality(player, RPGManager.GetItemDataQuality(itemData));
}
