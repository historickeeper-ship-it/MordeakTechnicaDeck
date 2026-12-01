// Mordeak Technica - Custom Quickhack System
// Handles custom execution payloads and Mordeak Technica cyberware synergies
// (VelvetTouch, NeverLock, RawDog, SmoothSkin) for all 12 custom quickhacks.
// Abilities unlock progressively across Tiers 2 -> 3 -> 4 -> 5, and a hard
// BaseScriptableAction.GetCost() floor guarantees quickhacks never go negative
// or grant RAM to the player.

module MordeakTechnica.Quickhacks

import MordeakTechnica.Settings.*

// ==============================================================================
// DATA & CALLBACK CLASSES
// ==============================================================================

public class QuickHackData {
  public let name: String;
  public let actionName: CName;
  public let actionNameT3: CName;
  public let actionNameT4: CName;
  public let actionNameT5: CName;
  public let cost: Float;
  public let minLevel: Int32;
  public let cooldown: Float;
}

public class MordeakQHRemoveStatModsCallback extends DelayCallback {
  private let m_game: GameInstance;
  private let m_entityID: EntityID;
  private let m_modifiers: array<ref<gameStatModifierData>>;

  public static func Create(game: GameInstance, entityID: EntityID, modifiers: array<ref<gameStatModifierData>>) -> ref<MordeakQHRemoveStatModsCallback> {
    let callback = new MordeakQHRemoveStatModsCallback();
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
// MAIN QUICKHACK SYSTEM
// ==============================================================================

public class MordeakQuickHackSystem extends ScriptableSystem {
  private let m_quickhacks: array<ref<QuickHackData>>;
  private let m_lastSkimmedTargetID: EntityID;
  private let m_skimmedTargetIDs: array<EntityID>;
  private let m_taxedTargetIDs: array<EntityID>;

  public static func Get(game: GameInstance) -> ref<MordeakQuickHackSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quickhacks.MordeakQuickHackSystem") as MordeakQuickHackSystem;
  }

  private func OnAttach() -> Void {
    ArrayClear(this.m_quickhacks);
    ArrayClear(this.m_skimmedTargetIDs);
    ArrayClear(this.m_taxedTargetIDs);
    this.Initialize();
  }

  private func OnDetach() -> Void {
    ArrayClear(this.m_quickhacks);
    ArrayClear(this.m_skimmedTargetIDs);
    ArrayClear(this.m_taxedTargetIDs);
  }

  private func Initialize() -> Void {
    this.RegisterQuickHack("SkimLedger", n"Mordeak_SkimLedger", n"Mordeak_SkimLedger_T3", n"Mordeak_SkimLedger_T4", n"Mordeak_SkimLedger_T5", 2.0, 15, 45.0);
    this.RegisterQuickHack("DollhouseLoop", n"Mordeak_DollhouseLoop", n"Mordeak_DollhouseLoop_T3", n"Mordeak_DollhouseLoop_T4", n"Mordeak_DollhouseLoop_T5", 3.0, 18, 60.0);
    this.RegisterQuickHack("FrictionBurn", n"Mordeak_FrictionBurn", n"Mordeak_FrictionBurn_T3", n"Mordeak_FrictionBurn_T4", n"Mordeak_FrictionBurn_T5", 4.0, 20, 50.0);
    this.RegisterQuickHack("DeadZonePing", n"Mordeak_DeadZonePing", n"Mordeak_DeadZonePing_T3", n"Mordeak_DeadZonePing_T4", n"Mordeak_DeadZonePing_T5", 2.0, 16, 55.0);
    this.RegisterQuickHack("BadBatch", n"Mordeak_BadBatch", n"Mordeak_BadBatch_T3", n"Mordeak_BadBatch_T4", n"Mordeak_BadBatch_T5", 5.0, 22, 65.0);
    this.RegisterQuickHack("AlibiSpoof", n"Mordeak_AlibiSpoof", n"Mordeak_AlibiSpoof_T3", n"Mordeak_AlibiSpoof_T4", n"Mordeak_AlibiSpoof_T5", 4.0, 25, 90.0);
    this.RegisterQuickHack("BlackoutTab", n"Mordeak_BlackoutTab", n"Mordeak_BlackoutTab_T3", n"Mordeak_BlackoutTab_T4", n"Mordeak_BlackoutTab_T5", 5.0, 25, 120.0);
    this.RegisterQuickHack("ChromeTax", n"Mordeak_ChromeTax", n"Mordeak_ChromeTax_T3", n"Mordeak_ChromeTax_T4", n"Mordeak_ChromeTax_T5", 3.0, 21, 70.0);
    this.RegisterQuickHack("PhantomPulse", n"Mordeak_PhantomPulse", n"Mordeak_PhantomPulse_T3", n"Mordeak_PhantomPulse_T4", n"Mordeak_PhantomPulse_T5", 2.0, 12, 40.0);
    this.RegisterQuickHack("SiphonCharge", n"Mordeak_SiphonCharge", n"Mordeak_SiphonCharge_T3", n"Mordeak_SiphonCharge_T4", n"Mordeak_SiphonCharge_T5", 3.0, 17, 55.0);
    this.RegisterQuickHack("BlackMarketSpoof", n"Mordeak_BlackMarketSpoof", n"Mordeak_BlackMarketSpoof_T3", n"Mordeak_BlackMarketSpoof_T4", n"Mordeak_BlackMarketSpoof_T5", 4.0, 19, 50.0);
    this.RegisterQuickHack("VelvetLocking", n"Mordeak_VelvetLocking", n"Mordeak_VelvetLocking_T3", n"Mordeak_VelvetLocking_T4", n"Mordeak_VelvetLocking_T5", 3.0, 23, 75.0);
  }

  private func RegisterQuickHack(
    name: String,
    actionName: CName,
    actionNameT3: CName,
    actionNameT4: CName,
    actionNameT5: CName,
    cost: Float,
    minLevel: Int32,
    cooldown: Float
  ) -> Void {
    let data = new QuickHackData();
    data.name = name;
    data.actionName = actionName;
    data.actionNameT3 = actionNameT3;
    data.actionNameT4 = actionNameT4;
    data.actionNameT5 = actionNameT5;
    data.cost = cost;
    data.minLevel = minLevel;
    data.cooldown = cooldown;
    ArrayPush(this.m_quickhacks, data);
  }

  // ============================================================================
  // PUBLIC QUERIES & DISPATCH
  // ============================================================================

  public func GetQuickHackByName(name: String) -> ref<QuickHackData> {
    let i = 0;
    while i < ArraySize(this.m_quickhacks) {
      if Equals(this.m_quickhacks[i].name, name) {
        return this.m_quickhacks[i];
      }
      i += 1;
    }
    return null;
  }

  public func GetQuickHackByActionName(actionName: CName) -> ref<QuickHackData> {
    let i = 0;
    while i < ArraySize(this.m_quickhacks) {
      let qh = this.m_quickhacks[i];
      if Equals(qh.actionName, actionName)
        || Equals(qh.actionNameT3, actionName)
        || Equals(qh.actionNameT4, actionName)
        || Equals(qh.actionNameT5, actionName) {
        return qh;
      }
      i += 1;
    }
    return null;
  }

  public func IsAnyMordeakActionName(actionName: CName) -> Bool {
    if IsDefined(this.GetQuickHackByActionName(actionName)) {
      return true;
    }
    let nameStr = NameToString(actionName);
    return StrBeginsWith(nameStr, "Mordeak_Deck_");
  }

  public func GetQuickHackTierForActionName(actionName: CName) -> Int32 {
    let i = 0;
    while i < ArraySize(this.m_quickhacks) {
      let qh = this.m_quickhacks[i];
      if Equals(qh.actionName, actionName) {
        return 2;
      }
      if Equals(qh.actionNameT3, actionName) {
        return 3;
      }
      if Equals(qh.actionNameT4, actionName) {
        return 4;
      }
      if Equals(qh.actionNameT5, actionName) {
        return 5;
      }
      i += 1;
    }
    return 2;
  }

  public func CanExecute(player: wref<PlayerPuppet>, quickhackName: String) -> Bool {
    if !IsDefined(player) {
      return false;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.enabled {
      return false;
    }

    let qh = this.GetQuickHackByName(quickhackName);
    if !IsDefined(qh) {
      return false;
    }

    if IsDefined(settings) && !settings.enforceRequirements {
      return true;
    }

    let level = this.GetPlayerLevel(player);
    let ram = this.GetPlayerCurrentRam(player);
    return level >= qh.minLevel && ram >= qh.cost;
  }

  // Called automatically when any Mordeak quickhack (Tier 2-5) finishes uploading via native scanner
  public func HandleNativeQuickHackAction(player: wref<PlayerPuppet>, target: wref<NPCPuppet>, actionName: CName) -> Bool {
    let qh = this.GetQuickHackByActionName(actionName);
    if !IsDefined(qh) {
      return false;
    }
    let tier = this.GetQuickHackTierForActionName(actionName);
    return this.ExecuteQuickHackPayload(player, target, qh.name, tier);
  }

  // Direct API entry point (checks requirements & consumes RAM; defaults to Tier 2)
  public func ExecuteQuickHack(player: wref<PlayerPuppet>, target: wref<NPCPuppet>, quickhackName: String) -> Bool {
    if !this.CanExecute(player, quickhackName) {
      return false;
    }

    let qh = this.GetQuickHackByName(quickhackName);
    let success = this.ExecuteQuickHackPayload(player, target, quickhackName, 2);
    if success && IsDefined(qh) {
      let settings = MordeakDeckSettings.Get(this.GetGameInstance());
      if !IsDefined(settings) || settings.enforceRequirements {
        let ramCost = qh.cost < 1.0 ? 1.0 : qh.cost;
        this.ModifyStatPool(player, gamedataStatPoolType.Memory, -ramCost, false);
      }
    }
    return success;
  }

  private func ExecuteQuickHackPayload(player: wref<PlayerPuppet>, target: wref<NPCPuppet>, quickhackName: String, tier: Int32) -> Bool {
    if !IsDefined(player) {
      return false;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.enabled {
      return false;
    }

    switch quickhackName {
      case "SkimLedger":
        return this.ExecuteSkimLedger(target, player, tier);
      case "DollhouseLoop":
        return this.ExecuteDollhouseLoop(target, player, tier);
      case "FrictionBurn":
        return this.ExecuteFrictionBurn(target, player, tier);
      case "DeadZonePing":
        return this.ExecuteDeadZonePing(player, tier);
      case "BadBatch":
        return this.ExecuteBadBatch(target, player, tier);
      case "AlibiSpoof":
        return this.ExecuteAlibiSpoof(player, tier);
      case "BlackoutTab":
        return this.ExecuteBlackoutTab(target, player, tier);
      case "ChromeTax":
        return this.ExecuteChromeTax(target, player, tier);
      case "PhantomPulse":
        return this.ExecutePhantomPulse(target, player, tier);
      case "SiphonCharge":
        return this.ExecuteSiphonCharge(target, player, tier);
      case "BlackMarketSpoof":
        return this.ExecuteBlackMarketSpoof(target, player, tier);
      case "VelvetLocking":
        return this.ExecuteVelvetLocking(target, player, tier);
    }
    return false;
  }

  // ============================================================================
  // 12 CUSTOM QUICKHACK IMPLEMENTATIONS (Balanced & Tier-Unlocked T2 -> T5)
  // ============================================================================

  // 1. SKIM LEDGER: Once per NPC — T2: 10% eddies | T3: 15% + Chrome Tax combo mark |
  //    T4: 20% + calms target | T5: 25% (+25% bonus with VelvetTouch)
  private func ExecuteSkimLedger(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    let targetID = target.GetEntityID();
    if !ArrayContains(this.m_skimmedTargetIDs, targetID) {
      this.TrackSkimmedTarget(targetID);

      let targetWealth = this.EstimateNPCWealth(target);
      let ratio = 0.10 + (Cast<Float>(tier - 2) * 0.05);
      if ratio < 0.10 {
        ratio = 0.10;
      }
      if ratio > 0.25 {
        ratio = 0.25;
      }

      let siphonAmount = Cast<Int32>(Cast<Float>(targetWealth) * ratio);
      if siphonAmount < 25 {
        siphonAmount = 25;
      }
      let tierCap = 120 + ((tier - 2) * 80);
      if siphonAmount > tierCap {
        siphonAmount = tierCap;
      }

      if tier >= 5 && this.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch") {
        siphonAmount = Cast<Int32>(Cast<Float>(siphonAmount) * 1.25);
      }

      this.GivePlayerMoney(player, siphonAmount);
    }

    if tier >= 3 {
      this.m_lastSkimmedTargetID = targetID;
    }
    if tier >= 4 && !target.IsBoss() {
      NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
    }
    return true;
  }

  // 2. DOLLHOUSE LOOP: T2: Blind | T3: +Memory Wipe | T4: +Cripple Movement |
  //    T5: +Drop alert (non-boss) & NeverLock 10s stealth cloak (+2 Cool)
  private func ExecuteDollhouseLoop(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.MemoryWipeLevel2");
    }
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");
    }
    if tier >= 5 {
      if !target.IsBoss() {
        NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
      }
      if this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock") {
        let mods: array<ref<gameStatModifierData>>;
        ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.45));
        ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Cool, gameStatModifierType.Additive, 2.0));
        this.ApplyTimedStatModifiers(player, mods, 10.0);
      }
    }
    return true;
  }

  // 3. FRICTION BURN: T2: Overheat | T3: +Poisoned | T4: +Weapon Glitch |
  //    T5: +RawDog 8s (+50% Thermal & Chemical resist)
  private func ExecuteFrictionBurn(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.OverheatLevel4");
    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Poisoned");
    }
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    }
    if tier >= 5 && this.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.ThermalResistance, gameStatModifierType.Additive, 50.0));
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.ChemicalResistance, gameStatModifierType.Additive, 50.0));
      this.ApplyTimedStatModifiers(player, mods, 8.0);
    }
    return true;
  }

  // 4. DEAD-ZONE PING: T2: 16m ping (up to 10) | T3: 22m + 5s stealth (0.55x) |
  //    T4: 28m + 7s stealth (0.40x) | T5: 34m (1.25x NeverLock) + 9s stealth (0.30x)
  private func ExecuteDeadZonePing(player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    let range = 16.0 + (Cast<Float>(tier - 2) * 6.0);
    if tier >= 5 && this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock") {
      range = range * 1.25;
    }

    let maxTargets = 10 + ((tier - 2) * 3);
    let npcs = this.GetNearbyNPCs(player, range, maxTargets);
    let i = 0;
    while i < ArraySize(npcs) {
      StatusEffectHelper.ApplyStatusEffect(npcs[i], t"BaseStatusEffect.PingLvl2MarkStatusEffect");
      i += 1;
    }

    let devices = this.GetNearbyDevices(player, range, maxTargets);
    let j = 0;
    while j < ArraySize(devices) {
      StatusEffectHelper.ApplyStatusEffect(devices[j], t"BaseStatusEffect.PingLvl2MarkStatusEffect");
      j += 1;
    }

    if tier >= 3 {
      let visMult = 0.55;
      let cloakDur = 5.0;
      if tier == 4 {
        visMult = 0.40;
        cloakDur = 7.0;
      } else if tier >= 5 {
        visMult = 0.30;
        cloakDur = 9.0;
      }
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, visMult));
      this.ApplyTimedStatModifiers(player, mods, cloakDur);
    }
    return true;
  }

  // 5. BAD BATCH: T2: Contagion (primary only) | T3: +spreads Contagion to 2 nearby (4m) |
  //    T4: +Blind to up to 3 nearby (5.5m) | T5: +Weapon Glitch to up to 4 (7m) & SmoothSkin/RawDog 15% speed (6s)
  private func ExecuteBadBatch(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Poisoned");
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
    }
    if tier >= 5 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    }

    if tier >= 3 {
      let radius = 4.0 + (Cast<Float>(tier - 3) * 1.5);
      let maxSpread = 2 + (tier - 3);
      let origin = target.GetWorldPosition();
      let spreadCount = 0;
      let candidates = this.GetNearbyNPCs(player, 28.0, 16);
      let i = 0;
      while i < ArraySize(candidates) && spreadCount < maxSpread {
        let enemy = candidates[i];
        if enemy.GetEntityID() != target.GetEntityID() && Vector4.Distance(enemy.GetWorldPosition(), origin) <= radius {
          StatusEffectHelper.ApplyStatusEffect(enemy, t"BaseStatusEffect.Poisoned");
          if tier >= 4 {
            StatusEffectHelper.ApplyStatusEffect(enemy, t"BaseStatusEffect.Blind");
          }
          if tier >= 5 {
            StatusEffectHelper.ApplyStatusEffect(enemy, t"BaseStatusEffect.WeaponMalfunction");
          }
          spreadCount += 1;
        }
        i += 1;
      }
    }

    if tier >= 5
      && (this.PlayerHasCyberware(player, "SmoothSkin", n"mordeak_cw_smoothskin")
        || this.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog")) {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, 1.15));
      this.ApplyTimedStatModifiers(player, mods, 6.0);
    }
    return true;
  }

  // 6. ALIBI SPOOF: T2: 6s stealth cloak (0.40x vis) | T3: +halts active netrunner trace |
  //    T4: +resets up to 5 nearby non-boss enemies in 14m | T5: resets up to 8 in 20m (+NeverLock ping)
  private func ExecuteAlibiSpoof(player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    let visMult = tier >= 4 ? 0.30 : 0.40;
    let cloakDur = 6.0 + (Cast<Float>(tier - 2) * 1.5);
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, visMult));
    this.ApplyTimedStatModifiers(player, mods, cloakDur);

    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.RevealInterrupted");
      player.SetIsBeingRevealed(false);
    }

    if tier >= 4 {
      let hasNeverLock = tier >= 5 && this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock");
      let radius = tier >= 5 ? 20.0 : 14.0;
      let maxTargets = tier >= 5 ? 8 : 5;
      let nearby = this.GetNearbyNPCs(player, radius, maxTargets);
      let i = 0;
      while i < ArraySize(nearby) {
        if !nearby[i].IsBoss() {
          StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.MemoryWipeLevel2");
          NPCPuppet.ChangeHighLevelState(nearby[i], gamedataNPCHighLevelState.Relaxed);
        }
        if hasNeverLock {
          StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.PingLvl2MarkStatusEffect");
        }
        i += 1;
      }
    }
    return true;
  }

  // 7. BLACKOUT TAB: T2: Memory Wipe + Blind (non-boss) | T3: +Cripple Movement lockdown |
  //    T4: +Non-lethal Unconscious knockout (non-boss) | T5: +clears trace & VelvetTouch 10s stealth (0.40x)
  private func ExecuteBlackoutTab(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) || target.IsBoss() {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.MemoryWipeLevel2");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");

    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");
    }
    if tier >= 4 {
      NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Unconscious");
    }
    if tier >= 5 {
      StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.RevealInterrupted");
      player.SetIsBeingRevealed(false);
      if this.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch") {
        let mods: array<ref<gameStatModifierData>>;
        ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.40));
        this.ApplyTimedStatModifiers(player, mods, 10.0);
      }
    }
    return true;
  }

  // 8. CHROME TAX: T2: Cyberware Malfunction | T3: +1 Rare component (once per NPC) |
  //    T4: +Cripple Movement & 1 Epic component (once per NPC) |
  //    T5: +1 Legendary component & Skim Ledger combo bonus (+1 component & 150 Eddies, once per NPC)
  private func ExecuteChromeTax(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.DisableCyberwareAndCyberwareStatusEffects");
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");
    }

    let targetID = target.GetEntityID();
    if tier >= 3 && !ArrayContains(this.m_taxedTargetIDs, targetID) {
      this.TrackTaxedTarget(targetID);

      let isCombo = tier >= 5 && Equals(targetID, this.m_lastSkimmedTargetID);
      let componentQty = isCombo ? 2 : 1;

      let matID = t"Items.RareMaterial1";
      if tier == 4 {
        matID = t"Items.EpicMaterial1";
      } else if tier >= 5 {
        matID = t"Items.LegendaryMaterial1";
      }

      let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
      if IsDefined(ts) {
        ts.GiveItem(player, ItemID.FromTDBID(matID), componentQty);
        if isCombo {
          ts.GiveItem(player, MarketSystem.Money(), 150);
        }
      }
    }
    return true;
  }

  // 9. PHANTOM PULSE: T2: Single-target Blind | T3: +Drops target out of alert (non-boss) |
  //    T4: +NeverLock spreads to 2 nearby (6m) | T5: spreads to 3 nearby (9m)
  private func ExecutePhantomPulse(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
    if tier >= 3 && !target.IsBoss() {
      NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
    }

    if tier >= 4 && this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock") {
      let range = tier >= 5 ? 9.0 : 6.0;
      let maxSpread = tier >= 5 ? 3 : 2;
      let origin = target.GetWorldPosition();
      let spreadCount = 0;
      let nearby = this.GetNearbyNPCs(player, 24.0, 12);
      let i = 0;
      while i < ArraySize(nearby) && spreadCount < maxSpread {
        if nearby[i].GetEntityID() != target.GetEntityID()
          && !nearby[i].IsBoss()
          && Vector4.Distance(nearby[i].GetWorldPosition(), origin) <= range {
          StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.Blind");
          NPCPuppet.ChangeHighLevelState(nearby[i], gamedataNPCHighLevelState.Relaxed);
          spreadCount += 1;
        }
        i += 1;
      }
    }
    return true;
  }

  // 10. SIPHON CHARGE: NEVER restores RAM.
  //     T2: Drains target Stamina (-20%) & restores 15% player Stamina |
  //     T3: +Weapon Glitch | T4: +Restores 8% HP | T5: +12% HP & RawDog (+2 Body for 6s)
  private func ExecuteSiphonCharge(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    let drainStamina = 20.0 + (Cast<Float>(tier - 2) * 5.0);
    this.ModifyStatPool(target, gamedataStatPoolType.Stamina, -drainStamina, true);
    this.ModifyStatPool(player, gamedataStatPoolType.Stamina, 15.0 + (Cast<Float>(tier - 2) * 5.0), true);

    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    }
    if tier >= 4 {
      let restoreHpPct = tier >= 5 ? 12.0 : 8.0;
      this.ModifyStatPool(player, gamedataStatPoolType.Health, restoreHpPct, true);
    }
    if tier >= 5 && this.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Strength, gameStatModifierType.Additive, 2.0));
      this.ApplyTimedStatModifiers(player, mods, 6.0);
    }
    return true;
  }

  // 11. BLACK-MARKET SPOOF: T2: Weapon Glitch + Blind (non-boss) | T3: +Cyberware Malfunction |
  //     T4: +Madness frenzy (non-boss) | T5: +SmoothSkin 10s stealth cloak (0.35x vis)
  private func ExecuteBlackMarketSpoof(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) || target.IsBoss() {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");

    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.DisableCyberwareAndCyberwareStatusEffects");
    }
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Madness");
    }
    if tier >= 5 && this.PlayerHasCyberware(player, "SmoothSkin", n"mordeak_cw_smoothskin") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.35));
      this.ApplyTimedStatModifiers(player, mods, 10.0);
    }
    return true;
  }

  // 12. VELVET LOCKING: T2: Cripple Movement | T3: +Memory Wipe |
  //     T4: +Cyberware Malfunction | T5: +VelvetTouch Blind & 8s cloak (0.35x vis)
  private func ExecuteVelvetLocking(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");
    if tier >= 3 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.MemoryWipeLevel2");
    }
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.DisableCyberwareAndCyberwareStatusEffects");
    }
    if tier >= 5 && this.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch") {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.35));
      this.ApplyTimedStatModifiers(player, mods, 8.0);
    }
    return true;
  }

  // ============================================================================
  // ENGINE HELPERS
  // ============================================================================

  private func TrackSkimmedTarget(targetID: EntityID) -> Void {
    if ArraySize(this.m_skimmedTargetIDs) >= 128 {
      ArrayErase(this.m_skimmedTargetIDs, 0);
    }
    ArrayPush(this.m_skimmedTargetIDs, targetID);
  }

  private func TrackTaxedTarget(targetID: EntityID) -> Void {
    if ArraySize(this.m_taxedTargetIDs) >= 128 {
      ArrayErase(this.m_taxedTargetIDs, 0);
    }
    ArrayPush(this.m_taxedTargetIDs, targetID);
  }

  private func GetPlayerLevel(player: wref<PlayerPuppet>) -> Int32 {
    let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
    if !IsDefined(stats) {
      return 1;
    }
    return Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Level));
  }

  private func GetPlayerCurrentRam(player: wref<PlayerPuppet>) -> Float {
    let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
    if !IsDefined(pools) {
      return 0.0;
    }
    return pools.GetStatPoolValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatPoolType.Memory, false);
  }

  private func EstimateNPCWealth(npc: wref<NPCPuppet>) -> Int32 {
    let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
    if !IsDefined(stats) {
      return 300;
    }
    let npcLevel = Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.PowerLevel));
    let baseWealth = 180 + (npcLevel * 12);
    if npc.IsBoss() {
      baseWealth = Cast<Int32>(Cast<Float>(baseWealth) * 1.5);
    }
    return baseWealth;
  }

  private func GivePlayerMoney(player: wref<PlayerPuppet>, amount: Int32) -> Void {
    if amount <= 0 {
      return;
    }
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if IsDefined(ts) {
      ts.GiveItem(player, MarketSystem.Money(), amount);
    }
  }

  private func ModifyStatPool(target: wref<GameObject>, poolType: gamedataStatPoolType, delta: Float, isPercent: Bool) -> Void {
    let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
    if !IsDefined(pools) || !IsDefined(target) {
      return;
    }
    pools.RequestChangingStatPoolValue(
      Cast<StatsObjectID>(target.GetEntityID()),
      poolType,
      delta,
      target,
      false,
      isPercent
    );
  }

  // Checks companion cyberware fact OR tagged item in player inventory
  private func PlayerHasCyberware(player: wref<PlayerPuppet>, cyberwareTag: String, factName: CName) -> Bool {
    let game = this.GetGameInstance();

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) && quests.GetFact(factName) > 0 {
      return true;
    }

    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      let items: array<wref<gameItemData>>;
      ts.GetItemListByTag(player, StringToName(cyberwareTag), items);
      if ArraySize(items) > 0 {
        return true;
      }
    }

    return false;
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
      MordeakQHRemoveStatModsCallback.Create(game, entityID, modifiers),
      duration,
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
}

