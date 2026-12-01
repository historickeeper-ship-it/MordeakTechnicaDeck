// Mordeak Technica - Joy Deck System
// Aligned with Mordeak Technica's joyware line for Negotiable Affection operations.
// Adapted to native Cyberpunk 2077 2.x systems: StatsSystem, AttitudeAgent,
// StatusEffectHelper, TargetingSystem, MarketSystem, RPGManager, DelaySystem,
// PlayerDevelopmentSystem, and QuestsSystem.

module MordeakTechnica.Decks.Joy

import MordeakTechnica.Settings.*

// ==============================================================================
// ABILITY METADATA
// ==============================================================================

public class JoyDeckAbility {
  public let abilityName: String;
  public let displayName: String;
  public let description: String;
  public let requiredTier: Int32;
  public let ramCost: Float;
  public let cooldown: Float;
  public let requiresTarget: Bool;
}

public class JoyDeckCooldownEntry {
  public let abilityName: String;
  public let readyAtTime: Float;
}

// ==============================================================================
// DELAY CALLBACKS (Revert temporary buffs & attitudes safely)
// ==============================================================================

public class JoyDeckRemoveStatModsCallback extends DelayCallback {
  private let m_game: GameInstance;
  private let m_entityID: EntityID;
  private let m_modifiers: array<ref<gameStatModifierData>>;

