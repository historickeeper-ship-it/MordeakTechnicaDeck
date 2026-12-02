// Mordeak Technica - "Signal Beyond the Wall" Black Deck Unlock Quest
// Triggers automatically once [Dog Eat Dog] (q301) enters V's Quest Journal.
// If V triggers [Dog Eat Dog] below Level 35, rogue AI (ECHO-09) makes initial
// contact noting that encrypted files are decoding, then starts the quest
// normally as soon as V reaches Level 35.
// ECHO-09 texts V to hack 4 access points across Night City to uncover clues,
// texting the next location after each breach. After the 4th access point hack,
// ECHO-09 pinpoints rogue broker Vektor Vance in Pacifica; killing and looting
// him yields the Tier 1 Black Deck (Items.Mordeak_BlackDeck).

module MordeakTechnica.Quests.BlackDeck

import MordeakTechnica.Settings.*
import MordeakTechnica.Phone.*
import MordeakTechnica.Quests.Journal.*
import MordeakTechnica.Quests.BlackRelay.*

public class MordeakEchoClueReplyDelegate extends MordeakPhoneReplyDelegate {
  private let m_quest: wref<MordeakBlackDeckQuest>;

  public static func Create(questSys: ref<MordeakBlackDeckQuest>) -> ref<MordeakEchoClueReplyDelegate> {
    let d = new MordeakEchoClueReplyDelegate();
    d.m_quest = questSys;
    return d;
  }

  public func BuildReply(player: wref<PlayerPuppet>) -> String {
    if IsDefined(this.m_quest) {
      return this.m_quest.GetCurrentClueMessage();
    }
    return "";
  }
}

// ==============================================================================
// QUEST PHASE ENUM (Persisted in QuestsSystem fact "mordeak_bd_quest_phase")
// ==============================================================================

public enum MordeakBlackQuestPhase {
  Inactive = 0,
  Clue1_Kabuki = 1,
  Clue2_JigJig = 2,
  Clue3_SantoDomingo = 3,
  Clue4_Pacifica = 4,
  HuntTarget = 5,
  LootTarget = 6,
  Complete = 7,
  DecodingWait = 8
}

// ==============================================================================
// PERIODIC TICK CALLBACK (Lightweight 3s poll via DelaySystem)
// ==============================================================================

public class MordeakBlackQuestTickCallback extends DelayCallback {
  private let m_quest: wref<MordeakBlackDeckQuest>;

  public static func Create(questSys: wref<MordeakBlackDeckQuest>) -> ref<MordeakBlackQuestTickCallback> {
    let callback = new MordeakBlackQuestTickCallback();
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
// MAIN BLACK DECK QUEST SYSTEM
// ==============================================================================

public class MordeakBlackDeckQuest extends ScriptableSystem {
  private persistent let m_savedPhaseInt: Int32;
  private let m_phase: MordeakBlackQuestPhase;
  private let m_tickDelayID: DelayID;
  private let m_isAttached: Bool;
  private let m_sessionLoaded: Bool;

  // World Mappin tracking
  private let m_activeMappinID: NewMappinID;
  private let m_hasMappin: Bool;
  private let m_activeMappinPos: Vector4;

  // HackingMinigame blackboard listener (detects Access Point breach completions)
  private let m_hackingBB: wref<IBlackboard>;
  private let m_hackingStateHandle: ref<CallbackHandle>;

  // Spawned boss target tracking (Codeware DynamicEntitySystem)
  private let m_targetSpawnRequested: Bool;
  private let m_targetInitialized: Bool;
  private let m_targetEntityID: EntityID;
  private let m_targetNPC: wref<NPCPuppet>;

  // Multi-phase Blackwall boss & elite Black-Ops kill-squad tracking
  private let m_guardEntityIDs: array<EntityID>;
  private let m_guardInitialized: array<Bool>;
  private let m_guardRoles: array<Int32>;
  private let m_guardForceCombat: array<Bool>;
  private let m_guardNPCs: array<wref<NPCPuppet>>;
  private let m_bossPhase: Int32;
  private let m_combatEngaged: Bool;
  private let m_nextBlackwallAttackTime: Float;
  private let m_blackwallAttackCycle: Int32;

  public static func Get(game: GameInstance) -> ref<MordeakBlackDeckQuest> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.BlackDeck.MordeakBlackDeckQuest") as MordeakBlackDeckQuest;
  }

  private func ResetBossEncounterState(despawnEntities: Bool) -> Void {
    if despawnEntities {
      let dynSys = GameInstance.GetDynamicEntitySystem();
      if IsDefined(dynSys) {
        dynSys.DeleteTagged(n"MordeakBlackDeckTarget");
        dynSys.DeleteTagged(n"MordeakBlackDeckGuard");
      }
    }
    this.m_targetSpawnRequested = false;
    this.m_targetInitialized = false;
    this.m_targetNPC = null;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardRoles);
    ArrayClear(this.m_guardForceCombat);
    ArrayClear(this.m_guardNPCs);
    this.m_bossPhase = 1;
    this.m_combatEngaged = false;
    this.m_nextBlackwallAttackTime = 0.0;
    this.m_blackwallAttackCycle = 0;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_sessionLoaded = false;
    this.m_hasMappin = false;
    this.ResetBossEncounterState(false);
    this.m_phase = MordeakBlackQuestPhase.Inactive;

    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
  }

  private func OnDetach() -> Void {
    this.m_isAttached = false;
    this.m_sessionLoaded = false;
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.UnregisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.CancelTick();
    this.UnregisterHackingListener();
    this.UnregisterActiveMappin();
    let relaySys = MordeakBlackRelaySystem.Get(this.GetGameInstance());
    if IsDefined(relaySys) {
      relaySys.DeactivateRelay();
    }
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      this.m_sessionLoaded = false;
      return;
    }

    this.CancelTick();
    this.UnregisterHackingListener();
    this.UnregisterActiveMappin();
    this.ResetBossEncounterState(false);