// ==============================================================================
// NATIVE NPC QUICKHACK MATCHING HOOK
// Cyberpunk 2077 matches slotted quickhacks and built-in deck skills against a
// target NPC's Character_Record.objectActions by ActionName(). Because Mordeak
// custom quickhacks (Mordeak_*) and built-in deck skills (Mordeak_Deck_*) use
// custom ActionNames not present on vanilla Character records, the scanner drops
// them and shows "No quickhacks installed" if only Mordeak programs are slotted.
// This hook registers active player Mordeak quickhacks/skills onto any hackable
// NPC's remote PuppetAction list while preserving all vanilla exposure/ICE rules.
// ==============================================================================

@wrapMethod(ScriptedPuppetPS)
public const func GetAllChoices(const actions: script_ref<[wref<ObjectAction_Record>]>, const context: script_ref<GetActionsContext>, puppetActions: script_ref<[ref<PuppetAction>]>) -> Void {
  wrappedMethod(actions, context, puppetActions);

  if !Equals(Deref(context).requestType, gamedeviceRequestType.Remote) {
    return;
  }

  // Only inject onto NPCs that already accept at least one vanilla quickhack
  // (preserves unhackable story NPCs and skips empty GetPingDuration queries).
  if ArraySize(Deref(puppetActions)) == 0 {
    return;
  }

  let game = this.GetGameInstance();
  let instigator = Deref(context).processInitiatorObject;
  let player = instigator as PlayerPuppet;
  if !IsDefined(player) {
    player = GetPlayer(game);
  }
  if !IsDefined(player) {
    return;
  }

  let qhSys = MordeakQuickHackSystem.Get(game);
  if !IsDefined(qhSys) {
    return;
  }

  let playerQHacks = RPGManager.GetPlayerQuickHackListWithQuality(player);
  if ArraySize(playerQHacks) == 0 {
    return;
  }

  let ownerEntity = this.GetOwnerEntity();
  let isQuickHackExposed = this.IsQuickHacksExposed();
  let attitude = ownerEntity.GetAttitudeTowards(player);
  let isPuppetActive = ScriptedPuppet.IsActive(ownerEntity);
  let requesterID = PersistentID.ExtractEntityID(this.GetID());

  let i = 0;
  while i < ArraySize(playerQHacks) {
    let rec = playerQHacks[i].actionRecord;
    if IsDefined(rec)
       && Equals(rec.ObjectActionType().Type(), gamedataObjectActionType.PuppetQuickHack)
       && qhSys.IsAnyMordeakActionName(rec.ActionName())
       && TweakDBInterface.GetBool(rec.GetID() + t".isQuickHack", false) {
      let alreadyPresent = false;
      let j = 0;
      while j < ArraySize(Deref(puppetActions)) {
        let existingRec = Deref(puppetActions)[j].GetObjectActionRecord();
        if IsDefined(existingRec) && Equals(existingRec.ActionName(), rec.ActionName()) {
          alreadyPresent = true;
          break;
        }
        j += 1;
      }

      if !alreadyPresent {
        let puppetAction = this.GetAction(rec);
        if IsDefined(puppetAction) {
          puppetAction.SetExecutor(IsDefined(instigator) ? instigator : player);
          puppetAction.RegisterAsRequester(requesterID);
          puppetAction.SetObjectActionID(rec.GetID());
          puppetAction.SetUp(this);
          if puppetAction.IsQuickHack() {
            if !isQuickHackExposed {
              if NotEquals(attitude, EAIAttitude.AIA_Friendly) {
                puppetAction.SetInactiveWithReason(false, "LocKey#7017");
              } else {
                puppetAction.SetInactiveWithReason(false, "LocKey#27694");
              }
            } else if !isPuppetActive {
              puppetAction.SetInactiveWithReason(false, "LocKey#7018");
            }
            ArrayPush(Deref(puppetActions), puppetAction);
          }
        }
      }
    }
    i += 1;
  }
}