  public static func Create(game: GameInstance, entityID: EntityID, modifiers: array<ref<gameStatModifierData>>) -> ref<JoyDeckRemoveStatModsCallback> {
    let callback = new JoyDeckRemoveStatModsCallback();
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

public class JoyDeckRestoreAttitudeCallback extends DelayCallback {
  private let m_npc: wref<NPCPuppet>;
  private let m_player: wref<PlayerPuppet>;
  private let m_originalGroup: CName;
  private let m_originalAttitude: EAIAttitude;
  private let m_restoreGroup: Bool;

  public static func Create(npc: wref<NPCPuppet>, player: wref<PlayerPuppet>, originalGroup: CName, originalAttitude: EAIAttitude, restoreGroup: Bool) -> ref<JoyDeckRestoreAttitudeCallback> {
    let callback = new JoyDeckRestoreAttitudeCallback();
    callback.m_npc = npc;
    callback.m_player = player;
    callback.m_originalGroup = originalGroup;
    callback.m_originalAttitude = originalAttitude;
    callback.m_restoreGroup = restoreGroup;
    return callback;
  }

  public func Call() -> Void {
    if !IsDefined(this.m_npc) || !ScriptedPuppet.IsAlive(this.m_npc) {
      return;
    }

    let npcAttitude = this.m_npc.GetAttitudeAgent();
    if !IsDefined(npcAttitude) {
      return;
    }

    if this.m_restoreGroup && NotEquals(this.m_originalGroup, n"") {
      npcAttitude.SetAttitudeGroup(this.m_originalGroup);
    }

    if IsDefined(this.m_player) {
      let playerAttitude = this.m_player.GetAttitudeAgent();
      if IsDefined(playerAttitude) {
        npcAttitude.SetAttitudeTowards(playerAttitude, this.m_originalAttitude);
      }
    }
  }
}

public class JoyDeckExpireEconomyBuffCallback extends DelayCallback {
  private let m_deck: wref<JoyDeck>;
  private let m_buffTag: CName;

  public static func Create(deck: wref<JoyDeck>, buffTag: CName) -> ref<JoyDeckExpireEconomyBuffCallback> {
    let callback = new JoyDeckExpireEconomyBuffCallback();
    callback.m_deck = deck;
    callback.m_buffTag = buffTag;
    return callback;
  }

  public func Call() -> Void {
    if IsDefined(this.m_deck) {
      this.m_deck.ClearEconomyBuff(this.m_buffTag);
    }
  }
}

// ==============================================================================
// MAIN JOY DECK SYSTEM
// ==============================================================================

public class JoyDeck extends ScriptableSystem {
  private let m_deckName: String;
  private let m_deckID: TweakDBID;
  private let m_abilities: array<ref<JoyDeckAbility>>;
  private let m_cooldowns: array<ref<JoyDeckCooldownEntry>>;

  // Active vendor / economy multipliers read by MarketSystem & RPGManager hooks
  private let m_buyPriceMultiplier: Float;
  private let m_sellPriceMultiplier: Float;

  public static func Get(game: GameInstance) -> ref<JoyDeck> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Decks.Joy.JoyDeck") as JoyDeck;
  }

  private func OnAttach() -> Void {
    this.m_deckName = "Joy Deck";
    this.m_deckID = t"Items.Mordeak_JoyDeck";
    this.m_buyPriceMultiplier = 1.0;
    this.m_sellPriceMultiplier = 1.0;
    ArrayClear(this.m_abilities);
    ArrayClear(this.m_cooldowns);
    this.InitializeJoyAbilities();
  }

  private func OnDetach() -> Void {
    ArrayClear(this.m_abilities);
    ArrayClear(this.m_cooldowns);
    this.m_buyPriceMultiplier = 1.0;
    this.m_sellPriceMultiplier = 1.0;
  }

  private func InitializeJoyAbilities() -> Void {
    // Tier 1 (Common): Street-Level Charm
    this.RegisterAbility(
      "SweetTalk",
      "Sweet Talk",
      "+3 Cool, +25 Max HP, +50 Armor & 20% lower visibility for 30s.",
      1, 1.0, 10.0, false
    );
    this.RegisterAbility(
      "VelvetVoice",
      "Velvet Voice",
      "Calms & Blinds target NPC; grants +5 Cool & +35 Max HP for 30s.",
      1, 2.0, 15.0, true
    );

    // Tier 2 (Uncommon): Professional Negotiation
    this.RegisterAbility(
      "NegotiableTerms",
      "Negotiable Terms",
      "20% vendor discount, +4 Cool, +35 Max HP & +10% Mitigation for 120s.",
      2, 2.0, 30.0, false
    );
    this.RegisterAbility(
      "CharmOffensive",
      "Charm Offensive",
      "Turns up to 10 nearby non-boss NPCs in 15m Friendly & Relaxed for 15s.",
      3, 4.0, 45.0, false
    );

    // Tier 3 (Rare): VIP & Loyalty
    this.RegisterAbility(
      "VelvetRopes",
      "Velvet Ropes",
      "+75 Max HP, +100 Armor, +20% Mitigation, +5 Cool & 60% stealth for 60s.",
      3, 4.0, 60.0, false
    );
    this.RegisterAbility(
      "HeartStopper",
      "Heart Stopper",
      "Converts target non-boss NPC into a devoted ally fighting for V (30s).",
      3, 6.0, 90.0, true
    );

    // Tier 4 (Epic): Elite Joyware
    this.RegisterAbility(
      "DesireMachine",
      "Desire Machine",
      "35% vendor discount, +60 Max HP & +10% Crit (120s) + 500 Eddies & 150 Cred.",
      4, 4.0, 120.0, false
    );
    this.RegisterAbility(
      "PureJoy",
      "Pure Joy",
      "Full emotional override: drops non-boss target out of combat & pacifies.",
      4, 7.0, 150.0, true
    );

    // Tier 5 (Legendary): Joyware Mastery
    this.RegisterAbility(
      "NegotiableFate",
      "Negotiable Fate",
      "All Attributes 20, +100 HP, +150 Armor, +25% Mit, +15% Crit (60s) & calms hostiles.",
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
    let ability = new JoyDeckAbility();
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

  // Convenience entry point (used by DVRCF menu / hotkeys): auto-targets NPC under crosshair
  public func ActivateAbilityOnLookAt(abilityName: String) -> Bool {
    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if !IsDefined(player) {
      return false;
    }

    let lookAt = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, false, false) as NPCPuppet;
    return this.ActivateAbility(player, abilityName, lookAt);
  }

  public func ActivateAbility(player: wref<PlayerPuppet>, abilityName: String, target: wref<NPCPuppet>) -> Bool {
    return this.ActivateAbilityInternal(player, abilityName, target, true);
  }

  private func ActivateAbilityInternal(player: wref<PlayerPuppet>, abilityName: String, target: wref<NPCPuppet>, consumeRam: Bool) -> Bool {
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

    // Check Joy Deck is equipped and meets ability's deck tier requirement
    let enforceReqs = !IsDefined(settings) || settings.enforceRequirements;
    if enforceReqs {
      let deckTier = this.GetEquippedDeckTier(player);
      if deckTier <= 0 {
        this.ShowFeedback(player, "Joy Deck not equipped.");
        return false;
      }
      if deckTier < ability.requiredTier {
        this.ShowFeedback(player, ability.displayName + " unlocks at Tier " + IntToString(ability.requiredTier) + " Joy Deck (equipped: Tier " + IntToString(deckTier) + ").");
        return false;
      }
    }

    // Check target requirement
    if ability.requiresTarget && (!IsDefined(target) || !ScriptedPuppet.IsAlive(target)) {
      this.ShowFeedback(player, ability.displayName + " requires a living NPC target.");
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
      case "SweetTalk":
        success = this.ExecuteSweetTalk(player);
        break;
      case "VelvetVoice":
        success = this.ExecuteVelvetVoice(target, player);
        break;
      case "NegotiableTerms":
        success = this.ExecuteNegotiableTerms(player);
        break;
      case "CharmOffensive":
        success = this.ExecuteCharmOffensive(player);
        break;
      case "VelvetRopes":
        success = this.ExecuteVelvetRopes(player);
        break;
      case "HeartStopper":
        success = this.ExecuteHeartStopper(target, player);
        break;
      case "DesireMachine":
        success = this.ExecuteDesireMachine(player);
        break;
      case "PureJoy":
        success = this.ExecutePureJoy(target, player);
        break;
      case "NegotiableFate":
        success = this.ExecuteNegotiableFate(player);
        break;
    }

    if success {
      if consumeRam && enforceReqs && ability.ramCost > 0.0 {
        this.ModifyPlayerRam(player, -ability.ramCost);
      }
      this.StartCooldown(abilityName, ability.cooldown);
      this.ShowFeedback(player, "Joy Deck: " + ability.displayName + " activated.");
    }

    return success;
  }

  // ============================================================================
  // SKILL IMPLEMENTATIONS (All 9 adapted to real Cyberpunk 2077 2.x systems)
  // ============================================================================

  // 1. SWEET TALK: +3 Cool, +25 Max Health, +50 Armor & 20% lower visibility for 30s
  private func ExecuteSweetTalk(player: wref<PlayerPuppet>) -> Bool {
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Cool, gameStatModifierType.Additive, 3.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Additive, 25.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 50.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.80));
    this.ApplyTimedStatModifiers(player, mods, 30.0);
    return true;
  }

