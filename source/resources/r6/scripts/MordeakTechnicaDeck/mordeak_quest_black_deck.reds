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
  private let m_phase: MordeakBlackQuestPhase;
  private let m_tickDelayID: DelayID;
  private let m_isAttached: Bool;

  // World Mappin tracking
  private let m_activeMappinID: NewMappinID;
  private let m_hasMappin: Bool;

  // HackingMinigame blackboard listener (detects Access Point breach completions)
  private let m_hackingBB: wref<IBlackboard>;
  private let m_hackingStateHandle: ref<CallbackHandle>;

  // Spawned boss target tracking (Codeware DynamicEntitySystem)
  private let m_targetSpawnRequested: Bool;
  private let m_targetInitialized: Bool;
  private let m_targetEntityID: EntityID;
  private let m_targetNPC: wref<NPCPuppet>;

  public static func Get(game: GameInstance) -> ref<MordeakBlackDeckQuest> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.BlackDeck.MordeakBlackDeckQuest") as MordeakBlackDeckQuest;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_hasMappin = false;
    this.m_targetSpawnRequested = false;
    this.m_targetInitialized = false;
    this.m_phase = MordeakBlackQuestPhase.Inactive;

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
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      return;
    }

    this.CancelTick();
    this.UnregisterHackingListener();
    this.UnregisterActiveMappin();
    this.m_targetSpawnRequested = false;
    this.m_targetInitialized = false;

    this.LoadPhaseFromFact();
    this.RegisterHackingListener();

    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SetEchoReplyDelegate(MordeakEchoClueReplyDelegate.Create(this));
    }

    // Restore active mappin and Quest Journal entry quietly on save load
    if !Equals(this.m_phase, MordeakBlackQuestPhase.Inactive)
      && !Equals(this.m_phase, MordeakBlackQuestPhase.DecodingWait)
      && !Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
      this.UpdateActiveMappin();
    }
    MordeakQuestJournal.SyncBlackQuest(this.GetGameInstance(), EnumInt(this.m_phase), false, false);

    if !Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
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

    let saved = quests.GetFact(n"mordeak_bd_quest_phase");
    this.m_phase = IntEnum<MordeakBlackQuestPhase>(saved);
  }

  private func SetPhase(newPhase: MordeakBlackQuestPhase) -> Void {
    this.m_phase = newPhase;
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
      this.m_tickDelayID = delaySys.DelayCallback(MordeakBlackQuestTickCallback.Create(this), 3.0, false);
    }
  }

  private func CancelTick() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_tickDelayID);
    }
  }

  public func OnTick() -> Void {
    if !this.m_isAttached || Equals(this.m_phase, MordeakBlackQuestPhase.Complete) {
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
        // Phases Clue1..Clue4 advance via OnAccessPointBreached()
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
    this.CancelTick();
    this.UnregisterActiveMappin();
    this.m_targetSpawnRequested = false;
    this.m_targetInitialized = false;
    this.m_targetNPC = null;
    this.StartQuest();
    this.ScheduleNextTick();
  }

  private func BeginDecodingWait(player: wref<PlayerPuppet>) -> Void {
    this.SetPhase(MordeakBlackQuestPhase.DecodingWait);
    this.UnregisterActiveMappin();

    let decodingMsg = this.GetLocalizedOrFallback(
      n"mordeak_black_sms_decoding",
      "[ECHO-09]: Contact established, V. I caught your signature off the Dogtown border relay — encrypted Black Deck files are decoding now. Your neural architecture needs more headroom before the uplink stabilizes (Level 35). Standby; I'll send the first coordinates once decryption completes."
    );
    this.SendAIText(decodingMsg);
    LogChannel(
      n"BlackDeckQuest",
      "Dog Eat Dog detected at Level " + IntToString(this.GetPlayerLevel(player))
        + " (requires Level " + IntToString(this.GetRequiredStartLevel())
        + ") — sent ECHO-09 decoding text and waiting for level threshold."
    );
  }

  private func StartQuest() -> Void {
    this.SetPhase(MordeakBlackQuestPhase.Clue1_Kabuki);
    this.UpdateActiveMappin();

    let introMsg = this.GetLocalizedOrFallback(
      n"mordeak_black_sms_intro",
      "[ECHO-09]: V. I caught your signature off the Dogtown border relay. A rogue broker named Vektor Vance stole an unshackled Tier 1 Black Deck prototype. Help me flatline him and the chrome is yours. Start at Kabuki Market in Watson—hack an access point there to pull his routing trace."
    );
    this.SendAIText(introMsg);
    LogChannel(n"BlackDeckQuest", "Signal Beyond the Wall started (Dog Eat Dog detected & level requirement met).");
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
    let zoneRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.BlackDeck.accessPointZoneRadius", 140.0);
    let dist = Vector4.Distance2D(player.GetWorldPosition(), expectedPos);

    if dist > zoneRadius {
      // Player hacked an access point outside the active clue district — nudge them toward the right relay
      this.SendAIText("[ECHO-09]: Wrong subnet, V. No trace of Vance here — head to " + this.GetClueLocationName(clueIdx) + " and breach an access point there.");
      return;
    }

    switch this.m_phase {
      case MordeakBlackQuestPhase.Clue1_Kabuki:
        this.SetPhase(MordeakBlackQuestPhase.Clue2_JigJig);
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue1",
          "[ECHO-09]: Clue 1/4 decoded. Vance bounced his shard traffic through a Tyger Claws node on Jig-Jig Street. Move to Jig-Jig Street in Westbrook and hack an access point there to lock his next hop."
        ));
        LogChannel(n"BlackDeckQuest", "Clue 1/4 unlocked at Kabuki Market.");
        break;

      case MordeakBlackQuestPhase.Clue2_JigJig:
        this.SetPhase(MordeakBlackQuestPhase.Clue3_SantoDomingo);
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue2",
          "[ECHO-09]: Clue 2/4 decoded. Clean packet dump—Vance paid a tech-scav crew in Santo Domingo to scrub the deck's telemetry. Head to Rancho Coronado Substation in Santo Domingo and hack an access point to pull the drop trail."
        ));
        LogChannel(n"BlackDeckQuest", "Clue 2/4 unlocked at Jig-Jig Street.");
        break;

      case MordeakBlackQuestPhase.Clue3_SantoDomingo:
        this.SetPhase(MordeakBlackQuestPhase.Clue4_Pacifica);
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue3",
          "[ECHO-09]: Clue 3/4 decoded. Almost locked on. One final encrypted relay sits on the Pacifica Coastview strip outside Dogtown's wall. Hack an access point in Pacifica Coastview to triangulate Vance's exact hideout."
        ));
        LogChannel(n"BlackDeckQuest", "Clue 3/4 unlocked at Rancho Coronado.");
        break;

      case MordeakBlackQuestPhase.Clue4_Pacifica:
        this.SetPhase(MordeakBlackQuestPhase.HuntTarget);
        this.UpdateActiveMappin();
        this.SendAIText(this.GetLocalizedOrFallback(
          n"mordeak_black_sms_clue4",
          "[ECHO-09]: Clue 4/4 decoded — TARGET LOCKED. Vektor Vance is holed up at the Coastview Pier lot in Pacifica with the Tier 1 Black Deck. Flatline him and loot the deck off his body."
        ));
        LogChannel(n"BlackDeckQuest", "Clue 4/4 unlocked at Pacifica Coastview — Target locked.");
        break;
    }
  }

  // ============================================================================
  // STAGES 5-6: SPAWN TARGET, KILL & LOOT TIER 1 BLACK DECK
  // ============================================================================

  private func UpdateTargetHunt(player: wref<PlayerPuppet>) -> Void {
    let targetPos = this.GetTargetPosition();
    let spawnDist = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.BlackDeck.targetSpawnDistance", 85.0);

    // Spawn target boss once player enters Pacifica Coastview Pier area
    if !this.m_targetSpawnRequested && Vector4.Distance2D(player.GetWorldPosition(), targetPos) <= spawnDist {
      this.SpawnTargetBoss(targetPos);
      return;
    }

    // Resolve and initialize spawned target once streamed in
    if this.m_targetSpawnRequested && !this.m_targetInitialized && EntityID.IsDefined(this.m_targetEntityID) {
      let npc = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_targetEntityID) as NPCPuppet;
      if IsDefined(npc) {
        this.InitializeSpawnedTarget(npc, player);
      }
    }

    // Check if spawned target has been neutralized
    if IsDefined(this.m_targetNPC) && !ScriptedPuppet.IsAlive(this.m_targetNPC) {
      this.SetPhase(MordeakBlackQuestPhase.LootTarget);
      this.RegisterMappinAt(this.m_targetNPC.GetWorldPosition(), gamedataMappinVariant.RetrievingVariant);
      this.SendAIText(this.GetLocalizedOrFallback(
        n"mordeak_black_sms_killed",
        "[ECHO-09]: Flatline confirmed. Loot the Tier 1 Black Deck off Vance's body before NetWatch sweeps the sector."
      ));
      LogChannel(n"BlackDeckQuest", "Target Vektor Vance neutralized — awaiting Black Deck loot.");
    }
  }

  private func SpawnTargetBoss(position: Vector4) -> Void {
    let dynSys = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dynSys) {
      return;
    }

    this.m_targetSpawnRequested = true;
    this.m_targetInitialized = false;

    let spec = new DynamicEntitySpec();
    spec.recordID = t"Character.Mordeak_BlackDeck_Target";
    spec.position = position;
    spec.orientation = EulerAngles.ToQuat(new EulerAngles(0.0, 0.0, 0.0));
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.tags = [n"MordeakBlackDeckTarget"];

    this.m_targetEntityID = dynSys.CreateEntity(spec);
    LogChannel(n"BlackDeckQuest", "Requested DynamicEntitySystem spawn for Vektor Vance.");
  }

  private func InitializeSpawnedTarget(npc: wref<NPCPuppet>, player: wref<PlayerPuppet>) -> Void {
    this.m_targetNPC = npc;
    this.m_targetInitialized = true;

    // Make Vektor Vance immediately hostile to V
    if IsDefined(player) {
      let npcAtt = npc.GetAttitudeAgent();
      let playerAtt = player.GetAttitudeAgent();
      if IsDefined(npcAtt) && IsDefined(playerAtt) {
        npcAtt.SetAttitudeTowards(playerAtt, EAIAttitude.AIA_Hostile);
      }
    }

    // Place Tier 1 Black Deck in his inventory so it drops as real corpse loot
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if IsDefined(ts) {
      let blackDeckID = ItemID.FromTDBID(t"Items.Mordeak_BlackDeck");
      if ts.GetItemQuantity(npc, blackDeckID) <= 0 {
        ts.GiveItem(npc, blackDeckID, 1);
      }
    }

    // Update marker directly onto spawned target
    this.RegisterMappinAt(npc.GetWorldPosition(), gamedataMappinVariant.ExclamationMarkVariant);
    LogChannel(n"BlackDeckQuest", "Vektor Vance spawned with Tier 1 Black Deck loot.");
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
    ));
    LogChannel(n"BlackDeckQuest", "Signal Beyond the Wall complete — Tier 1 Black Deck looted.");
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
        return new Vector4(-673.0, 811.0, 20.0, 1.0);
      case 2:
        return new Vector4(112.0, -2140.0, 25.0, 1.0);
      default:
        return new Vector4(-1784.0, -1934.0, 25.0, 1.0);
    }
  }

  private func GetTargetPosition() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.BlackDeck.targetPosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-2025.0, -1968.0, 12.0, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func UpdateActiveMappin() -> Void {
    let clueIdx = this.GetCurrentClueIndex();
    if clueIdx >= 0 {
      this.RegisterMappinAt(this.GetAccessPointPosition(clueIdx), gamedataMappinVariant.DefaultQuestVariant);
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
    LogChannel(n"BlackDeckQuest", message);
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
        );
      case MordeakBlackQuestPhase.Clue1_Kabuki:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_intro", "[ECHO-09]: Hack an access point at Kabuki Market (Watson) to pull Vance's trace (Clue 1/4).");
      case MordeakBlackQuestPhase.Clue2_JigJig:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue1", "[ECHO-09]: Hack an access point on Jig-Jig Street (Westbrook) to lock his next hop (Clue 2/4).");
      case MordeakBlackQuestPhase.Clue3_SantoDomingo:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue2", "[ECHO-09]: Hack an access point at Rancho Coronado Substation (Santo Domingo) (Clue 3/4).");
      case MordeakBlackQuestPhase.Clue4_Pacifica:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue3", "[ECHO-09]: Hack an access point at Pacifica Coastview to triangulate Vance's hideout (Clue 4/4).");
      case MordeakBlackQuestPhase.HuntTarget:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_clue4", "[ECHO-09]: Eliminate Vektor Vance at Coastview Pier Lot (Pacifica) and loot the Tier 1 Black Deck.");
      case MordeakBlackQuestPhase.LootTarget:
        return this.GetLocalizedOrFallback(n"mordeak_black_sms_killed", "[ECHO-09]: Loot the Tier 1 Black Deck off Vektor Vance's body.");
      case MordeakBlackQuestPhase.Complete:
        return "[ECHO-09]: Signal Beyond the Wall complete. Tier 1 Black Deck acquired.";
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