// ==============================================================================
// HARD RAM COST FLOOR HOOK
// Guarantees no quickhack or Mordeak deck skill can ever evaluate to a negative
// RAM cost (which would add RAM to the player), and clamps Mordeak quickhacks
// to a minimum of 1 RAM even under heavy perk/cyberware cost reductions.
// ==============================================================================

@wrapMethod(BaseScriptableAction)
public func GetCost() -> Int32 {
  let cost = wrappedMethod();
  if cost < 0 {
    cost = 0;
  }

  let record = this.GetObjectActionRecord();
  if IsDefined(record) {
    let qhSys = MordeakQuickHackSystem.Get(GetGameInstance());
    if IsDefined(qhSys) && qhSys.IsAnyMordeakActionName(record.ActionName()) {
      if cost < 1 {
        return 1;
      }
    }
  }

  return cost;
}

// ==============================================================================
// NATIVE QUICKHACK COMPLETION HOOK
// Intercepts Mordeak_* quickhack actions when uploaded via Cyberpunk's scanner.
// ==============================================================================

@wrapMethod(BaseScriptableAction)
public func CompleteAction(gameInstance: GameInstance) -> Void {
  wrappedMethod(gameInstance);

  let record = this.GetObjectActionRecord();
  if !IsDefined(record) {
    return;
  }

  let actionName = record.ActionName();
  let qhSys = MordeakQuickHackSystem.Get(gameInstance);
  if !IsDefined(qhSys) {
    return;
  }

  if !IsDefined(qhSys.GetQuickHackByActionName(actionName)) {
    return;
  }

  let player = this.GetExecutor() as PlayerPuppet;
  if !IsDefined(player) {
    player = GetPlayer(gameInstance);
  }
  let target = GameInstance.FindEntityByID(gameInstance, this.GetRequesterID()) as NPCPuppet;
  qhSys.HandleNativeQuickHackAction(player, target, actionName);
}

