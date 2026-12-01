// Mordeak Technica - "Dark Relay" Net Deck Unlock Quest (Level 20)
// Confiscated military/corporate hardware heist triggered automatically at Level 20.
// The Hook: Nix texts V about a NetWatch surveillance van that went dark near the
// Northside Industrial docks, leading to a guarded relay warehouse holding a
// confiscated Mordeak Technica Net Deck prototype and high-tier quickhacks.
// The Objective: Infiltrate the Northside relay warehouse, neutralize the 3-agent
// NetWatch security detail (lethal or non-lethal), and crack their high-level terminal.
// The Payoff: Loot the unlocked main server rack for the Tier 1 Net Deck
// (Items.Mordeak_NetDeck), 3 high-tier Mordeak quickhacks (Chrome Tax, Friction Burn,
// Alibi Spoof), quickhack components, Eddies, and Street Cred XP.

module MordeakTechnica.Quests.NetDeck

import MordeakTechnica.Settings.*
import MordeakTechnica.Phone.*
import MordeakTechnica.Vendors.*

public class MordeakNixStatusReplyDelegate extends MordeakPhoneReplyDelegate {
  private let m_quest: wref<MordeakNetDeckQuest>;

  public static func Create(questSys: ref<MordeakNetDeckQuest>) -> ref<MordeakNixStatusReplyDelegate> {
    let d = new MordeakNixStatusReplyDelegate();
    d.m_quest = questSys;
    return d;
  }

  public func BuildReply(player: wref<PlayerPuppet>) -> String {
    if IsDefined(this.m_quest) {
      return this.m_quest.GetCurrentObjectiveMessage();
    }
    return "";
  }
}

// ==============================================================================
// QUEST PHASE ENUM (Persisted in QuestsSystem fact "mordeak_nd_quest_phase")
// ==============================================================================

public enum MordeakNetQuestPhase {
  Inactive = 0,
  InfiltrateWarehouse = 1,
  CrackTerminal = 2,
  LootServerRack = 3,
  Complete = 4
}

// ==============================================================================
// PERIODIC TICK CALLBACK (Lightweight 3s poll via DelaySystem)
// ==============================================================================

public class MordeakNetQuestTickCallback extends DelayCallback {
  private let m_quest: wref<MordeakNetDeckQuest>;

  public static func Create(questSys: ref<MordeakNetDeckQuest>) -> ref<MordeakNetQuestTickCallback> {
    let callback = new MordeakNetQuestTickCallback();
    callback.m_quest = questSys;
    return callback;
  }

  public func Call() -> Void {
    if IsDefined(this.m_quest) {
      this.m_quest.OnTick();
    }
  }
}

// ==============================================================================
// MAIN NET DECK QUEST SYSTEM ("Dark Relay")
// ==============================================================================

public class MordeakNetDeckQuest extends ScriptableSystem {
  private let m_phase: MordeakNetQuestPhase;
  private let m_tickDelayID: DelayID;
  private let m_isAttached: Bool;

  // World Mappin tracking
  private let m_activeMappinID: NewMappinID;
  private let m_hasMappin: Bool;

  // HackingMinigame blackboard listener (detects high-level terminal breach)
  private let m_hackingBB: wref<IBlackboard>;
  private let m_hackingStateHandle: ref<CallbackHandle>;

  // Spawned NetWatch security detail tracking (Codeware DynamicEntitySystem)
  private let m_squadSpawnRequested: Bool;
  private let m_expectedGuardCount: Int32;
  private let m_leadEntityID: EntityID;
  private let m_guardEntityIDs: array<EntityID>;
  private let m_guardInitialized: array<Bool>;
  private let m_guardNPCs: array<wref<NPCPuppet>>;

  // In-world terminal direct breach progress (2 ticks / ~6s standing at marked terminal)
  private let m_terminalBreachTicks: Int32;

