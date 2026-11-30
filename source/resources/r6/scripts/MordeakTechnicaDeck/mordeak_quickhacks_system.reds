// Mordeak Technica - Custom Quickhack System
// Handles custom execution payloads and Mordeak Technica cyberware synergies
// (VelvetTouch, NeverLock, RawDog, SmoothSkin) for all 12 custom quickhacks.
// Automatically hooks into native Cyberpunk 2077 quickhack completion via
// @wrapMethod(BaseScriptableAction) CompleteAction.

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

  public static func Get(game: GameInstance) -> ref<MordeakQuickHackSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quickhacks.MordeakQuickHackSystem") as MordeakQuickHackSystem;
  }

  private func OnAttach() -> Void {
    ArrayClear(this.m_quickhacks);
    this.Initialize();
  }

  private func OnDetach() -> Void {
    ArrayClear(this.m_quickhacks);
  }

  private func Initialize() -> Void {
    this.RegisterQuickHack("SkimLedger", n"Mordeak_SkimLedger", n"Mordeak_SkimLedger_T3", n"Mordeak_SkimLedger_T4", n"Mordeak_SkimLedger_T5", 2.0, 15, 45.0);
    this.RegisterQuickHack("DollhouseLoop", n"Mordeak_DollhouseLoop", n"Mordeak_DollhouseLoop_T3", n"Mordeak_DollhouseLoop_T4", n"Mordeak_DollhouseLoop_T5", 3.0, 18, 60.0);
    this.RegisterQuickHack("FrictionBurn", n"Mordeak_FrictionBurn", n"Mordeak_FrictionBurn_T3", n"Mordeak_FrictionBurn_T4", n"Mordeak_FrictionBurn_T5", 4.0, 20, 50.0);
    this.RegisterQuickHack("DeadZonePing", n"Mordeak_DeadZonePing", n"Mordeak_DeadZonePing_T3", n"Mordeak_DeadZonePing_T4", n"Mordeak_DeadZonePing_T5", 2.0, 16, 55.0);
    this.RegisterQuickHack("BadBatch", n"Mordeak_BadBatch", n"Mordeak_BadBatch_T3", n"Mordeak_BadBatch_T4", n"Mordeak_BadBatch_T5", 4.0, 22, 65.0);
    this.RegisterQuickHack("AlibiSpoof", n"Mordeak_AlibiSpoof", n"Mordeak_AlibiSpoof_T3", n"Mordeak_AlibiSpoof_T4", n"Mordeak_AlibiSpoof_T5", 5.0, 25, 90.0);
    this.RegisterQuickHack("BlackoutTab", n"Mordeak_BlackoutTab", n"Mordeak_BlackoutTab_T3", n"Mordeak_BlackoutTab_T4", n"Mordeak_BlackoutTab_T5", 6.0, 25, 120.0);
    this.RegisterQuickHack("ChromeTax", n"Mordeak_ChromeTax", n"Mordeak_ChromeTax_T3", n"Mordeak_ChromeTax_T4", n"Mordeak_ChromeTax_T5", 3.0, 21, 70.0);
    this.RegisterQuickHack("PhantomPulse", n"Mordeak_PhantomPulse", n"Mordeak_PhantomPulse_T3", n"Mordeak_PhantomPulse_T4", n"Mordeak_PhantomPulse_T5", 1.0, 12, 40.0);
    this.RegisterQuickHack("SiphonCharge", n"Mordeak_SiphonCharge", n"Mordeak_SiphonCharge_T3", n"Mordeak_SiphonCharge_T4", n"Mordeak_SiphonCharge_T5", 2.0, 17, 55.0);
    this.RegisterQuickHack("BlackMarketSpoof", n"Mordeak_BlackMarketSpoof", n"Mordeak_BlackMarketSpoof_T3", n"Mordeak_BlackMarketSpoof_T4", n"Mordeak_BlackMarketSpoof_T5", 3.0, 19, 50.0);
    this.RegisterQuickHack("VelvetLocking", n"Mordeak_VelvetLocking", n"Mordeak_VelvetLocking_T3", n"Mordeak_VelvetLocking_T4", n"Mordeak_VelvetLocking_T5", 4.0, 23, 75.0);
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

  // Direct API entry point (checks requirements & consumes RAM; defaults to Tier 3)
  public func ExecuteQuickHack(player: wref<PlayerPuppet>, target: wref<NPCPuppet>, quickhackName: String) -> Bool {
    if !this.CanExecute(player, quickhackName) {
      return false;
    }

    let qh = this.GetQuickHackByName(quickhackName);
    let success = this.ExecuteQuickHackPayload(player, target, quickhackName, 3);
    if success && IsDefined(qh) {
      let settings = MordeakDeckSettings.Get(this.GetGameInstance());
      if !IsDefined(settings) || settings.enforceRequirements {
        this.ModifyStatPool(player, gamedataStatPoolType.Memory, -qh.cost, false);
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
  // 12 CUSTOM QUICKHACK IMPLEMENTATIONS (Scaled by Tier 2 / 3 / 4 / 5)
  // ============================================================================

  // 1. SKIM LEDGER: Silently siphons 25%/35%/45%/55% of target's scaled wealth (+50% with VelvetTouch)
  private func ExecuteSkimLedger(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    let targetWealth = this.EstimateNPCWealth(target);
    let baseRatio = TweakDBInterface.GetFloat(t"MordeakTechnica.QuickHacks.SkimLedger.siphonRatio", 0.35);
    let ratio = baseRatio + (Cast<Float>(tier - 3) * 0.10);
    if ratio < 0.20 {
      ratio = 0.20;
    }
    let siphonAmount = Cast<Int32>(Cast<Float>(targetWealth) * ratio);
    if siphonAmount < 50 {
      siphonAmount = 50;
    }

    if this.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch") {
      let mult = TweakDBInterface.GetFloat(t"MordeakTechnica.QuickHacks.SkimLedger.synergyMultiplier", 1.5);
      siphonAmount = Cast<Int32>(Cast<Float>(siphonAmount) * mult);
    }

    this.GivePlayerMoney(player, siphonAmount);
    this.m_lastSkimmedTargetID = target.GetEntityID();
    NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
    return true;
  }

  // 2. DOLLHOUSE LOOP: Memory Wipe + Blind + Cripple Movement (T4+: +Weapon Glitch; NeverLock: 10s-25s cloak)
  private func ExecuteDollhouseLoop(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.MemoryWipe");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    }
    NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);

    if this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock") {
      let dur = 10.0 + (Cast<Float>(tier - 2) * 5.0);
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.35));
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Cool, gameStatModifierType.Additive, 3.0 + Cast<Float>(tier - 2)));
      this.ApplyTimedStatModifiers(player, mods, dur);
    }
    return true;
  }

  // 3. FRICTION BURN: Thermal + Chemical DoT + Weapon Glitch (T4+: +Overload; RawDog: 6s-12s elemental immunity)
  private func ExecuteFrictionBurn(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Overheat");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Poisoned");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Overload");
    }

    if this.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog") {
      let dur = 6.0 + (Cast<Float>(tier - 2) * 2.0);
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.ThermalResistance, gameStatModifierType.Additive, 100.0));
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.ChemicalResistance, gameStatModifierType.Additive, 100.0));
      this.ApplyTimedStatModifiers(player, mods, dur);
    }
    return true;
  }

  // 4. DEAD-ZONE PING: Pings NPCs & devices (24m/30m/38m/48m, 1.5x with NeverLock) + camera cloak (8s-16s)
  private func ExecuteDeadZonePing(player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    let range = 24.0 + (Cast<Float>(tier - 2) * 8.0);
    if this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock") {
      let mult = TweakDBInterface.GetFloat(t"MordeakTechnica.QuickHacks.DeadZonePing.synergyRadiusMultiplier", 1.5);
      range = range * mult;
    }

    let maxTargets = 16 + ((tier - 2) * 4);
    let npcs = this.GetNearbyNPCs(player, range, maxTargets);
    let i = 0;
    while i < ArraySize(npcs) {
      StatusEffectHelper.ApplyStatusEffect(npcs[i], t"BaseStatusEffect.Ping");
      i += 1;
    }

    let devices = this.GetNearbyDevices(player, range, maxTargets);
    let j = 0;
    while j < ArraySize(devices) {
      StatusEffectHelper.ApplyStatusEffect(devices[j], t"BaseStatusEffect.Ping");
      j += 1;
    }

    let cloakDur = 8.0 + (Cast<Float>(tier - 2) * 2.5);
    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.15));
    this.ApplyTimedStatModifiers(player, mods, cloakDur);
    return true;
  }

  // 5. BAD BATCH: Spreads Blind + Weapon Glitch + Contagion (5m/6.5m/8m/10m, 4/6/8/10 targets)
  private func ExecuteBadBatch(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    let radius = 5.0 + (Cast<Float>(tier - 2) * 1.6);
    let maxTargets = 4 + ((tier - 2) * 2);
    let origin = target.GetWorldPosition();

    // Always hit primary target
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Contagion");

    let affectedCount = 1;
    let candidates = this.GetNearbyNPCs(player, 40.0, 24);
    let i = 0;
    while i < ArraySize(candidates) && affectedCount < maxTargets {
      let enemy = candidates[i];
      if enemy.GetEntityID() != target.GetEntityID() && Vector4.Distance(enemy.GetWorldPosition(), origin) <= radius {
        StatusEffectHelper.ApplyStatusEffect(enemy, t"BaseStatusEffect.Blind");
        StatusEffectHelper.ApplyStatusEffect(enemy, t"BaseStatusEffect.WeaponMalfunction");
        StatusEffectHelper.ApplyStatusEffect(enemy, t"BaseStatusEffect.Contagion");
        affectedCount += 1;
      }
      i += 1;
    }

    if this.PlayerHasCyberware(player, "SmoothSkin", n"mordeak_cw_smoothskin")
      || this.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, 1.25));
      this.ApplyTimedStatModifiers(player, mods, 6.0 + (Cast<Float>(tier - 2) * 2.0));
      this.ModifyStatPool(player, gamedataStatPoolType.Stamina, Cast<Float>(affectedCount) * 15.0, true);
    }
    return true;
  }

  // 6. ALIBI SPOOF: Halts active netrunner trace + resets enemies in 30m/40m/50m/65m
  private func ExecuteAlibiSpoof(player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.Revealed");

    let hasNeverLock = this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock");
    let radius = 30.0 + (Cast<Float>(tier - 2) * 11.5);
    let nearby = this.GetNearbyNPCs(player, radius, 16 + ((tier - 2) * 4));
    let i = 0;
    while i < ArraySize(nearby) {
      if !nearby[i].IsBoss() {
        StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.MemoryWipe");
        NPCPuppet.ChangeHighLevelState(nearby[i], gamedataNPCHighLevelState.Relaxed);
      }
      if hasNeverLock {
        StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.Ping");
      }
      i += 1;
    }

    let mods: array<ref<gameStatModifierData>>;
    ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.20));
    this.ApplyTimedStatModifiers(player, mods, 8.0 + (Cast<Float>(tier - 2) * 2.5));
    return true;
  }

  // 7. BLACKOUT TAB: Non-lethal memory-wiped knockout (T5: also clears active trace; VelvetTouch: 10s-25s cloak)
  private func ExecuteBlackoutTab(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) || target.IsBoss() {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.MemoryWipe");
    NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Unconscious");

    if tier >= 5 {
      StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.Revealed");
    }

    if this.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.35));
      this.ApplyTimedStatModifiers(player, mods, 10.0 + (Cast<Float>(tier - 2) * 5.0));
    }
    return true;
  }

  // 8. CHROME TAX: Disables enemy cyberware + tiered components (1-4x, doubled on SkimLedger combo + scaled Eddies)
  private func ExecuteChromeTax(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.CyberwareMalfunction");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");

    let isCombo = Equals(target.GetEntityID(), this.m_lastSkimmedTargetID);
    let baseQty = tier - 1;
    if baseQty < 1 {
      baseQty = 1;
    }
    let componentQty = isCombo ? baseQty * 2 : baseQty;

    let matID = t"Items.UncommonMaterial1";
    if tier == 3 {
      matID = t"Items.RareMaterial1";
    } else if tier == 4 {
      matID = t"Items.EpicMaterial1";
    } else if tier >= 5 {
      matID = t"Items.LegendaryMaterial1";
    }

    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if IsDefined(ts) {
      ts.GiveItem(player, ItemID.FromTDBID(matID), componentQty);
      if isCombo {
        let comboEddies = 200 + ((tier - 2) * 150);
        ts.GiveItem(player, MarketSystem.Money(), comboEddies);
      }
    }
    return true;
  }

  // 9. PHANTOM PULSE: Auditory panic distraction (NeverLock: spreads to 3/5/7/9 enemies in 8m-16m)
  private func ExecutePhantomPulse(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
    NPCPuppet.ChangeHighLevelState(target, gamedataNPCHighLevelState.Relaxed);

    if this.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock") {
      let range = 8.0 + (Cast<Float>(tier - 2) * 2.5);
      let maxTargets = 3 + ((tier - 2) * 2);
      let nearby = this.GetNearbyNPCs(player, range, maxTargets);
      let i = 0;
      while i < ArraySize(nearby) {
        if nearby[i].GetEntityID() != target.GetEntityID() && !nearby[i].IsBoss() {
          StatusEffectHelper.ApplyStatusEffect(nearby[i], t"BaseStatusEffect.Blind");
          NPCPuppet.ChangeHighLevelState(nearby[i], gamedataNPCHighLevelState.Relaxed);
        }
        i += 1;
      }
    }
    return true;
  }

  // 10. SIPHON CHARGE: Drains stamina/weapon, restores 2/3/4/5 RAM & 12%/16%/20%/25% HP (RawDog: melee boost)
  private func ExecuteSiphonCharge(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.WeaponMalfunction");
    this.ModifyStatPool(target, gamedataStatPoolType.Stamina, -25.0 - (Cast<Float>(tier - 2) * 8.0), true);

    let restoreRam = Cast<Float>(tier);
    let restoreHpPct = 12.0 + (Cast<Float>(tier - 2) * 4.5);
    this.ModifyStatPool(player, gamedataStatPoolType.Memory, restoreRam, false);
    this.ModifyStatPool(player, gamedataStatPoolType.Health, restoreHpPct, true);

    if this.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Strength, gameStatModifierType.Additive, 2.0 + Cast<Float>(tier - 1)));
      this.ApplyTimedStatModifiers(player, mods, 8.0 + (Cast<Float>(tier - 2) * 2.0));
    }
    return true;
  }

  // 11. BLACK-MARKET SPOOF: Flags target hostile (Madness; T5: +Overheat; SmoothSkin: 12s-26s stealth)
  private func ExecuteBlackMarketSpoof(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) || target.IsBoss() {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Madness");
    if tier >= 5 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Overheat");
    }

    if this.PlayerHasCyberware(player, "SmoothSkin", n"mordeak_cw_smoothskin") {
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.15));
      this.ApplyTimedStatModifiers(player, mods, 12.0 + (Cast<Float>(tier - 2) * 4.5));
    }
    return true;
  }

  // 12. VELVET LOCKING: Non-lethal motor freeze (T4+: +Cyberware Malfunction; VelvetTouch: blind + 8s-16s cloak)
  private func ExecuteVelvetLocking(target: wref<NPCPuppet>, player: wref<PlayerPuppet>, tier: Int32) -> Bool {
    if !IsDefined(target) || !ScriptedPuppet.IsAlive(target) {
      return false;
    }

    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.LocomotionMalfunction");
    StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.MemoryWipe");
    if tier >= 4 {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.CyberwareMalfunction");
    }

    if this.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch") {
      StatusEffectHelper.ApplyStatusEffect(target, t"BaseStatusEffect.Blind");
      let mods: array<ref<gameStatModifierData>>;
      ArrayPush(mods, RPGManager.CreateStatModifier(gamedataStatType.Visibility, gameStatModifierType.Multiplier, 0.20));
      this.ApplyTimedStatModifiers(player, mods, 8.0 + (Cast<Float>(tier - 2) * 2.5));
    }
    return true;
  }

  // ============================================================================
  // ENGINE HELPERS
  // ============================================================================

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
      return 400;
    }
    let npcLevel = Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.PowerLevel));
    let baseWealth = 250 + (npcLevel * 20);
    if npc.IsBoss() {
      baseWealth = baseWealth * 2;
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