// ==============================================================================
// TAB SCANNER SKILL BAR ICON & LIST FIT HOOKS
// 1. Locks our 160x160 custom quickhack & cyberdeck icons to 72x72 layout size
//    (SetFitToContent(false) + SetSize(72, 72)) so every Mordeak row matches
//    vanilla quickhacks' compact bar height (like Short Circuit) instead of
//    stretching to 160px tall.
// 2. Gently scales the list container only if 10+ rows appear together.
// ==============================================================================

@wrapMethod(QuickhacksListItemController)
protected cb func OnDataChanged(value: ref<IScriptable>) -> Bool {
  let result = wrappedMethod(value);

  let iconWidget = inkImageRef.Get(this.m_icon) as inkImage;
  if !IsDefined(iconWidget) {
    return result;
  }

  let isMordeak = false;
  if IsDefined(this.m_data) && IsDefined(this.m_data.m_action) {
    let rec = this.m_data.m_action.GetObjectActionRecord();
    if IsDefined(rec) && StrBeginsWith(NameToString(rec.ActionName()), "Mordeak_") {
      isMordeak = true;
    }
  }

  iconWidget.SetRenderTransformPivot(new Vector2(0.5, 0.5));
  iconWidget.SetScale(new Vector2(1.0, 1.0));
  if isMordeak {
    iconWidget.SetFitToContent(false);
    iconWidget.SetSize(new Vector2(72.0, 72.0));
  } else {
    iconWidget.SetFitToContent(true);
  }
  return result;
}

@wrapMethod(QuickhacksListGameController)
private final func PopulateData(data: array<ref<QuickhackData>>) -> Void {
  wrappedMethod(data);

  let listWidget = inkWidgetRef.Get(this.m_listWidget);
  if !IsDefined(listWidget) {
    return;
  }

  let count = ArraySize(data);
  let listScale = 1.0;
  if count == 10 {
    listScale = 0.94;
  } else if count >= 11 {
    listScale = 0.88;
  }

  listWidget.SetRenderTransformPivot(new Vector2(0.0, 0.5));
  listWidget.SetScale(new Vector2(listScale, listScale));
}