  public static func Get(game: GameInstance) -> ref<MordeakNetDeckQuest> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.NetDeck.MordeakNetDeckQuest") as MordeakNetDeckQuest;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_hasMappin = false;
    this.m_squadSpawnRequested = false;
    this.m_expectedGuardCount = 3;
    this.m_terminalBreachTicks = 0;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
    this.m_phase = MordeakNetQuestPhase.Inactive;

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
    this.CancelTick();
    this.UnregisterHackingListener();
    this.UnregisterActiveMappin();
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      return;
    }

    this.CancelTick();
    this.UnregisterHackingListener();
    this.UnregisterActiveMappin();
    this.m_squadSpawnRequested = false;
    this.m_terminalBreachTicks = 0;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);

    this.LoadPhaseFromFact();
    this.RegisterHackingListener();

    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SetNixReplyDelegate(MordeakNixStatusReplyDelegate.Create(this));
    }

    // Restore active mappin on save load
    if !Equals(this.m_phase, MordeakNetQuestPhase.Inactive) && !Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      this.UpdateActiveMappin();
    }

    if !Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      this.OnTick();
    }
  }

  // ============================================================================
  // PERSISTENCE (QuestsSystem Facts)
  // ============================================================================

  private func LoadPhaseFromFact() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    let saved = quests.GetFact(n"mordeak_nd_quest_phase");
    this.m_phase = IntEnum<MordeakNetQuestPhase>(saved);
  }

  private func SetPhase(newPhase: MordeakNetQuestPhase) -> Void {
    this.m_phase = newPhase;
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_nd_quest_phase", EnumInt(newPhase));
    }
  }

  // ============================================================================
  // LISTENERS (Access Point / Terminal Breach + Codeware DynamicEntitySystem)
  // ============================================================================

  private func RegisterHackingListener() -> Void {
    let bbSys = GameInstance.GetBlackboardSystem(this.GetGameInstance());
    if !IsDefined(bbSys) {
      return;
    }

    this.m_hackingBB = bbSys.Get(GetAllBlackboardDefs().HackingMinigame);
    if IsDefined(this.m_hackingBB) {
      this.m_hackingStateHandle = this.m_hackingBB.RegisterListenerInt(
        GetAllBlackboardDefs().HackingMinigame.State,
        this,
        n"OnHackingMinigameStateChanged"
      );
    }
  }

  private func UnregisterHackingListener() -> Void {
    if IsDefined(this.m_hackingBB) && IsDefined(this.m_hackingStateHandle) {
      this.m_hackingBB.UnregisterListenerInt(GetAllBlackboardDefs().HackingMinigame.State, this.m_hackingStateHandle);
    }
  }

  protected cb func OnHackingMinigameStateChanged(state: Int32) -> Bool {
    if state == EnumInt(HackingMinigameState.Succeeded) {
      this.OnAccessPointBreached();
    }
    return true;
  }

  // ============================================================================
  // TICK LOOP (Level 20 check, NetWatch squad combat, server rack loot)
  // ============================================================================

  private func ScheduleNextTick() -> Void {
    if !this.m_isAttached || Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      return;
    }

    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      this.m_tickDelayID = delaySys.DelayCallback(MordeakNetQuestTickCallback.Create(this), 3.0, false);
    }
  }

  private func CancelTick() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_tickDelayID);
    }
  }

  public func OnTick() -> Void {
    if !this.m_isAttached || Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.enableNetDeckQuest) {
      this.ScheduleNextTick();
      return;
    }

    let player = GetPlayer(game);
    if !IsDefined(player) {
      this.ScheduleNextTick();
      return;
    }

    switch this.m_phase {
      case MordeakNetQuestPhase.Inactive:
        if this.IsJoyQuestComplete() && this.MeetsStartLevelRequirement(player) {
          this.StartQuest();
        }
        break;

      case MordeakNetQuestPhase.InfiltrateWarehouse:
        this.UpdateWarehouseEncounter(player);
        break;

      case MordeakNetQuestPhase.CrackTerminal:
        this.UpdateTerminalCrack(player);
        break;

      case MordeakNetQuestPhase.LootServerRack:
        this.CheckServerRackLooted(player);
        break;

      default:
        break;
    }

    if !Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      this.ScheduleNextTick();
    }
  }

  // ============================================================================
  // STAGE 0: THE HOOK (LEVEL 20 -> NIX SMS ABOUT DARK NETWATCH VAN)
  // ============================================================================

  private func IsJoyQuestComplete() -> Bool {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return false;
    }
    return quests.GetFact(n"mordeak_joy_deck_unlocked") > 0
      || quests.GetFact(n"mordeak_qc_phase") >= 4;
  }

  private func GetRequiredStartLevel() -> Int32 {
    return TweakDBInterface.GetInt(t"MordeakTechnica.Quest.NetDeck.requiredPlayerLevel", 20);
  }

  private func GetPlayerLevel(player: wref<PlayerPuppet>) -> Int32 {
    let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
    if !IsDefined(stats) {
      return 1;
    }
    return Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Level));
  }

  private func MeetsStartLevelRequirement(player: wref<PlayerPuppet>) -> Bool {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && !settings.enforceRequirements {
      return true;
    }
    return this.GetPlayerLevel(player) >= this.GetRequiredStartLevel();
  }

  private func StartQuest() -> Void {
    this.SetPhase(MordeakNetQuestPhase.InfiltrateWarehouse);
    this.UpdateActiveMappin();

    let hookMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_hook",
      "[Nix]: V, got a live hit off a NetWatch surveillance van that just went dark in Northside Industrial. Word is they confiscated a corporate Mordeak Technica Net Deck prototype and stashed it inside their relay warehouse along with high-tier daemons. Hit the Northside relay station, clear the NetWatch detail, and crack their main terminal — the hardware's yours."
    );
    this.SendNixText(hookMsg);
    LogChannel(n"NetDeckQuest", "Dark Relay started at Level 20+ (Nix hook sent).");
  }

  // ============================================================================
  // STAGE 1: INFILTRATE WAREHOUSE & CLEAR NETWATCH AGENTS
  // ============================================================================

  private func UpdateWarehouseEncounter(player: wref<PlayerPuppet>) -> Void {
    let warehousePos = this.GetWarehousePosition();
    let spawnDist = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.NetDeck.spawnDistance", 85.0);
    let dist = Vector4.Distance2D(player.GetWorldPosition(), warehousePos);

    // Spawn 3-agent NetWatch detail when player enters Northside relay perimeter
    if !this.m_squadSpawnRequested && dist <= spawnDist {
      this.SpawnNetWatchSquad(warehousePos);
      return;
    }

    if !this.m_squadSpawnRequested {
      return;
    }

    // If player leaves the area completely and engine streams out guards, reset so they respawn cleanly on return
    if dist > spawnDist + 65.0 {
      let anyDefined = false;
      let k = 0;
      while k < ArraySize(this.m_guardNPCs) {
        if IsDefined(this.m_guardNPCs[k]) {
          anyDefined = true;
        }
        k += 1;
      }
      if !anyDefined {
        this.m_squadSpawnRequested = false;
        ArrayClear(this.m_guardEntityIDs);
        ArrayClear(this.m_guardInitialized);
        ArrayClear(this.m_guardNPCs);
      }
      return;
    }

    // Resolve and initialize each spawned NetWatch agent as soon as it streams in
    let game = this.GetGameInstance();
    let idx = 0;
    while idx < ArraySize(this.m_guardEntityIDs) {
      if idx < ArraySize(this.m_guardInitialized) && !this.m_guardInitialized[idx] && EntityID.IsDefined(this.m_guardEntityIDs[idx]) {
        let spawnedNpc = GameInstance.FindEntityByID(game, this.m_guardEntityIDs[idx]) as NPCPuppet;
        if IsDefined(spawnedNpc) {
          this.m_guardInitialized[idx] = true;
          this.InitializeSpawnedGuard(spawnedNpc, player, Equals(this.m_guardEntityIDs[idx], this.m_leadEntityID));
        }
      }
      idx += 1;
    }

    // Wait until all spawned agents have registered before checking clear condition
    if ArraySize(this.m_guardNPCs) < this.m_expectedGuardCount {
      return;
    }

    // Check if every NetWatch agent is killed or non-lethally defeated
    let allCleared = true;
    let i = 0;
    while i < ArraySize(this.m_guardNPCs) {
      let npc = this.m_guardNPCs[i];
      if IsDefined(npc) && ScriptedPuppet.IsAlive(npc) && !ScriptedPuppet.IsDefeated(npc) {
        allCleared = false;
      }
      i += 1;
    }

    if allCleared {
      this.OnWarehouseCleared();
    }
  }

  private func SpawnNetWatchSquad(center: Vector4) -> Void {
    let dynSys = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dynSys) {
      return;
    }

    this.m_squadSpawnRequested = true;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);

    // 1. NetWatch Field Lead (Elite) at relay core
    this.m_leadEntityID = this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchLead",
      center
    );

    // 2. Flanking NetWatch Security Agent (East)
    this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchAgent",
      new Vector4(center.X + 6.0, center.Y - 4.0, center.Z, 1.0)
    );

    // 3. Flanking NetWatch Security Agent (West)
    this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchAgent",
      new Vector4(center.X - 6.0, center.Y + 4.0, center.Z, 1.0)
    );

    LogChannel(n"NetDeckQuest", "Requested DynamicEntitySystem spawn for 3-agent NetWatch relay detail.");
  }

  private func SpawnSingleGuard(
    dynSys: ref<DynamicEntitySystem>,
    recordID: TweakDBID,
    pos: Vector4
  ) -> EntityID {
    let spec = new DynamicEntitySpec();
    spec.recordID = recordID;
    spec.position = pos;
    spec.orientation = EulerAngles.ToQuat(new EulerAngles(0.0, 0.0, 0.0));
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.tags = [n"MordeakNetDeckGuard"];

    let entityID = dynSys.CreateEntity(spec);
    ArrayPush(this.m_guardEntityIDs, entityID);
    ArrayPush(this.m_guardInitialized, false);
    return entityID;
  }

  private func InitializeSpawnedGuard(npc: wref<NPCPuppet>, player: wref<PlayerPuppet>, isLead: Bool) -> Void {
    ArrayPush(this.m_guardNPCs, npc);

    // Make NetWatch detail hostile to V
    if IsDefined(player) {
      let npcAtt = npc.GetAttitudeAgent();
      let playerAtt = player.GetAttitudeAgent();
      if IsDefined(npcAtt) && IsDefined(playerAtt) {
        npcAtt.SetAttitudeTowards(playerAtt, EAIAttitude.AIA_Hostile);
      }
    }

    // Add bonus quickhack components on the Field Lead
    if isLead {
      let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
      if IsDefined(ts) {
        ts.GiveItem(npc, ItemID.FromTDBID(t"Items.QuickHackEpicMaterial1"), 3);
      }
    }

    LogChannel(n"NetDeckQuest", "NetWatch agent spawned (" + IntToString(ArraySize(this.m_guardNPCs)) + "/" + IntToString(this.m_expectedGuardCount) + ").");
  }

  private func OnWarehouseCleared() -> Void {
    this.m_terminalBreachTicks = 0;
    this.SetPhase(MordeakNetQuestPhase.CrackTerminal);
    this.UpdateActiveMappin();

    let clearedMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_cleared",
      "[Nix]: NetWatch detail's down — nice work, V. Now jack into an Access Point inside the Northside relay perimeter, or step up to their marked relay terminal to crack their high-level ICE and pop the main server rack."
    );
    this.SendNixText(clearedMsg);
    LogChannel(n"NetDeckQuest", "NetWatch detail neutralized — awaiting high-level terminal crack.");
  }

  // ============================================================================
  // STAGE 2: CRACK HIGH-LEVEL TERMINAL (Access Point Breach or Terminal Uplink)
  // ============================================================================

  private func OnAccessPointBreached() -> Void {
    if !Equals(this.m_phase, MordeakNetQuestPhase.CrackTerminal) {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.enableNetDeckQuest) {
      return;
    }

    let player = GetPlayer(game);
    if !IsDefined(player) {
      return;
    }

    let warehousePos = this.GetWarehousePosition();
    let zoneRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.NetDeck.terminalZoneRadius", 180.0);
    let dist = Vector4.Distance2D(player.GetWorldPosition(), warehousePos);

    if dist > zoneRadius {
      this.SendNixText("[Nix]: Wrong subnet, V — that's outside NetWatch's relay grid. Head back to the Northside Industrial relay warehouse and crack their terminal there.");
      return;
    }

    this.OnTerminalCracked();
  }

  // Automatic in-world personal-link breach when standing at the marked relay terminal (~6s)
  private func UpdateTerminalCrack(player: wref<PlayerPuppet>) -> Void {
    let terminalPos = this.GetWarehousePosition();
    let playerPos = player.GetWorldPosition();
    let dist2D = Vector4.Distance2D(playerPos, terminalPos);
    let deltaZ = AbsF(playerPos.Z - terminalPos.Z);

    if dist2D <= 4.5 && deltaZ <= 6.0 {
      this.m_terminalBreachTicks += 1;
      if this.m_terminalBreachTicks == 1 {
        this.ShowQuickFeedback("NetWatch Relay Terminal: Jacking in — cracking high-level ICE (50%)...");
      } else if this.m_terminalBreachTicks >= 2 {
        this.m_terminalBreachTicks = 0;
        this.OnTerminalCracked();
      }
    } else if this.m_terminalBreachTicks > 0 {
      this.m_terminalBreachTicks = 0;
      this.ShowQuickFeedback("NetWatch Relay Terminal: Uplink interrupted — stay by the terminal or breach a nearby Access Point.");
    }
  }

  private func OnTerminalCracked() -> Void {
    this.m_terminalBreachTicks = 0;
    this.SetPhase(MordeakNetQuestPhase.LootServerRack);
    this.UpdateActiveMappin();

    let crackedMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_cracked",
      "[Nix]: ICE shattered — mag-locks on the main server rack are open. Move to the server rack marker to pull the confiscated Tier 1 Net Deck and NetWatch's high-tier quickhack cache before their backup traces the ping."
    );
    this.SendNixText(crackedMsg);
    LogChannel(n"NetDeckQuest", "NetWatch high-level terminal cracked — server rack unlocked for looting.");
  }

  // ============================================================================
  // STAGE 3: THE PAYOFF (LOOT MAIN SERVER RACK -> NET DECK + HIGH-TIER QUICKHACKS)
  // ============================================================================

  private func CheckServerRackLooted(player: wref<PlayerPuppet>) -> Void {
    let rackPos = this.GetServerRackPosition();
    let pickupRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.NetDeck.serverRackPickupRadius", 4.5);
    let playerPos = player.GetWorldPosition();
    let dist2D = Vector4.Distance2D(playerPos, rackPos);
    let deltaZ = AbsF(playerPos.Z - rackPos.Z);

    if dist2D <= pickupRadius && deltaZ <= 6.0 {
      this.CompleteQuest(player);
    }
  }

  private func CompleteQuest(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    this.UnregisterActiveMappin();
    this.SetPhase(MordeakNetQuestPhase.Complete);

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_net_deck_unlocked", 1);
    }

    // Grant confiscated Tier 1 Net Deck + 3 high-tier custom quickhacks + components + Eddies
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      let netDeckID = ItemID.FromTDBID(t"Items.Mordeak_NetDeck");
      if ts.GetItemQuantity(player, netDeckID) <= 0 {
        ts.GiveItem(player, netDeckID, 1);
      }

      // High-tier confiscated quickhacks (Tier 4 Epic Chrome Tax, Tier 4 Epic Friction Burn, Tier 5 Legendary Alibi Spoof)
      this.GrantQuickhackOrComponents(ts, player, t"Items.Mordeak_ChromeTaxProgram_Epic");
      this.GrantQuickhackOrComponents(ts, player, t"Items.Mordeak_FrictionBurnProgram_Epic");
      this.GrantQuickhackOrComponents(ts, player, t"Items.Mordeak_AlibiSpoofProgram_Legendary");

      // Bonus server rack quickhack components
      ts.GiveItem(player, ItemID.FromTDBID(t"Items.QuickHackEpicMaterial1"), 5);
      ts.GiveItem(player, ItemID.FromTDBID(t"Items.QuickHackLegendaryMaterial1"), 3);

      // Eddie payout
      let eddies = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.NetDeck.rewardEddies", 2500);
      if eddies > 0 {
        ts.GiveItem(player, MarketSystem.Money(), eddies);
      }
    }

    // Award Street Cred XP
    let devData = PlayerDevelopmentSystem.GetData(player);
    if IsDefined(devData) {
      let xp = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.NetDeck.rewardStreetCredXP", 200);
      if xp > 0 {
        devData.AddExperience(xp, gamedataProficiencyType.StreetCred, telemetryLevelGainReason.Gameplay);
      }
    }

    // Check quickhack collection milestones
    let vendorSys = MordeakVendorIntegration.Get(game);
    if IsDefined(vendorSys) {
      vendorSys.CheckCollectionMilestones(player);
    }

    let completeMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_complete",
      "[Nix]: Clean pull, V. Confiscated Tier 1 Net Deck and those high-tier quickhacks (Chrome Tax, Friction Burn, Alibi Spoof) are yours — off NetWatch's ledger for good. Upgrade the deck through Tier 5 at any ripperdoc to unlock Total System Control. Stay ghost out there."
    );
    this.SendNixText(completeMsg);
    LogChannel(n"NetDeckQuest", "Dark Relay complete — Tier 1 Net Deck & high-tier quickhacks looted from server rack.");
  }

  private func GrantQuickhackOrComponents(
    ts: ref<TransactionSystem>,
    player: wref<PlayerPuppet>,
    programTDBID: TweakDBID
  ) -> Void {
    let progID = ItemID.FromTDBID(programTDBID);
    if ts.GetItemQuantity(player, progID) <= 0 {
      ts.GiveItem(player, progID, 1);
    } else {
      ts.GiveItem(player, ItemID.FromTDBID(t"Items.QuickHackLegendaryMaterial1"), 2);
    }
  }

  // ============================================================================
  // COORDINATES, MAPPINS & NIX TEXT DISPLAY
  // ============================================================================

  private func GetWarehousePosition() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.NetDeck.warehousePosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-1490.0, 2415.0, 18.0, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func GetServerRackPosition() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.NetDeck.serverRackPosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-1483.0, 2420.0, 18.0, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func UpdateActiveMappin() -> Void {
    switch this.m_phase {
      case MordeakNetQuestPhase.InfiltrateWarehouse:
        this.RegisterMappinAt(this.GetWarehousePosition(), gamedataMappinVariant.ExclamationMarkVariant);
        break;
      case MordeakNetQuestPhase.CrackTerminal:
        this.RegisterMappinAt(this.GetWarehousePosition(), gamedataMappinVariant.DefaultQuestVariant);
        break;
      case MordeakNetQuestPhase.LootServerRack:
        this.RegisterMappinAt(this.GetServerRackPosition(), gamedataMappinVariant.RetrievingVariant);
        break;
      default:
        this.UnregisterActiveMappin();
        break;
    }
  }

  private func RegisterMappinAt(pos: Vector4, variant: gamedataMappinVariant) -> Void {
    this.UnregisterActiveMappin();

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if !IsDefined(mappinSys) {
      return;
    }

    let data: MappinData;
    data.mappinType = t"Mappins.DefaultStaticMappin";
    data.variant = variant;
    data.visibleThroughWalls = true;

    this.m_activeMappinID = mappinSys.RegisterMappin(data, pos);
    this.m_hasMappin = true;
  }

  private func UnregisterActiveMappin() -> Void {
    if !this.m_hasMappin {
      return;
    }

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if IsDefined(mappinSys) {
      mappinSys.UnregisterMappin(this.m_activeMappinID);
    }
    this.m_hasMappin = false;
  }

  private func GetLocalizedOrFallback(key: CName, fallback: String) -> String {
    let loc = GetLocalizedTextByKey(key);
    if NotEquals(loc, "") {
      return loc;
    }
    return fallback;
  }

  private func SendNixText(message: String) -> Void {
    LogChannel(n"NetDeckQuest", message);
    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SendNixSMS(message);
      return;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    this.ShowQuickFeedback(message);
  }

  private func ShowQuickFeedback(message: String) -> Void {
    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 7.0;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }

  // ============================================================================
  // PUBLIC QUERIES & OBJECTIVE RECALL (Used by DVRCF & Nix Phone Replies)
  // ============================================================================

  public func GetCurrentObjectiveMessage() -> String {
    switch this.m_phase {
      case MordeakNetQuestPhase.Inactive:
        if !this.IsJoyQuestComplete() {
          return "[Nix]: Channel quiet, V. Finish your current Mordeak cyberdeck business first — I'll ping you once you're ready for the next run.";
        }
        return "[Nix]: Keep building your rep, V. Reach Level " + IntToString(this.GetRequiredStartLevel()) + " and I'll ping you when a job drops.";
      case MordeakNetQuestPhase.InfiltrateWarehouse:
        return this.GetLocalizedOrFallback(
          n"mordeak_net_sms_hook",
          "[Nix]: Infiltrate the Northside Industrial relay warehouse in Watson and neutralize the 3-agent NetWatch detail holding the site."
        );
      case MordeakNetQuestPhase.CrackTerminal:
        return this.GetLocalizedOrFallback(
          n"mordeak_net_sms_cleared",
          "[Nix]: Breach an Access Point inside the Northside relay perimeter, or step up to the marked relay terminal to crack their high-level ICE and pop the main server rack."
        );
      case MordeakNetQuestPhase.LootServerRack:
        return this.GetLocalizedOrFallback(
          n"mordeak_net_sms_cracked",
          "[Nix]: Move to the unlocked main server rack marker in Northside Industrial to loot the Tier 1 Net Deck and high-tier quickhacks."
        );
      case MordeakNetQuestPhase.Complete:
        return "[Nix]: Dark Relay complete. Confiscated Tier 1 Net Deck and high-tier quickhacks secured.";
      default:
        return "[Nix]: Signal dormant.";
    }
  }

  public func RepeatCurrentObjective() -> Void {
    if Equals(this.m_phase, MordeakNetQuestPhase.Inactive) {
      this.ShowQuickFeedback("No active Net Deck quest objective yet.");
      return;
    }
    this.SendNixText(this.GetCurrentObjectiveMessage());
  }

  public func GetPhase() -> MordeakNetQuestPhase {
    return this.m_phase;
  }

  public func IsQuestComplete() -> Bool {
    return Equals(this.m_phase, MordeakNetQuestPhase.Complete);
  }
}