  // 2. VELVET VOICE: Calms target out of combat, applies brief optic daze, +5 Cool & +35 Max Health for 30s
  private func ExecuteVelvetVoice(target: wref<NPCPuppet>, player: wref<PlayerPuppet>) -> Bool {
    NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Cool, gameStatModifierType.Additive, 5.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Additive, 35.0));
    this.ApplyTimedStatModifiers(player, mods, 30.0);
    return true;
  }

  // 3. NEGOTIABLE TERMS: 20% cheaper vendor buys, +4 Cool, +35 Max Health & +10% Mitigation Chance for 120s
  private func ExecuteNegotiableTerms(player: wref<PlayerPuppet>) -> Bool {
    if this.m_buyPriceMultiplier > 0.80 {
      this.m_buyPriceMultiplier = 0.80;
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Cool, gameStatModifierType.Additive, 4.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Additive, 35.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MitigationChance, gameStatModifierType.Additive, 10.0));
    this.ApplyTimedStatModifiers(player, mods, 120.0);

    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      JoyDeckExpireEconomyBuffCallback.Create(this, n"NegotiableTerms"),
      120.0,
      false
    );
    return true;
  }

  // 4. CHARM OFFENSIVE: Up to 10 nearby NPCs within 15m become Friendly & Relaxed for 15s
  private func ExecuteCharmOffensive(player: wref<PlayerPuppet>) -> Bool {
    let nearby = this.GetNearbyNPCs(player, 15.0, 10);
    let i = 0;
    while i < ArraySize(nearby) {
      let npc = nearby[i];
      if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) && !npc.IsBoss() {
        this.TemporarilyCharmNPC(npc, player, 15.0, false);
      }
      i += 1;
    }
    return true;
  }

  // 5. VELVET ROPES: VIP Bodyguard Protocol — +75 Max Health, +100 Armor, +20% Mitigation Chance,
  //    +5 Cool & 60% visibility reduction for 60s
  private func ExecuteVelvetRopes(player: wref<PlayerPuppet>) -> Bool {
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Additive, 75.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 100.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MitigationChance, gameStatModifierType.Additive, 20.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Cool, gameStatModifierType.Additive, 5.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.40));
    this.ApplyTimedStatModifiers(player, mods, 60.0);
    return true;
  }

  // 6. HEART STOPPER: Converts target into a devoted ally fighting alongside V for 30s
  private func ExecuteHeartStopper(target: wref<NPCPuppet>, player: wref<PlayerPuppet>) -> Bool {
    if target.IsBoss() {
      this.ShowFeedback(player, "Heart Stopper cannot override boss-tier ICE.");
      return false;
    }

    this.TemporarilyCharmNPC(target, player, 30.0, true);
    return true;
  }

  // 7. DESIRE MACHINE: 35% vendor discount, +60 Max Health & +10% Crit Chance for 120s + 500 Eddies + 150 Street Cred XP
  private func ExecuteDesireMachine(player: wref<PlayerPuppet>) -> Bool {
    this.m_buyPriceMultiplier = 0.65;

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Additive, 60.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.CritChance, gameStatModifierType.Additive, 10.0));
    this.ApplyTimedStatModifiers(player, mods, 120.0);

    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      JoyDeckExpireEconomyBuffCallback.Create(this, n"DesireMachine"),
      120.0,
      false
    );

    // Grant high-roller Eddie dividend
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if IsDefined(ts) {
      ts.GiveItem(player, MarketSystem.Money(), 500);
    }

    // Grant Street Cred XP
    let devData = PlayerDevelopmentSystem.GetData(player);
    if IsDefined(devData) {
      devData.AddExperience(150, gamedataProficiencyType.StreetCred, telemetryLevelGainReason.Gameplay);
    }

    return true;
  }

  // 8. PURE JOY: Full emotional override — drops combat and applies non-lethal pacification
  private func ExecutePureJoy(target: wref<NPCPuppet>, player: wref<PlayerPuppet>) -> Bool {
    if target.IsBoss() {
      this.ShowFeedback(player, "Pure Joy cannot override boss-tier ICE.");
      return false;
    }

    NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
    this.TemporarilyCharmNPC(target, player, 25.0, false);
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Unconscious");
    return true;
  }

  // 9. NEGOTIABLE FATE: Raises all 5 Attributes to 20, grants +100 Max Health, +150 Armor,
  //    +25% Mitigation Chance & +15% Crit Chance for 60s, and calms nearby hostiles within 20m
  private func ExecuteNegotiableFate(player: wref<PlayerPuppet>) -> Bool {
    let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
    let statsID = Cast<StatsObjectID>(player.GetEntityID());
    let mods: array<ref<gameStatModifierData>>;

    let attrTypes: array<gamedataStatType> = [
      gamedataStatType.Strength,
      gamedataStatType.Reflexes,
      gamedataStatType.TechnicalAbility,
      gamedataStatType.Intelligence,
      gamedataStatType.Cool
    ];

    let i = 0;
    while i < ArraySize(attrTypes) {
      let currentVal = stats.GetStatValue(statsID, attrTypes[i]);
      let delta = 20.0 - currentVal;
      if delta > 0.0 {
        ArrayPush(mods, RPGManager.CreateStatModifier(attrTypes[i], gameStatModifierType.Additive, delta));
      }
      i += 1;
    }

    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Additive, 100.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 150.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MitigationChance, gameStatModifierType.Additive, 25.0));
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.CritChance, gameStatModifierType.Additive, 15.0));
    this.ApplyTimedStatModifiers(player, mods, 60.0);

    // Also pacify nearby hostiles within 20m for 20s
    let nearby = this.GetNearbyNPCs(player, 20.0, 12);
    let j = 0;
    while j < ArraySize(nearby) {
      let npc = nearby[j];
      if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) && !npc.IsBoss() {
        this.TemporarilyCharmNPC(npc, player, 20.0, false);
      }
      j += 1;
    }

    return true;
  }

  // ============================================================================
  // ENGINE HELPERS
  // ============================================================================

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
      JoyDeckRemoveStatModsCallback.Create(game, entityID, modifiers),
      duration,
      false
    );
  }

  private func TemporarilyCharmNPC(
    npc: wref<NPCPuppet>,
    player: wref<PlayerPuppet>,
    duration: Float,
    makeAlly: Bool
  ) -> Void {
    let npcAttitude = npc.GetAttitudeAgent();
    let playerAttitude = player.GetAttitudeAgent();
    if !IsDefined(npcAttitude) || !IsDefined(playerAttitude) {
      return;
    }

    let originalGroup = npcAttitude.GetAttitudeGroup();
    let originalAttitude = npcAttitude.GetAttitudeTowards(playerAttitude);

    if makeAlly {
      npcAttitude.SetAttitudeGroup(n"player");
    }
    npcAttitude.SetAttitudeTowards(playerAttitude, EAIAttitude.AIA_Friendly);
    NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Relaxed);

    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      JoyDeckRestoreAttitudeCallback.Create(npc, player, originalGroup, originalAttitude, makeAlly),
      duration,
      false
    );
  }

  private func GetNearbyNPCs(player: wref<PlayerPuppet>, range: Float, maxCount: Int32) -> array<wref<NPCPuppet>> {
    let result: array<wref<NPCPuppet>>;
    let game = this.GetGameInstance();
    let targeting = GameInstance.GetTargetingSystem(game);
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

  public func HasJoyDeckEquipped(player: wref<PlayerPuppet>) -> Bool {
    return this.GetEquippedDeckTier(player) > 0;
  }

  // Returns 1-5 matching equipped Joy Deck cyberware quality tier (0 if not equipped)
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
    if !IsDefined(itemData) || !itemData.HasTag(n"JoyDeck") {
      return 0;
    }

    let tdbid = ItemID.GetTDBID(activeDeck);
    if tdbid == t"Items.Mordeak_JoyDeck" {
      return 1;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Uncommon" {
      return 2;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Rare" {
      return 3;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Epic" {
      return 4;
    }
    if tdbid == t"Items.Mordeak_JoyDeck_Legendary" {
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
  // COOLDOWN & ECONOMY STATE HELPERS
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

    let entry = new JoyDeckCooldownEntry();
    entry.abilityName = abilityName;
    entry.readyAtTime = readyAt;
    ArrayPush(this.m_cooldowns, entry);
  }

  public func ClearEconomyBuff(buffTag: CName) -> Void {
    if Equals(buffTag, n"NegotiableTerms") {
      if this.m_buyPriceMultiplier >= 0.80 {
        this.m_buyPriceMultiplier = 1.0;
      }
    } else if Equals(buffTag, n"DesireMachine") {
      this.m_buyPriceMultiplier = 1.0;
      this.m_sellPriceMultiplier = 1.0;
    }
  }

  public func GetBuyPriceMultiplier() -> Float {
    return this.m_buyPriceMultiplier;
  }

  public func GetSellPriceMultiplier() -> Float {
    return this.m_sellPriceMultiplier;
  }

  public func GetDeckName() -> String {
    return this.m_deckName;
  }

  public func GetAbility(abilityName: String) -> ref<JoyDeckAbility> {
    let i = 0;
    while i < ArraySize(this.m_abilities) {
      if Equals(this.m_abilities[i].abilityName, abilityName) {
        return this.m_abilities[i];
      }
      i += 1;
    }
    return null;
  }

  public func GetAllAbilities() -> array<ref<JoyDeckAbility>> {
    return this.m_abilities;
  }

  // Permanent always-on Joy Deck vendor discount by equipped tier (T1: 5% -> T5: 35%)
  public func GetEffectiveBuyPriceMultiplier(player: wref<PlayerPuppet>) -> Float {
    let mult = this.m_buyPriceMultiplier;
    if IsDefined(player) {
      let tier = this.GetEquippedDeckTier(player);
      let passiveMult = 1.0;
      if tier == 1 {
        passiveMult = 0.95;
      } else if tier == 2 {
        passiveMult = 0.85;
      } else if tier == 3 {
        passiveMult = 0.80;
      } else if tier == 4 {
        passiveMult = 0.70;
      } else if tier >= 5 {
        passiveMult = 0.65;
      }
      if passiveMult < mult {
        mult = passiveMult;
      }
    }
    return mult;
  }

  // Triggered natively when a Joy Deck skill is uploaded via Cyberpunk's Tab scanner
  public func HandleNativeScannerAction(player: wref<PlayerPuppet>, target: wref<GameObject>, actionName: CName) -> Bool {
    switch actionName {
      case n"Mordeak_Deck_SweetTalk":
        return this.ActivateAbilityInternal(player, "SweetTalk", target as NPCPuppet, false);
      case n"Mordeak_Deck_VelvetVoice":
        return this.ActivateAbilityInternal(player, "VelvetVoice", target as NPCPuppet, false);
      case n"Mordeak_Deck_NegotiableTerms":
        return this.ActivateAbilityInternal(player, "NegotiableTerms", target as NPCPuppet, false);
      case n"Mordeak_Deck_CharmOffensive":
        return this.ActivateAbilityInternal(player, "CharmOffensive", target as NPCPuppet, false);
      case n"Mordeak_Deck_VelvetRopes":
        return this.ActivateAbilityInternal(player, "VelvetRopes", target as NPCPuppet, false);
      case n"Mordeak_Deck_HeartStopper":
        return this.ActivateAbilityInternal(player, "HeartStopper", target as NPCPuppet, false);
      case n"Mordeak_Deck_DesireMachine":
        return this.ActivateAbilityInternal(player, "DesireMachine", target as NPCPuppet, false);
      case n"Mordeak_Deck_PureJoy":
        return this.ActivateAbilityInternal(player, "PureJoy", target as NPCPuppet, false);
      case n"Mordeak_Deck_NegotiableFate":
        return this.ActivateAbilityInternal(player, "NegotiableFate", target as NPCPuppet, false);
      default:
        return false;
    }
  }
}