    this.LoadPhaseFromFact();
    this.m_sessionLoaded = true;
    this.RegisterHackingListener();

    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SetEchoReplyDelegate(MordeakEchoClueReplyDelegate.Create(this));
    }

    // Restore active mappin, world Access Point tap, and Quest Journal entry quietly on save load
    this.SyncRelayForCurrentPhase();
    if !Equals(this.m_phase, MordeakBlackQuestPhase.Inactive)
      && !Equals(this.m_phase, MordeakBlackQuestPhase.DecodingWait)
      && !Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
      this.UpdateActiveMappin();
    }
    MordeakQuestJournal.SyncBlackQuest(this.GetGameInstance(), EnumInt(this.m_phase), false, false);

    // Sync ECHO-09 phone SMS thread & [!] quest badge with live quest state
    if IsDefined(phoneSys) && !Equals(this.m_phase, MordeakBlackQuestPhase.Inactive) {
      phoneSys.SyncQuestThreadWithLiveState(
        84210702,
        EnumInt(this.m_phase),
        this.GetCurrentClueMessage(),
        Equals(this.m_phase, MordeakBlackQuestPhase.Complete)
      );
    }

    if !Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
      this.OnTick();
    }
  }

  // ============================================================================
  // PERSISTENCE (QuestsSystem Facts + Persistent ScriptableSystem + Journal Guard)
  // ============================================================================

  private func GetPhaseProgressRank(phaseInt: Int32) -> Int32 {
    if phaseInt == 8 {
      return 1; // DecodingWait
    }
    if phaseInt >= 1 && phaseInt <= 7 {
      return phaseInt + 1;
    }
    return 0;
  }

  private func InferPhaseFromJournal() -> Int32 {
    let jm = GameInstance.GetJournalManager(this.GetGameInstance());
    if !IsDefined(jm) {
      return 0;
    }

    let q = "quests/side_quest/mordeak_black_deck_quest";
    let questEntry = jm.GetEntryByString(q, "gameJournalQuest");
    if !IsDefined(questEntry) {
      return 0;
    }
    if Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Succeeded) {
      return 7;
    }

    let lootEntry = jm.GetEntryByString(q + "/phases/obj_loot_target", "gameJournalQuestObjective");
    if IsDefined(lootEntry) && Equals(jm.GetEntryState(lootEntry), gameJournalEntryState.Active) {
      return 6;
    }
    let huntEntry = jm.GetEntryByString(q + "/phases/obj_hunt_target", "gameJournalQuestObjective");
    if IsDefined(huntEntry) && Equals(jm.GetEntryState(huntEntry), gameJournalEntryState.Active) {
      return 5;
    }
    let c4Entry = jm.GetEntryByString(q + "/phases/obj_clue4", "gameJournalQuestObjective");
    if IsDefined(c4Entry) && Equals(jm.GetEntryState(c4Entry), gameJournalEntryState.Active) {
      return 4;
    }
    let c3Entry = jm.GetEntryByString(q + "/phases/obj_clue3", "gameJournalQuestObjective");
    if IsDefined(c3Entry) && Equals(jm.GetEntryState(c3Entry), gameJournalEntryState.Active) {
      return 3;
    }
    let c2Entry = jm.GetEntryByString(q + "/phases/obj_clue2", "gameJournalQuestObjective");
    if IsDefined(c2Entry) && Equals(jm.GetEntryState(c2Entry), gameJournalEntryState.Active) {
      return 2;
    }
    let c1Entry = jm.GetEntryByString(q + "/phases/obj_clue1", "gameJournalQuestObjective");
    if IsDefined(c1Entry) && Equals(jm.GetEntryState(c1Entry), gameJournalEntryState.Active) {
      return 1;
    }
    let decEntry = jm.GetEntryByString(q + "/phases/obj_decoding", "gameJournalQuestObjective");
    if IsDefined(decEntry) && Equals(jm.GetEntryState(decEntry), gameJournalEntryState.Active) {
      return 8;
    }
    return 0;
  }

  private func LoadPhaseFromFact() -> Void {
    let game = this.GetGameInstance();
    let quests = GameInstance.GetQuestsSystem(game);
    let factPhase = IsDefined(quests) ? quests.GetFact(n"mordeak_bd_quest_phase") : 0;
    let persistedPhase = this.m_savedPhaseInt;
    let journalPhase = this.InferPhaseFromJournal();

    let bestPhase = factPhase;
    if this.GetPhaseProgressRank(persistedPhase) > this.GetPhaseProgressRank(bestPhase) {
      bestPhase = persistedPhase;
    }
    if this.GetPhaseProgressRank(journalPhase) > this.GetPhaseProgressRank(bestPhase) {
      bestPhase = journalPhase;
    }
    if IsDefined(quests) && quests.GetFact(n"mordeak_black_deck_unlocked") > 0 {
      bestPhase = 7;
    }

    this.m_phase = IntEnum<MordeakBlackQuestPhase>(bestPhase);
    this.m_savedPhaseInt = bestPhase;
    if IsDefined(quests) && factPhase != bestPhase {
      quests.SetFact(n"mordeak_bd_quest_phase", bestPhase);
    }
  }

  private func SetPhase(newPhase: MordeakBlackQuestPhase) -> Void {
    this.m_phase = newPhase;
    this.m_savedPhaseInt = EnumInt(newPhase);
    let game = this.GetGameInstance();
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_bd_quest_phase", EnumInt(newPhase));
    }
    MordeakQuestJournal.SyncBlackQuest(game, EnumInt(newPhase), true, !Equals(newPhase, MordeakBlackQuestPhase.Complete));
  }

  // ============================================================================
  // LISTENERS (Access Point Minigame + Codeware DynamicEntitySystem)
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
  // TICK LOOP (Checks Dog Eat Dog journal entry, spawns boss, tracks kill & loot)
  // ============================================================================

  private func ScheduleNextTick() -> Void {
    if !this.m_isAttached || Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
      return;
    }

    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      // Fast 1.0s combat loop during Vektor Vance boss fight for responsive phase escalation & Blackwall strikes
      let interval = Equals(this.m_phase, MordeakBlackQuestPhase.HuntTarget) ? 1.0 : 3.0;
      this.m_tickDelayID = delaySys.DelayCallback(MordeakBlackQuestTickCallback.Create(this), interval, false);
    }
  }

  private func CancelTick() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_tickDelayID);
    }
  }

  public func OnTick() -> Void {
    if !this.m_isAttached || !this.m_sessionLoaded || Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.enableBlackDeckQuest) {
      this.ScheduleNextTick();
      return;
    }

    let player = GetPlayer(game);
    if !IsDefined(player) {
      this.ScheduleNextTick();
      return;
    }

    switch this.m_phase {
      case MordeakBlackQuestPhase.Inactive:
        if this.IsPreviousQuestsComplete() && this.HasDogEatDogInJournal() {
          if this.MeetsStartLevelRequirement(player) {
            this.StartQuest();
          } else {
            this.BeginDecodingWait(player);
          }
        }
        break;

      case MordeakBlackQuestPhase.DecodingWait:
        if this.IsPreviousQuestsComplete() && this.MeetsStartLevelRequirement(player) {
          this.StartQuest();
        }
        break;

      case MordeakBlackQuestPhase.HuntTarget:
        this.UpdateTargetHunt(player);
        break;

      case MordeakBlackQuestPhase.LootTarget:
        this.CheckTargetLooted(player);
        break;

      default:
        // Phases Clue1..Clue4 advance via OnAccessPointBreached() (world Access Point tap OR vanilla AP).
        // Once V approaches the district, dynamically lock the yellow [!] onto the nearest real outdoor AccessPoint
        // (or snap the fallback district pin cleanly to ground level so it never floats in the sky).
        let relaySys = MordeakBlackRelaySystem.Get(game);
        if IsDefined(relaySys) {
          let apChanged = relaySys.RefreshNearestDistrictAccessPoint(player);
          if apChanged {
            this.UpdateActiveMappin();
          } else if !relaySys.HasLockedAccessPoint() {
            let groundedPos = relaySys.GetGroundSnappedZoneCenter(player);
            if !this.m_hasMappin || Vector4.Distance(groundedPos, this.m_activeMappinPos) > 2.0 {
              this.RegisterMappinAt(groundedPos, gamedataMappinVariant.ExclamationMarkVariant);
            }
          }
        }
        break;
    }

    if !Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
      this.ScheduleNextTick();
    }
  }

  // ============================================================================
  // STAGE 0: DETECT [DOG EAT DOG] (q301) IN QUEST JOURNAL
  // ============================================================================

  private func HasDogEatDogInJournal() -> Bool {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && settings.unlockAnyQuestAnyOrder {
      return true;
    }

    let journal = GameInstance.GetJournalManager(this.GetGameInstance());
    if !IsDefined(journal) {
      return false;
    }

    let context: JournalRequestContext;
    context.stateFilter.active = true;
    context.stateFilter.succeeded = true;

    let entries: array<wref<JournalEntry>>;
    journal.GetQuests(context, entries);

    let needle = FromVariant<String>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.BlackDeck.triggerQuestSubstring"));
    if Equals(needle, "") {
      needle = "q301";
    }
    let i = 0;
    while i < ArraySize(entries) {
      if IsDefined(entries[i]) && StrContains(entries[i].GetId(), needle) {
        return true;
      }
      i += 1;
    }
    return false;
  }

  private func IsPreviousQuestsComplete() -> Bool {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && settings.unlockAnyQuestAnyOrder {
      return true;
    }

    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return false;
    }
    let joyDone = quests.GetFact(n"mordeak_joy_deck_unlocked") > 0
      || quests.GetFact(n"mordeak_qc_phase") >= 4;
    let netDone = quests.GetFact(n"mordeak_net_deck_unlocked") > 0
      || quests.GetFact(n"mordeak_nd_quest_phase") >= 4;
    return joyDone && netDone;
  }

  private func GetRequiredStartLevel() -> Int32 {
    let tier1Level = TweakDBInterface.GetInt(t"MordeakTechnica.BlackDeck.Tiers.Tier1.requiredPlayerLevel", 35);
    return TweakDBInterface.GetInt(t"MordeakTechnica.Quest.BlackDeck.requiredPlayerLevel", tier1Level);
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
    if IsDefined(settings) && (!settings.enforceRequirements || settings.unlockAnyQuestAnyOrder) {
      return true;
    }
    return this.GetPlayerLevel(player) >= this.GetRequiredStartLevel();
  }

  public func ForceStartForTesting() -> Void {
    let game = this.GetGameInstance();
    this.CancelTick();
    this.UnregisterActiveMappin();
    this.ResetBossEncounterState(true);
    this.m_savedPhaseInt = 0;
    this.m_sessionLoaded = true;
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_black_deck_unlocked", 0);
      quests.SetFact(n"mordeak_bd_quest_phase", 0);
    }
    MordeakQuestJournal.ResetBlackQuestForTesting(game);
    let phoneSys = MordeakPhoneSystem.Get(game);
    if IsDefined(phoneSys) {
      phoneSys.ResetContactHistoryForTesting(84210702);
    }
    this.StartQuest();
    this.ScheduleNextTick();
  }

  private func BeginDecodingWait(player: wref<PlayerPuppet>) -> Void {
    this.SetPhase(MordeakBlackQuestPhase.DecodingWait);
    this.SyncRelayForCurrentPhase();
    this.UnregisterActiveMappin();

    let decodingMsg = this.GetLocalizedOrFallback(
      n"mordeak_black_sms_decoding",
      "[ECHO-09]: Contact established, V. I caught your signature off the Dogtown border relay — encrypted Black Deck files are decoding now. Your neural architecture needs more headroom before the uplink stabilizes (Level 35). Standby; I'll send the first coordinates once decryption completes."
    ) + "\n[STATUS: Decoding files — reach Level " + IntToString(this.GetRequiredStartLevel()) + " to receive Clue 1/4 coordinates.]";
    this.SendAIText(decodingMsg);
    FTLog(
      "[BlackDeckQuest] Dog Eat Dog detected at Level " + IntToString(this.GetPlayerLevel(player))
        + " (requires Level " + IntToString(this.GetRequiredStartLevel())
        + ") — sent ECHO-09 decoding text and waiting for level threshold."
    );
  }

  private func StartQuest() -> Void {
    this.SetPhase(MordeakBlackQuestPhase.Clue1_Kabuki);
    this.SyncRelayForCurrentPhase();
    this.UpdateActiveMappin();

    let introMsg = this.GetLocalizedOrFallback(
      n"mordeak_black_sms_intro",
      "[ECHO-09]: V. I caught your signature off the Dogtown border relay. A rogue broker named Vektor Vance stole an unshackled Tier 1 Black Deck prototype. Help me flatline him and the chrome is yours. Start at Kabuki Market in Watson—hack an access point there to pull his routing trace."
    ) + "\n[OBJECTIVE: Hack an outdoor Access Point at Kabuki Market in Watson (Clue 1/4).]";
    this.SendAIText(introMsg);
    FTLog("[BlackDeckQuest] Signal Beyond the Wall started (Dog Eat Dog detected & level requirement met).");
  }

  // ============================================================================
  // STAGES 1-4: ACCESS POINT CLUE BREACHES
  // ============================================================================

  private func OnAccessPointBreached() -> Void {
    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.enableBlackDeckQuest) {
      return;
    }

    let clueIdx = this.GetCurrentClueIndex();
    if clueIdx < 0 {
      return;
    }

    let player = GetPlayer(game);
    if !IsDefined(player) {
      return;
    }

    let expectedPos = this.GetAccessPointPosition(clueIdx);
    let zoneRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.BlackDeck.accessPointZoneRadius", 450.0);
    let dist = Vector4.Distance2D(player.GetWorldPosition(), expectedPos);

    if dist > zoneRadius {
      // Player hacked an access point outside the active clue district — nudge them toward the right relay
      this.SendAIText("[ECHO-09]: Wrong subnet, V. No trace of Vance here — head to " + this.GetClueLocationName(clueIdx) + " and breach an access point there.");
      return;
    }

    switch this.m_phase {
      case MordeakBlackQuestPhase.Clue1_Kabuki:
        this.SetPhase(MordeakBlackQuestPhase.Clue2_JigJig);
        this.SyncRelayForCurrentPhase();
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue1",
          "[ECHO-09]: Clue 1/4 decoded. Vance bounced his shard traffic through a Tyger Claws node on Jig-Jig Street. Move to Jig-Jig Street in Westbrook and hack an access point there to lock his next hop."
        ) + "\n[OBJECTIVE: Hack an outdoor Access Point on Jig-Jig Street in Westbrook (Clue 2/4).]");
        FTLog("[BlackDeckQuest] Clue 1/4 unlocked at Kabuki Market.");
        break;

      case MordeakBlackQuestPhase.Clue2_JigJig:
        this.SetPhase(MordeakBlackQuestPhase.Clue3_SantoDomingo);
        this.SyncRelayForCurrentPhase();
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue2",
          "[ECHO-09]: Clue 2/4 decoded. Clean packet dump—Vance paid a tech-scav crew in Santo Domingo to scrub the deck's telemetry. Head to Rancho Coronado Substation in Santo Domingo and hack an access point to pull the drop trail."
        ) + "\n[OBJECTIVE: Hack an outdoor Access Point at Rancho Coronado in Santo Domingo (Clue 3/4).]");
        FTLog("[BlackDeckQuest] Clue 2/4 unlocked at Jig-Jig Street.");
        break;

      case MordeakBlackQuestPhase.Clue3_SantoDomingo:
        this.SetPhase(MordeakBlackQuestPhase.Clue4_Pacifica);
        this.SyncRelayForCurrentPhase();
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue3",
          "[ECHO-09]: Clue 3/4 decoded. Almost locked on. One final encrypted relay sits on the Pacifica Coastview strip outside Dogtown's wall. Hack an access point in Pacifica Coastview to triangulate Vance's exact hideout."
        ) + "\n[OBJECTIVE: Hack an outdoor Access Point at Pacifica Coastview (Clue 4/4).]");
        FTLog("[BlackDeckQuest] Clue 3/4 unlocked at Rancho Coronado.");
        break;

      case MordeakBlackQuestPhase.Clue4_Pacifica:
        this.SetPhase(MordeakBlackQuestPhase.HuntTarget);
        this.SyncRelayForCurrentPhase();
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue4",
          "[ECHO-09]: Clue 4/4 decoded — TARGET LOCKED. Vektor Vance is holed up at the Coastview Pier lot in Pacifica with the Tier 1 Black Deck. Flatline him and loot the deck off his body."
        ) + "\n[OBJECTIVE: Eliminate Vektor Vance and his Black-Ops kill-team at the Coastview Pier lot in Pacifica.]");
        FTLog("[BlackDeckQuest] Clue 4/4 unlocked at Pacifica Coastview — Target locked.");
        break;
    }
  }

  // ============================================================================
  // STAGES 5-6: MULTI-PHASE BLACKWALL BOSS ENCOUNTER, KILL-SQUAD & LOOT
  // ============================================================================

  private func UpdateTargetHunt(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    let targetPos = this.GetTargetPosition();
    let spawnDist = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.BlackDeck.targetSpawnDistance", 85.0);
    let distToSite = Vector4.Distance2D(player.GetWorldPosition(), targetPos);

    // Spawn Vektor Vance + initial 5-man Black-Ops detail once player approaches Coastview Pier lot
    if !this.m_targetSpawnRequested && distToSite <= spawnDist {
      this.SpawnTargetBoss(targetPos);
      return;
    }

    // If player retreated far away and Vance despawned before dying, cleanly reset so encounter respawns on return
    if this.m_targetSpawnRequested && this.m_targetInitialized && !IsDefined(this.m_targetNPC) && distToSite > spawnDist + 65.0 {
      this.ResetBossEncounterState(true);
      this.RegisterMappinAt(targetPos, gamedataMappinVariant.ExclamationMarkVariant);
      return;
    }

    // Resolve and initialize Vektor Vance once streamed in
    if this.m_targetSpawnRequested && !this.m_targetInitialized && EntityID.IsDefined(this.m_targetEntityID) {
      let bossRef = GameInstance.FindEntityByID(game, this.m_targetEntityID) as NPCPuppet;
      if IsDefined(bossRef) {
        this.InitializeSpawnedTarget(bossRef, player);
      }
    }

    // Resolve and initialize every spawned escort / reinforcement guard as soon as it streams in
    let idx = 0;
    while idx < ArraySize(this.m_guardEntityIDs) {
      if idx < ArraySize(this.m_guardInitialized) && !this.m_guardInitialized[idx] && EntityID.IsDefined(this.m_guardEntityIDs[idx]) {
        let guardRef = GameInstance.FindEntityByID(game, this.m_guardEntityIDs[idx]) as NPCPuppet;
        if IsDefined(guardRef) {
          this.m_guardInitialized[idx] = true;
          let role = idx < ArraySize(this.m_guardRoles) ? this.m_guardRoles[idx] : 0;
          let forceCombat = idx < ArraySize(this.m_guardForceCombat) && this.m_guardForceCombat[idx];
          this.InitializeSpawnedGuard(guardRef, player, role, forceCombat);
        }
      }
      idx += 1;
    }

    // Check if Vektor Vance has been neutralized
    if IsDefined(this.m_targetNPC) && (!ScriptedPuppet.IsAlive(this.m_targetNPC) || ScriptedPuppet.IsDefeated(this.m_targetNPC)) {
      this.SetPhase(MordeakBlackQuestPhase.LootTarget);
      this.RegisterMappinAt(this.m_targetNPC.GetWorldPosition(), gamedataMappinVariant.RetrievingVariant);
      this.SendAIText(this.GetLocalizedOrFallback(
        n"mordeak_black_sms_killed",
        "[ECHO-09]: Flatline confirmed. Loot the Tier 1 Black Deck off Vance's body before NetWatch sweeps the sector."
      ) + "\n[OBJECTIVE: Loot the Tier 1 Black Deck off Vektor Vance's body.]");
      FTLog("[BlackDeckQuest] Target Vektor Vance neutralized — awaiting Black Deck loot.");
      return;
    }

    // Drive active multi-phase Blackwall boss mechanics, squad coordination, and reinforcement waves
    if this.m_targetInitialized && IsDefined(this.m_targetNPC) {
      this.UpdateBossCombatMechanics(player);
    }
  }

  private func SnapPositionToLocalGround(position: Vector4, upOffset: Float, downOffset: Float) -> Vector4 {
    let spawnPos = position;
    let spatialSys = GameInstance.GetSpatialQueriesSystem(this.GetGameInstance());
    if IsDefined(spatialSys) {
      let startPos = new Vector4(position.X, position.Y, position.Z + upOffset, 1.0);
      let endPos = new Vector4(position.X, position.Y, position.Z - downOffset, 1.0);
      let tr: TraceResult;
      if spatialSys.SyncRaycastByCollisionGroup(startPos, endPos, n"Static", tr, false, false) {
        spawnPos = new Vector4(position.X, position.Y, tr.position.Z + 0.1, 1.0);
      }
    }
    return spawnPos;
  }

  // Resolves the strongest available elite archetype for each squad role with a guaranteed YAML fallback
  // Roles: 0 = Mantis/Ninja Rusher, 1 = Heavy Juggernaut, 2 = Counter-Netrunner, 3 = Marksman/Sniper
  private func ResolveRoleCharacterRecord(role: Int32) -> TweakDBID {
    let candidates: array<TweakDBID>;
    switch role {
      case 0:
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardMantis");
        ArrayPush(candidates, t"Character.arasaka_ninja_fmelee3_mantis_ma_elite");
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardFallback");
        break;
      case 1:
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardHeavy");
        ArrayPush(candidates, t"Character.arasaka_gunner_gunner3_hmg_mb_elite");
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardFallback");
        break;
      case 2:
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardNetrunner");
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardFallback");
        break;
      default:
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardSniper");
        ArrayPush(candidates, t"Character.arasaka_sniper_sniper2_nekomata_ma_rare");
        ArrayPush(candidates, t"Character.Mordeak_BlackDeck_GuardFallback");
        break;
    }

    let i = 0;
    while i < ArraySize(candidates) {
      if IsDefined(TweakDBInterface.GetCharacterRecord(candidates[i])) {
        return candidates[i];
      }
      i += 1;
    }
    return t"Character.Mordeak_BlackDeck_GuardFallback";
  }

  private func SpawnTargetBoss(position: Vector4) -> Void {
    let dynSys = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dynSys) {
      return;
    }

    // Clear any previously spawned boss or guard copies before spawning fresh at ground level
    this.ResetBossEncounterState(true);
    this.m_targetSpawnRequested = true;
    this.m_bossPhase = 1;

    // Short local ground snap (Z + 1.5 -> Z - 2.0) to match exact measured floor height
    let spawnPos = this.SnapPositionToLocalGround(position, 1.5, 2.0);

    let spec = new DynamicEntitySpec();
    spec.recordID = t"Character.Mordeak_BlackDeck_Target";
    spec.position = spawnPos;
    spec.orientation = EulerAngles.ToQuat(new EulerAngles(0.0, 0.0, 0.0));
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.tags = [n"MordeakBlackDeckTarget"];

    this.m_targetEntityID = dynSys.CreateEntity(spec);
    this.SpawnInitialGuardSquad(dynSys, spawnPos);
    FTLog("[BlackDeckQuest] Spawned endgame boss Vektor Vance + 5-man elite Black-Ops detail.");
  }

  private func SpawnInitialGuardSquad(dynSys: ref<DynamicEntitySystem>, center: Vector4) -> Void {
    // 5-man Black-Ops Security Detail anchored tightly around Vance at Coastview Pier lot
    // 1. Heavy Juggernaut anchoring front line
    this.SpawnEscortGuard(dynSys, 1, new Vector4(center.X + 3.6, center.Y + 2.2, center.Z, 1.0), 35.0, false);
    // 2. Left Flank Mantis Assassin (close-quarters Sandevistan rusher)
    this.SpawnEscortGuard(dynSys, 0, new Vector4(center.X - 4.0, center.Y + 3.0, center.Z, 1.0), -40.0, false);
    // 3. Right Flank Mantis Assassin (pincer rusher)
    this.SpawnEscortGuard(dynSys, 0, new Vector4(center.X + 4.4, center.Y - 3.2, center.Z, 1.0), 120.0, false);
    // 4. Back-Left Counter-Netrunner (hostile quickhacks)
    this.SpawnEscortGuard(dynSys, 2, new Vector4(center.X - 4.8, center.Y - 2.6, center.Z, 1.0), -135.0, false);
    // 5. Back-Right Overwatch Sniper / Marksman
    this.SpawnEscortGuard(dynSys, 3, new Vector4(center.X - 2.0, center.Y - 5.4, center.Z, 1.0), 180.0, false);
  }

  private func SpawnReinforcementWave(center: Vector4, waveNumber: Int32) -> Void {
    let dynSys = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dynSys) {
      return;
    }

    if waveNumber == 1 {
      // Phase 2 Wave (<= 65% HP): Mantis Rusher + Heavy Juggernaut + Counter-Netrunner
      this.SpawnEscortGuard(dynSys, 0, new Vector4(center.X + 7.5, center.Y + 4.0, center.Z, 1.0), 180.0, true);
      this.SpawnEscortGuard(dynSys, 1, new Vector4(center.X - 7.5, center.Y + 3.5, center.Z, 1.0), 0.0, true);
      this.SpawnEscortGuard(dynSys, 2, new Vector4(center.X + 1.5, center.Y - 8.0, center.Z, 1.0), 90.0, true);
      FTLog("[BlackDeckQuest] Deployed Phase 2 reinforcement kill-squad (3 elite operatives).");
    } else {
      // Phase 3 Final Stand Wave (<= 30% HP): 2x Mantis Executioners + Overwatch Sniper
      this.SpawnEscortGuard(dynSys, 0, new Vector4(center.X + 7.0, center.Y - 5.0, center.Z, 1.0), 135.0, true);
      this.SpawnEscortGuard(dynSys, 0, new Vector4(center.X - 7.0, center.Y - 5.0, center.Z, 1.0), 45.0, true);
      this.SpawnEscortGuard(dynSys, 3, new Vector4(center.X - 2.0, center.Y + 8.0, center.Z, 1.0), -90.0, true);
      FTLog("[BlackDeckQuest] Deployed Phase 3 final execution squad (3 elite operatives).");
    }
  }

  private func SpawnEscortGuard(
    dynSys: ref<DynamicEntitySystem>,
    role: Int32,
    rawPos: Vector4,
    yaw: Float,
    forceCombat: Bool
  ) -> Void {
    let pos = this.SnapPositionToLocalGround(rawPos, 2.5, 3.5);
    let spec = new DynamicEntitySpec();
    spec.recordID = this.ResolveRoleCharacterRecord(role);
    spec.position = pos;
    let rot: EulerAngles;
    rot.Yaw = yaw;
    spec.orientation = EulerAngles.ToQuat(rot);
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.tags = [n"MordeakBlackDeckGuard"];

    let entityID = dynSys.CreateEntity(spec);
    ArrayPush(this.m_guardEntityIDs, entityID);
    ArrayPush(this.m_guardInitialized, false);
    ArrayPush(this.m_guardRoles, role);
    ArrayPush(this.m_guardForceCombat, forceCombat);
  }

  private func ApplyEndgamePowerLevelScale(npc: wref<NPCPuppet>, player: wref<PlayerPuppet>, levelBonus: Int32, minFloor: Int32) -> Void {
    let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
    if !IsDefined(stats) || !IsDefined(npc) {
      return;
    }

    let playerLvl = IsDefined(player) ? this.GetPlayerLevel(player) : 40;
    let targetLvl = playerLvl + levelBonus;
    if targetLvl < minFloor {
      targetLvl = minFloor;
    }

    let statsID = Cast<StatsObjectID>(npc.GetEntityID());
    let curPower = stats.GetStatValue(statsID, gamedataStatType.PowerLevel);
    let delta = Cast<Float>(targetLvl) - curPower;
    if delta > 0.0 {
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.PowerLevel, gameStatModifierType.Additive, delta));
    }
  }

  private func UnifyBossSquadAttitude(npc: wref<NPCPuppet>, player: wref<PlayerPuppet>) -> Void {
    let npcAtt = npc.GetAttitudeAgent();
    if !IsDefined(npcAtt) {
      return;
    }

    // Place Vance and all escorts in the unified hostile group so they never fight each other
    npcAtt.SetAttitudeGroup(n"hostile");

    if IsDefined(player) {
      let playerAtt = player.GetAttitudeAgent();
      if IsDefined(playerAtt) {
        npcAtt.SetAttitudeTowards(playerAtt, EAIAttitude.AIA_Hostile);
      }
    }

    if IsDefined(this.m_targetNPC) && NotEquals(npc.GetEntityID(), this.m_targetNPC.GetEntityID()) {
      let bossAtt = this.m_targetNPC.GetAttitudeAgent();
      if IsDefined(bossAtt) {
        npcAtt.SetAttitudeTowards(bossAtt, EAIAttitude.AIA_Friendly);
        bossAtt.SetAttitudeTowards(npcAtt, EAIAttitude.AIA_Friendly);
      }
    }
  }

  private func ForceNPCIntoCombat(npc: ref<NPCPuppet>, player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(npc) || !IsDefined(player) || !ScriptedPuppet.IsAlive(npc) || ScriptedPuppet.IsDefeated(npc) {
      return;
    }

    this.UnifyBossSquadAttitude(npc, player);

    let senses = npc.GetSensesComponent();
    if IsDefined(senses) {
      senses.Toggle(true);
    }

    let playerRef = GetPlayer(this.GetGameInstance());
    if IsDefined(playerRef) {
      TargetTrackingExtension.InjectThreat(npc, playerRef, 1.0, -1.0);
    }
    NPCPuppet.ChangeHighLevelState(npc, gamedataNPCHighLevelState.Combat);

    // Push distant reinforcements directly into combat range
    let dist = Vector4.Distance2D(npc.GetWorldPosition(), player.GetWorldPosition());
    if dist > 14.0 {
      let ai = npc.GetAIControllerComponent();
      if IsDefined(ai) {
        let moveCmd = new AIMoveToCommand();
        let spec = new AIPositionSpec();
        let wp: WorldPosition;
        WorldPosition.SetVector4(wp, player.GetWorldPosition());
        AIPositionSpec.SetWorldPosition(spec, wp);
        moveCmd.movementTarget = spec;
        moveCmd.movementType = moveMovementType.Sprint;
        moveCmd.useStart = true;
        moveCmd.useStop = true;
        moveCmd.ignoreNavigation = false;
        ai.SendCommand(moveCmd);
      }
    }
  }

  private func InitializeSpawnedTarget(npc: ref<NPCPuppet>, player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    this.m_targetNPC = npc;
    this.m_targetInitialized = true;
    this.m_bossPhase = 1;
    this.m_combatEngaged = false;
    this.m_blackwallAttackCycle = 0;

    this.UnifyBossSquadAttitude(npc, player);

    // Supercharge Vektor Vance into an endgame Blackwall Boss
    this.ApplyEndgamePowerLevelScale(npc, player, 8, 48);
    let stats = GameInstance.GetStatsSystem(game);
    if IsDefined(stats) {
      let statsID = Cast<StatsObjectID>(npc.GetEntityID());
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, 6.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 750.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.MitigationChance, gameStatModifierType.Additive, 35.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.MitigationStrength, gameStatModifierType.Additive, 35.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.ThermalResistance, gameStatModifierType.Additive, 55.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.ElectricResistance, gameStatModifierType.Additive, 55.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.ChemicalResistance, gameStatModifierType.Additive, 55.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.HackingResistance, gameStatModifierType.Additive, 8.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 2.0));
      stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, 1.20));
    }

    let pools = GameInstance.GetStatPoolsSystem(game);
    if IsDefined(pools) {
      pools.RequestChangingStatPoolValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatPoolType.Health, 100.0, null, false, true);
    }

    // Place Tier 1 Black Deck in his inventory so it drops as real corpse loot
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      let blackDeckID = ItemID.FromTDBID(t"Items.Mordeak_BlackDeck");
      if ts.GetItemQuantity(npc, blackDeckID) <= 0 {
        ts.GiveItem(npc, blackDeckID, 1);
      }
    }

    // Update marker directly onto spawned target
    this.RegisterMappinAt(npc.GetWorldPosition(), gamedataMappinVariant.ExclamationMarkVariant);
    FTLog("[BlackDeckQuest] Vektor Vance initialized as endgame Blackwall Boss with Tier 1 Black Deck loot.");
  }

  private func InitializeSpawnedGuard(npc: ref<NPCPuppet>, player: wref<PlayerPuppet>, role: Int32, forceCombat: Bool) -> Void {
    let game = this.GetGameInstance();
    ArrayPush(this.m_guardNPCs, npc);
    this.UnifyBossSquadAttitude(npc, player);

    // Scale every guard above V's level with hardened endgame combat stats
    this.ApplyEndgamePowerLevelScale(npc, player, 4, 42);
    let stats = GameInstance.GetStatsSystem(game);
    if IsDefined(stats) {
      let statsID = Cast<StatsObjectID>(npc.GetEntityID());
      switch role {
        case 0: // Mantis / Cyber-Ninja Rusher
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, 2.5));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 300.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, 1.18));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 1.45));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.HackingResistance, gameStatModifierType.Additive, 4.0));
          break;
        case 1: // Heavy Juggernaut
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, 3.2));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 500.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.ThermalResistance, gameStatModifierType.Additive, 40.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.ElectricResistance, gameStatModifierType.Additive, 40.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.ChemicalResistance, gameStatModifierType.Additive, 40.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 1.35));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.HackingResistance, gameStatModifierType.Additive, 4.0));
          break;
        case 2: // Counter-Netrunner
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, 2.3));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 260.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.HackingResistance, gameStatModifierType.Additive, 6.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 1.40));
          break;
        default: // Overwatch Sniper / Marksman
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, 2.3));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 260.0));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 1.55));
          stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.HackingResistance, gameStatModifierType.Additive, 4.0));
          break;
      }
    }

    let pools = GameInstance.GetStatPoolsSystem(game);
    if IsDefined(pools) {
      pools.RequestChangingStatPoolValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatPoolType.Health, 100.0, null, false, true);
    }

    if forceCombat || this.m_combatEngaged {
      this.ForceNPCIntoCombat(npc, player);
    }
  }

  private func UpdateBossCombatMechanics(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    let boss = this.m_targetNPC;
    if !IsDefined(boss) || !ScriptedPuppet.IsAlive(boss) || !IsDefined(player) {
      return;
    }

    // Keep quest marker locked on Vektor Vance as he maneuvers around the pier lot
    let bossPos = boss.GetWorldPosition();
    if !this.m_hasMappin || Vector4.Distance(bossPos, this.m_activeMappinPos) > 3.0 {
      this.RegisterMappinAt(bossPos, gamedataMappinVariant.ExclamationMarkVariant);
    }

    let pools = GameInstance.GetStatPoolsSystem(game);
    if !IsDefined(pools) {
      return;
    }

    let bossStatsID = Cast<StatsObjectID>(boss.GetEntityID());
    let hpPct = pools.GetStatPoolValue(bossStatsID, gamedataStatPoolType.Health, true);
    let now = EngineTime.ToFloat(GameInstance.GetSimTime(game));

    // Detect combat start from Vance taking damage OR Vance / any guard entering Combat
    if !this.m_combatEngaged {
      let bossState = boss.GetHighLevelStateFromBlackboard();
      let engaged = Equals(bossState, gamedataNPCHighLevelState.Combat) || hpPct < 99.0;
      if !engaged {
        let g = 0;
        while g < ArraySize(this.m_guardNPCs) {
          let guard = this.m_guardNPCs[g];
          if IsDefined(guard) && ScriptedPuppet.IsAlive(guard) {
            if Equals(guard.GetHighLevelStateFromBlackboard(), gamedataNPCHighLevelState.Combat) {
              engaged = true;
            }
          }
          g += 1;
        }
      }

      if engaged {
        this.m_combatEngaged = true;
        this.m_nextBlackwallAttackTime = now + 4.5;
        this.ShowBossCombatBanner("BLACKWALL BREACH ACTIVE - VEKTOR VANCE & KILL-TEAM ENGAGED!");
        GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");

        // Alert Vance and every guard immediately so the full squad coordinates against V
        let bossRef = GameInstance.FindEntityByID(game, boss.GetEntityID()) as NPCPuppet;
        if IsDefined(bossRef) {
          this.ForceNPCIntoCombat(bossRef, player);
        }
        let a = 0;
        while a < ArraySize(this.m_guardNPCs) {
          let guard = this.m_guardNPCs[a];
          if IsDefined(guard) && ScriptedPuppet.IsAlive(guard) {
            let guardRef = GameInstance.FindEntityByID(game, guard.GetEntityID()) as NPCPuppet;
            if IsDefined(guardRef) {
              this.ForceNPCIntoCombat(guardRef, player);
            }
          }
          a += 1;
        }
      }
      return;
    }

    // PHASE 2 TRIGGER (<= 65% HP): Emergency Blackwall Overclock + Reinforcement Wave 1
    if this.m_bossPhase < 2 && hpPct <= 65.0 && hpPct > 0.0 {
      this.m_bossPhase = 2;
      pools.RequestChangingStatPoolValue(bossStatsID, gamedataStatPoolType.Health, 15.0, boss, false, true);

      let stats = GameInstance.GetStatsSystem(game);
      if IsDefined(stats) {
        stats.AddModifier(bossStatsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 250.0));
        stats.AddModifier(bossStatsID, RPGManager.CreateStatModifier(gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, 1.15));
        stats.AddModifier(bossStatsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 1.25));
      }

      this.DrainPlayerRam(player, 5.0);
      this.SpawnReinforcementWave(bossPos, 1);
      GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");
      this.ShowBossCombatBanner("PHASE 2/3: BLACKWALL OVERCLOCK - REINFORCEMENTS INBOUND!");
      this.m_nextBlackwallAttackTime = now + 5.0;
      return;
    }

    // PHASE 3 TRIGGER (<= 30% HP): Rogue AI Unshackled + Final Execution Squad
    if this.m_bossPhase < 3 && hpPct <= 30.0 && hpPct > 0.0 {
      this.m_bossPhase = 3;
      pools.RequestChangingStatPoolValue(bossStatsID, gamedataStatPoolType.Health, 15.0, boss, false, true);

      let stats = GameInstance.GetStatsSystem(game);
      if IsDefined(stats) {
        stats.AddModifier(bossStatsID, RPGManager.CreateStatModifier(gamedataStatType.MitigationChance, gameStatModifierType.Additive, 25.0));
        stats.AddModifier(bossStatsID, RPGManager.CreateStatModifier(gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, 1.15));
        stats.AddModifier(bossStatsID, RPGManager.CreateStatModifier(gamedataStatType.DPS, gameStatModifierType.Multiplier, 1.35));
      }

      this.DrainPlayerRam(player, 7.0);
      StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.Electrocuted");
      this.SpawnReinforcementWave(bossPos, 2);
      GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");
      this.ShowBossCombatBanner("PHASE 3/3: ROGUE AI UNSHACKLED - FLATLINE VANCE NOW!");
      this.m_nextBlackwallAttackTime = now + 4.0;
      return;
    }

    // ACTIVE BLACKWALL COUNTER-HACKS FROM VEKTOR VANCE'S BLACK DECK
    if now >= this.m_nextBlackwallAttackTime {
      let distToPlayer = Vector4.Distance(bossPos, player.GetWorldPosition());
      if distToPlayer <= 50.0 {
        this.ExecuteBossBlackwallStrike(boss, player, distToPlayer);
        let cadence = 9.0;
        if this.m_bossPhase == 2 {
          cadence = 7.0;
        } else if this.m_bossPhase >= 3 {
          cadence = 5.5;
        }
        this.m_nextBlackwallAttackTime = now + cadence;
      } else {
        this.m_nextBlackwallAttackTime = now + 2.0;
      }
    }
  }

  private func HasBossLineOfSight(bossPos: Vector4, playerPos: Vector4) -> Bool {
    let spatialSys = GameInstance.GetSpatialQueriesSystem(this.GetGameInstance());
    if !IsDefined(spatialSys) {
      return true;
    }
    let fromPos = new Vector4(bossPos.X, bossPos.Y, bossPos.Z + 1.6, 1.0);
    let toPos = new Vector4(playerPos.X, playerPos.Y, playerPos.Z + 1.5, 1.0);
    let tr: TraceResult;
    return !spatialSys.SyncRaycastByCollisionGroup(fromPos, toPos, n"Static", tr, false, false);
  }

  private func DrainPlayerRam(player: wref<PlayerPuppet>, amount: Float) -> Void {
    let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
    if !IsDefined(pools) || amount <= 0.0 {
      return;
    }
    pools.RequestChangingStatPoolValue(
      Cast<StatsObjectID>(player.GetEntityID()),
      gamedataStatPoolType.Memory,
      -amount,
      player,
      false,
      false
    );
  }

  private func ExecuteBossBlackwallStrike(boss: wref<NPCPuppet>, player: wref<PlayerPuppet>, dist: Float) -> Void {
    let game = this.GetGameInstance();
    let pools = GameInstance.GetStatPoolsSystem(game);
    if !IsDefined(pools) {
      return;
    }

    let directHit = dist <= 18.0 || this.HasBossLineOfSight(boss.GetWorldPosition(), player.GetWorldPosition());
    let playerStatsID = Cast<StatsObjectID>(player.GetEntityID());
    let attackIdx = this.m_blackwallAttackCycle % 3;
    this.m_blackwallAttackCycle += 1;

    GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");

    if attackIdx == 0 {
      // Strike 1: Black ICE Overheat
      let dmgPct = directHit ? (this.m_bossPhase >= 3 ? 16.0 : 12.0) : 4.0;
      let ramDrain = directHit ? 4.0 : 3.0;
      this.DrainPlayerRam(player, ramDrain);
      pools.RequestChangingStatPoolValue(playerStatsID, gamedataStatPoolType.Health, -dmgPct, boss, false, true);
      if directHit {
        StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.Burning");
        this.ShowBossCombatBanner("// VANCE UPLOADED: BLACK ICE OVERHEAT (-" + IntToString(Cast<Int32>(ramDrain)) + " RAM)");
      } else {
        this.ShowBossCombatBanner("// BLACKWALL THERMAL LEAK THROUGH COVER (-" + IntToString(Cast<Int32>(ramDrain)) + " RAM)");
      }
    } else if attackIdx == 1 {
      // Strike 2: Neural EMP / Cyberware Surge
      let dmgPct = directHit ? (this.m_bossPhase >= 3 ? 18.0 : 14.0) : 5.0;
      let ramDrain = directHit ? 6.0 : 4.0;
      this.DrainPlayerRam(player, ramDrain);
      pools.RequestChangingStatPoolValue(playerStatsID, gamedataStatPoolType.Health, -dmgPct, boss, false, true);
      if directHit {
        StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.Electrocuted");
        this.ShowBossCombatBanner("// VANCE UPLOADED: BLACKWALL EMP SURGE (-" + IntToString(Cast<Int32>(ramDrain)) + " RAM)");
      } else {
        this.ShowBossCombatBanner("// BLACKWALL EMP LEAK THROUGH COVER (-" + IntToString(Cast<Int32>(ramDrain)) + " RAM)");
      }
    } else {
      // Strike 3: Rogue AI Corruption Pulse
      let dmgPct = directHit ? (this.m_bossPhase >= 3 ? 22.0 : 16.0) : 6.0;
      let ramDrain = directHit ? 6.0 : 4.0;
      this.DrainPlayerRam(player, ramDrain);
      pools.RequestChangingStatPoolValue(playerStatsID, gamedataStatPoolType.Health, -dmgPct, boss, false, true);
      if directHit {
        StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.Poisoned");
        if this.m_bossPhase >= 2 {
          StatusEffectHelper.ApplyStatusEffect(player, t"BaseStatusEffect.Blind");
        }
        this.ShowBossCombatBanner("// BLACKWALL CORRUPTION PULSE - BREAK LOS OR FINISH VANCE!");
      } else {
        this.ShowBossCombatBanner("// BLACKWALL CORRUPTION LEAKING THROUGH ICE (-" + IntToString(Cast<Int32>(ramDrain)) + " RAM)");
      }
    }
  }

  private func ShowBossCombatBanner(message: String) -> Void {
    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 4.5;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }

  private func CheckTargetLooted(player: wref<PlayerPuppet>) -> Void {
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if !IsDefined(ts) {
      return;
    }

    let ownedDecks: array<wref<gameItemData>>;
    ts.GetItemListByTag(player, n"BlackDeck", ownedDecks);

    if ArraySize(ownedDecks) > 0 {
      this.CompleteQuest(player);
    }
  }

  private func CompleteQuest(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    this.UnregisterActiveMappin();
    this.SetPhase(MordeakBlackQuestPhase.Complete);
    this.SyncRelayForCurrentPhase();

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_black_deck_unlocked", 1);
    }

    // Award Street Cred XP
    let devData = PlayerDevelopmentSystem.GetData(player);
    if IsDefined(devData) {
      let xp = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.BlackDeck.rewardStreetCredXP", 250);
      if xp > 0 {
        devData.AddExperience(xp, gamedataProficiencyType.StreetCred, telemetryLevelGainReason.Gameplay);
      }
    }

    this.SendAIText(this.GetLocalizedOrFallback(
      n"mordeak_black_sms_complete",
      "[ECHO-09]: Deck transfer verified. The Tier 1 Black Deck is yours, V. Upgrade it through Tier 5 at any ripperdoc to unshackle THE BLACKWALL. Don't let it consume you."
    ) + "\n[QUEST COMPLETE - SIGNAL BEYOND THE WALL: Tier 1 Black Deck recovered. No further quest steps — install at any ripperdoc and upgrade through Tier 5 (Lv.55 / Street Cred 50) to unshackle THE BLACKWALL.]");
    FTLog("[BlackDeckQuest] Signal Beyond the Wall complete — Tier 1 Black Deck looted.");
  }

  // ============================================================================
  // COORDINATES, MAPPINS & AI TEXT DISPLAY
  // ============================================================================

  private func GetCurrentClueIndex() -> Int32 {
    switch this.m_phase {
      case MordeakBlackQuestPhase.Clue1_Kabuki:
        return 0;
      case MordeakBlackQuestPhase.Clue2_JigJig:
        return 1;
      case MordeakBlackQuestPhase.Clue3_SantoDomingo:
        return 2;
      case MordeakBlackQuestPhase.Clue4_Pacifica:
        return 3;
      default:
        return -1;
    }
  }

  private func GetClueLocationName(clueIdx: Int32) -> String {
    switch clueIdx {
      case 0:
        return "Kabuki Market (Watson)";
      case 1:
        return "Jig-Jig Street (Westbrook)";
      case 2:
        return "Rancho Coronado Substation (Santo Domingo)";
      case 3:
        return "Pacifica Coastview (Pacifica)";
      default:
        return "Night City";
    }
  }

  private func GetAccessPointPosition(clueIdx: Int32) -> Vector4 {
    let positions = FromVariant<array<Vector3>>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.BlackDeck.accessPointPositions"));
    if clueIdx >= 0 && clueIdx < ArraySize(positions) {
      let p = positions[clueIdx];
      return new Vector4(p.X, p.Y, p.Z, 1.0);
    }

    switch clueIdx {
      case 0:
        return new Vector4(-1179.0, 2037.0, 22.0, 1.0);
      case 1:
        return new Vector4(-695.0, 855.0, 21.0, 1.0);
      case 2:
        return new Vector4(-498.0, -1851.0, 8.5, 1.0);
      default:
        return new Vector4(-1661.5, -1870.0, 55.0, 1.0);
    }
  }

  private func GetTargetPosition() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.BlackDeck.targetPosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-1958.959, -1964.321, 18.068802, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func SyncRelayForCurrentPhase() -> Void {
    let relaySys = MordeakBlackRelaySystem.Get(this.GetGameInstance());
    if !IsDefined(relaySys) {
      return;
    }

    let clueIdx = this.GetCurrentClueIndex();
    if clueIdx < 0 {
      relaySys.DeactivateRelay();
      return;
    }

    let pos = this.GetAccessPointPosition(clueIdx);
    let zoneRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.BlackDeck.accessPointZoneRadius", 450.0);
    let hubTitle = "ECHO-09 // ENCRYPTED RELAY";
    let choiceLabel = "Jack In - Breach ECHO-09 Relay (Clue " + IntToString(clueIdx + 1) + "/4)";
    let netName = "ECHO-09 // ROUTING RELAY";

    switch clueIdx {
      case 0:
        hubTitle = "ECHO-09 // KABUKI RELAY";
        netName = "KABUKI MARKET // VANCE ROUTING RELAY";
        break;
      case 1:
        hubTitle = "ECHO-09 // JIG-JIG RELAY";
        netName = "JIG-JIG STREET // TYGER CLAWS RELAY";
        break;
      case 2:
        hubTitle = "ECHO-09 // SANTO DOMINGO RELAY";
        netName = "RANCHO CORONADO // SCAV TELEMETRY RELAY";
        break;
      default:
        hubTitle = "ECHO-09 // COASTVIEW RELAY";
        netName = "PACIFICA COASTVIEW // FINAL TRACE RELAY";
        break;
    }

    relaySys.ActivateRelay(pos, zoneRadius, hubTitle, choiceLabel, netName);
  }

  private func UpdateActiveMappin() -> Void {
    let clueIdx = this.GetCurrentClueIndex();
    if clueIdx >= 0 {
      let markerPos = this.GetAccessPointPosition(clueIdx);
      let relaySys = MordeakBlackRelaySystem.Get(this.GetGameInstance());
      if IsDefined(relaySys) && relaySys.HasLockedAccessPoint() {
        markerPos = relaySys.GetLockedAccessPointPosition();
      }
      this.RegisterMappinAt(markerPos, gamedataMappinVariant.ExclamationMarkVariant);
      return;
    }

    if Equals(this.m_phase, MordeakBlackQuestPhase.HuntTarget) {
      this.RegisterMappinAt(this.GetTargetPosition(), gamedataMappinVariant.ExclamationMarkVariant);
    } else if Equals(this.m_phase, MordeakBlackQuestPhase.LootTarget) {
      let pos = IsDefined(this.m_targetNPC) ? this.m_targetNPC.GetWorldPosition() : this.GetTargetPosition();
      this.RegisterMappinAt(pos, gamedataMappinVariant.RetrievingVariant);
    } else {
      this.UnregisterActiveMappin();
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
    data.scriptData = this.BuildMappinScriptData();

    this.m_activeMappinID = mappinSys.RegisterMappin(data, pos);
    this.m_activeMappinPos = pos;
    this.m_hasMappin = true;
  }

  private func BuildMappinScriptData() -> ref<MordeakQuestMappinScriptData> {
    let clueIdx = this.GetCurrentClueIndex();
    if clueIdx == 0 {
      return MordeakQuestMappinScriptData.Create(
        n"mordeak_black_quest_name",
        "Signal Beyond the Wall",
        n"mordeak_jq_black_clue1",
        "Hack an Access Point at Kabuki Market in Watson (Clue 1/4)."
      );
    }
    if clueIdx == 1 {
      return MordeakQuestMappinScriptData.Create(
        n"mordeak_black_quest_name",
        "Signal Beyond the Wall",
        n"mordeak_jq_black_clue2",
        "Hack an Access Point on Jig-Jig Street in Westbrook (Clue 2/4)."
      );
    }
    if clueIdx == 2 {
      return MordeakQuestMappinScriptData.Create(
        n"mordeak_black_quest_name",
        "Signal Beyond the Wall",
        n"mordeak_jq_black_clue3",
        "Hack an Access Point at Rancho Coronado Substation in Santo Domingo (Clue 3/4)."
      );
    }
    if clueIdx == 3 {
      return MordeakQuestMappinScriptData.Create(
        n"mordeak_black_quest_name",
        "Signal Beyond the Wall",
        n"mordeak_jq_black_clue4",
        "Hack an Access Point at Pacifica Coastview (Clue 4/4)."
      );
    }
    if Equals(this.m_phase, MordeakBlackQuestPhase.HuntTarget) {
      return MordeakQuestMappinScriptData.Create(
        n"mordeak_black_quest_name",
        "Signal Beyond the Wall",
        n"mordeak_jq_black_hunt",
        "Neutralize rogue broker Vektor Vance at the Coastview Pier lot in Pacifica."
      );
    }
    if Equals(this.m_phase, MordeakBlackQuestPhase.LootTarget) {
      return MordeakQuestMappinScriptData.Create(
        n"mordeak_black_quest_name",
        "Signal Beyond the Wall",
        n"mordeak_jq_black_loot",
        "Loot the Tier 1 Black Deck from Vektor Vance's body."
      );
    }
    return MordeakQuestMappinScriptData.Create(
      n"mordeak_black_quest_name",
      "Signal Beyond the Wall",
      n"mordeak_black_quest_desc",
      "Trace ECHO-09's signal and recover the stolen Mordeak Technica Black Deck."
    );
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

  private func SendAIText(message: String) -> Void {
    FTLog("[BlackDeckQuest] " + message);
    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SendEcho09SMS(message);
      return;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 8.0;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }

  // ============================================================================
  // PUBLIC QUERIES & CLUE RECALL (Used by DVRCF & ECHO-09 Phone Replies)
  // ============================================================================

  public func GetCurrentClueMessage() -> String {
    switch this.m_phase {
      case MordeakBlackQuestPhase.Inactive:
        if !this.IsPreviousQuestsComplete() {
          return "[ECHO-09]: Signal dormant. Complete the prior Mordeak cyberdeck quests first.";
        }
        return "[ECHO-09]: Signal dormant. Progress further in Night City to establish the encrypted relay.";
      case MordeakBlackQuestPhase.DecodingWait:
        return this.GetLocalizedOrFallback(
          n"mordeak_black_sms_decoding",
          "[ECHO-09]: Contact established, V. I caught your signature off the Dogtown border relay — encrypted Black Deck files are decoding now. Your neural architecture needs more headroom before the uplink stabilizes (Level 35). Standby; I'll send the first coordinates once decryption completes."
        ) + "\n[STATUS: Decoding files — reach Level " + IntToString(this.GetRequiredStartLevel()) + " to receive Clue 1/4 coordinates.]";
      case MordeakBlackQuestPhase.Clue1_Kabuki:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_intro", "[ECHO-09]: Hack an access point at Kabuki Market (Watson) to pull Vance's trace (Clue 1/4).") + "\n[OBJECTIVE: Hack an outdoor Access Point at Kabuki Market in Watson (Clue 1/4).]";
      case MordeakBlackQuestPhase.Clue2_JigJig:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue1", "[ECHO-09]: Hack an access point on Jig-Jig Street (Westbrook) to lock his next hop (Clue 2/4).") + "\n[OBJECTIVE: Hack an outdoor Access Point on Jig-Jig Street in Westbrook (Clue 2/4).]";
      case MordeakBlackQuestPhase.Clue3_SantoDomingo:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue2", "[ECHO-09]: Hack an access point at Rancho Coronado Substation (Santo Domingo) (Clue 3/4).") + "\n[OBJECTIVE: Hack an outdoor Access Point at Rancho Coronado in Santo Domingo (Clue 3/4).]";
      case MordeakBlackQuestPhase.Clue4_Pacifica:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue3", "[ECHO-09]: Hack an access point at Pacifica Coastview to triangulate Vance's hideout (Clue 4/4).") + "\n[OBJECTIVE: Hack an outdoor Access Point at Pacifica Coastview (Clue 4/4).]";
      case MordeakBlackQuestPhase.HuntTarget:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue4", "[ECHO-09]: Eliminate Vektor Vance at Coastview Pier Lot (Pacifica) and loot the Tier 1 Black Deck.") + "\n[OBJECTIVE: Eliminate Vektor Vance and his Black-Ops kill-team at the Coastview Pier lot in Pacifica.]";
      case MordeakBlackQuestPhase.LootTarget:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_killed", "[ECHO-09]: Loot the Tier 1 Black Deck off Vektor Vance's body.") + "\n[OBJECTIVE: Loot the Tier 1 Black Deck off Vektor Vance's body.]";
      case MordeakBlackQuestPhase.Complete:
        return this.GetLocalizedOrFallback(
          n"mordeak_black_sms_complete",
          "[ECHO-09]: Deck transfer verified. The Tier 1 Black Deck is yours, V. Upgrade it through Tier 5 at any ripperdoc to unshackle THE BLACKWALL. Don't let it consume you."
        ) + "\n[QUEST COMPLETE - SIGNAL BEYOND THE WALL: Tier 1 Black Deck recovered. No further quest steps — install at any ripperdoc and upgrade through Tier 5 (Lv.55 / Street Cred 50) to unshackle THE BLACKWALL.]";
      default:
        return "[ECHO-09]: Signal dormant.";
    }
  }

  public func RepeatCurrentClue() -> Void {
    if Equals(this.m_phase, MordeakBlackQuestPhase.Inactive) {
      let msg: SimpleScreenMessage;
      msg.isShown = true;
      msg.duration = 6.0;
      msg.message = "No active Black Deck quest objective yet.";
      GameInstance.GetBlackboardSystem(this.GetGameInstance())
        .Get(GetAllBlackboardDefs().UI_Notifications)
        .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
      return;
    }
    this.SendAIText(this.GetCurrentClueMessage());
  }

  public func GetPhase() -> MordeakBlackQuestPhase {
    return this.m_phase;
  }

  public func IsQuestComplete() -> Bool {
    return Equals(this.m_phase, MordeakBlackQuestPhase.Complete);
  }
}