// ==============================================================================
// NATIVE TAB SCANNER COMPLETION HOOK (Joy Deck Built-In Skills)
// ==============================================================================

@wrapMethod(BaseScriptableAction)
public func CompleteAction(gameInstance: GameInstance) -> Void {
  wrappedMethod(gameInstance);

  let record = this.GetObjectActionRecord();
  if !IsDefined(record) {
    return;
  }

  let joyDeck = JoyDeck.Get(gameInstance);
  if !IsDefined(joyDeck) {
    return;
  }

  let player = this.GetExecutor() as PlayerPuppet;
  if !IsDefined(player) {
    player = GetPlayer(gameInstance);
  }
  let target = GameInstance.FindEntityByID(gameInstance, this.GetRequesterID()) as GameObject;
  joyDeck.HandleNativeScannerAction(player, target, record.ActionName());
}

// ==============================================================================
// VENDOR PRICE HOOKS (Always-on Joy Deck Tier Vendor Discount: 5% -> 35%)
// ==============================================================================

@wrapMethod(MarketSystem)
public final static func GetBuyPrice(vendorObject: wref<GameObject>, itemID: ItemID) -> Int32 {
  let basePrice = wrappedMethod(vendorObject, itemID);
  if !IsDefined(vendorObject) {
    return basePrice;
  }

  let game = vendorObject.GetGame();
  let joyDeck = JoyDeck.Get(game);
  if IsDefined(joyDeck) {
    let mult = joyDeck.GetEffectiveBuyPriceMultiplier(GetPlayer(game));
    if mult < 1.0 {
      let adjusted = Cast<Int32>(Cast<Float>(basePrice) * mult);
      return adjusted > 1 ? adjusted : 1;
    }
  }
  return basePrice;
}
