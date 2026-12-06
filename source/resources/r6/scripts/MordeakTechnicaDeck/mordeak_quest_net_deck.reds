// Mordeak Technica - "Dark Relay" Net Deck Unlock Quest (Level 20)
// Confiscated military/corporate hardware heist triggered automatically at Level 20.
// The Hook: Nix spots unusual encrypted Net traffic sweeping Megabuilding H11 in Northside
// and traces it to a parked NetWatch Militech Behemoth surveillance van (same heavy
// NetWatch command chassis seen in "I Walk the Line"), where a Boss NetWatch Senior
// Netrunner is running a confiscated Mordeak Technica Net Deck to spy on H11.
// Stage 1: Investigate the NetWatch surveillance van and neutralize the 4-agent squad.
// Stage 2: Loot the firmware-locked Mordeak Technica Net Deck off the Boss's body.
// Stage 3: Jack into the NetWatch van's mounted Access Point ([F]) and beat the native
//          Breach Protocol hacking minigame to extract the Net Deck neural unlock code.

module MordeakTechnica.Quests.NetDeck

import MordeakTechnica.Settings.*
import MordeakTechnica.Phone.*
import MordeakTechnica.Vendors.*
import MordeakTechnica.Quests.Journal.*
import MordeakTechnica.Quests.VanAccessPoint.*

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

public class MordeakNetVanBreachCallback extends MordeakVanBreachDelegate {
  private let m_quest: wref<MordeakNetDeckQuest>;

  public static func Create(questSys: ref<MordeakNetDeckQuest>) -> ref<MordeakNetVanBreachCallback> {
    let cb = new MordeakNetVanBreachCallback();
    cb.m_quest = questSys;
    return cb;
  }

  public func OnVanAccessPointHacked(player: wref<PlayerPuppet>) -> Void {
    if IsDefined(this.m_quest) {
      this.m_quest.OnVanAccessPointHacked(player);
    }
  }

  public func OnVanAccessPointFailed(player: wref<PlayerPuppet>) -> Void {
    if IsDefined(this.m_quest) {
      this.m_quest.OnVanAccessPointFailed(player);
    }
  }

  public func OnVanAccessPointLockedPrompt(player: wref<PlayerPuppet>) -> Void {
    if IsDefined(this.m_quest) {
      this.m_quest.OnVanAccessPointNeedsBossDeck(player);
    }
  }
}

// ==============================================================================
// QUEST PHASE ENUM (Persisted in QuestsSystem fact "mordeak_nd_quest_phase")
// ==============================================================================

public enum MordeakNetQuestPhase {
  Inactive = 0,
  InfiltrateWarehouse = 1,
  LootBossDeck = 2,
  HackVanAccessPoint = 3,
  Complete = 4,
  WaitingForNixDecrypt = 5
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
  private persistent let m_savedPhaseInt: Int32;
  private persistent let m_savedDecryptReadyHour: Int32;
  private let m_phase: MordeakNetQuestPhase;
  private let m_tickDelayID: DelayID;
  private let m_isAttached: Bool;
  private let m_sessionLoaded: Bool;

  // World Mappin tracking
  private let m_activeMappinID: NewMappinID;
  private let m_hasMappin: Bool;
  private let m_activeMappinPos: Vector4;

  // HackingMinigame blackboard listener (fallback for nearby vanilla Access Point breach)
  private let m_hackingBB: wref<IBlackboard>;
  private let m_hackingStateHandle: ref<CallbackHandle>;

  // Spawned NetWatch security detail & Behemoth surveillance van tracking (Codeware DynamicEntitySystem)
  private let m_squadSpawnRequested: Bool;
  private let m_expectedGuardCount: Int32;
  private let m_commanderEntityID: EntityID;
  private let m_commanderNPC: wref<NPCPuppet>;
  private let m_leadEntityID: EntityID;
  private let m_guardEntityIDs: array<EntityID>;
  private let m_guardInitialized: array<Bool>;
  private let m_guardNPCs: array<wref<NPCPuppet>>;
  private let m_patrolNPCs: array<wref<NPCPuppet>>;
  private let m_patrolWaypointIdx: array<Int32>;
  private let m_patrolDirection: array<Int32>;
  private let m_patrolPauseTicks: array<Int32>;
  private let m_vanSpawnRequested: Bool;
  private let m_vanEntityID: EntityID;
  private let m_vanAccessPointArmed: Bool;
  private let m_bossDropVerified: Bool;
  private let m_bossWorkingAtAP: Bool;
  private let m_decryptReadyTotalHour: Int32;

  public static func Get(game: GameInstance) -> ref<MordeakNetDeckQuest> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.NetDeck.MordeakNetDeckQuest") as MordeakNetDeckQuest;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_sessionLoaded = false;
    this.m_hasMappin = false;
    this.m_squadSpawnRequested = false;
    this.m_vanSpawnRequested = false;
    this.m_vanAccessPointArmed = false;
    this.m_bossDropVerified = false;
    this.m_bossWorkingAtAP = false;
    this.m_expectedGuardCount = 4;
    this.m_commanderNPC = null;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
    ArrayClear(this.m_patrolNPCs);
    ArrayClear(this.m_patrolWaypointIdx);
    ArrayClear(this.m_patrolDirection);
    ArrayClear(this.m_patrolPauseTicks);
    this.m_phase = MordeakNetQuestPhase.Inactive;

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
    this.m_commanderNPC = null;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      this.m_sessionLoaded = false;
      return;
    }

    this.CancelTick();
    this.UnregisterHackingListener();
    this.UnregisterActiveMappin();
    this.m_squadSpawnRequested = false;
    this.m_vanSpawnRequested = false;
    this.m_vanAccessPointArmed = false;
    this.m_bossDropVerified = false;
    this.m_bossWorkingAtAP = false;
    this.m_commanderNPC = null;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
    ArrayClear(this.m_patrolNPCs);
    ArrayClear(this.m_patrolWaypointIdx);
    ArrayClear(this.m_patrolDirection);
    ArrayClear(this.m_patrolPauseTicks);

    this.LoadPhaseFromFact();
    this.m_sessionLoaded = true;
    this.RegisterHackingListener();

    let game = this.GetGameInstance();
    let phoneSys = MordeakPhoneSystem.Get(game);
    if IsDefined(phoneSys) {
      phoneSys.SetNixReplyDelegate(MordeakNixStatusReplyDelegate.Create(this));
    }

    let apSys = MordeakVanAccessPointSystem.Get(game);
    if IsDefined(apSys) {
      apSys.DisableHackInteraction(true);
    }

    // Restore active mappin and Quest Journal entry quietly on save load
    if !Equals(this.m_phase, MordeakNetQuestPhase.Inactive) && !Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      this.UpdateActiveMappin();
    }
    MordeakQuestJournal.SyncNetQuest(game, EnumInt(this.m_phase), false, false);

    // Sync Nix phone SMS thread & [!] quest badge with live quest state
    if IsDefined(phoneSys) && !Equals(this.m_phase, MordeakNetQuestPhase.Inactive) {
      phoneSys.SyncQuestThreadWithLiveState(
        84210703,
        EnumInt(this.m_phase),
        this.GetCurrentObjectiveMessage(),
        Equals(this.m_phase, MordeakNetQuestPhase.Complete)
      );
    }

    if !Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      this.OnTick();
    } else {
      this.ScheduleNextTick();
    }
  }

  // ============================================================================
  // PERSISTENCE (QuestsSystem Facts + Persistent ScriptableSystem + Journal Guard)
  // ============================================================================

  private func GetPhaseProgressRank(phaseInt: Int32) -> Int32 {
    if phaseInt == 4 {
      return 5; // Complete
    }
    if phaseInt == 5 {
      return 4; // WaitingForNixDecrypt
    }
    if phaseInt >= 1 && phaseInt <= 3 {
      return phaseInt;
    }
    return 0;
  }

  private func InferPhaseFromJournal() -> Int32 {
    let jm = GameInstance.GetJournalManager(this.GetGameInstance());
    if !IsDefined(jm) {
      return 0;
    }

    let q = "quests/side_quest/mordeak_net_deck_quest";
    let questEntry = jm.GetEntryByString(q, "gameJournalQuest");
    if !IsDefined(questEntry) {
      return 0;
    }
    if Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Succeeded) {
      return 4;
    }

    let nixEntry = jm.GetEntryByString(q + "/phases/obj_wait_nix", "gameJournalQuestObjective");
    if IsDefined(nixEntry) && Equals(jm.GetEntryState(nixEntry), gameJournalEntryState.Active) {
      return 5;
    }
    let hackEntry = jm.GetEntryByString(q + "/phases/obj_loot_rack", "gameJournalQuestObjective");
    if IsDefined(hackEntry) && Equals(jm.GetEntryState(hackEntry), gameJournalEntryState.Active) {
      return 3;
    }
    let lootEntry = jm.GetEntryByString(q + "/phases/obj_crack_terminal", "gameJournalQuestObjective");
    if IsDefined(lootEntry) && Equals(jm.GetEntryState(lootEntry), gameJournalEntryState.Active) {
      return 2;
    }
    let infEntry = jm.GetEntryByString(q + "/phases/obj_infiltrate", "gameJournalQuestObjective");
    if IsDefined(infEntry) && Equals(jm.GetEntryState(infEntry), gameJournalEntryState.Active) {
      return 1;
    }
    return 0;
  }

  private func LoadPhaseFromFact() -> Void {
    let game = this.GetGameInstance();
    let quests = GameInstance.GetQuestsSystem(game);
    let factPhase = IsDefined(quests) ? quests.GetFact(n"mordeak_nd_quest_phase") : 0;
    let persistedPhase = this.m_savedPhaseInt;
    let journalPhase = this.InferPhaseFromJournal();

    let bestPhase = factPhase;
    if this.GetPhaseProgressRank(persistedPhase) > this.GetPhaseProgressRank(bestPhase) {
      bestPhase = persistedPhase;
    }
    if this.GetPhaseProgressRank(journalPhase) > this.GetPhaseProgressRank(bestPhase) {
      bestPhase = journalPhase;
    }
    if IsDefined(quests) && quests.GetFact(n"mordeak_net_deck_unlocked") > 0 {
      bestPhase = 4;
    }

    this.m_phase = IntEnum<MordeakNetQuestPhase>(bestPhase);
    this.m_savedPhaseInt = bestPhase;
    if IsDefined(quests) && factPhase != bestPhase {
      quests.SetFact(n"mordeak_nd_quest_phase", bestPhase);
    }

    let factDecryptHour = IsDefined(quests) ? quests.GetFact(n"mordeak_nd_decrypt_ready_hour") : 0;
    this.m_decryptReadyTotalHour = factDecryptHour > this.m_savedDecryptReadyHour ? factDecryptHour : this.m_savedDecryptReadyHour;
    this.m_savedDecryptReadyHour = this.m_decryptReadyTotalHour;
  }

  private func GetCurrentTotalHours() -> Int32 {
    let now = GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTime();
    return (GameTime.Days(now) * 24) + GameTime.Hours(now);
  }

  private func SetPhase(newPhase: MordeakNetQuestPhase) -> Void {
    this.m_phase = newPhase;
    this.m_savedPhaseInt = EnumInt(newPhase);
    let game = this.GetGameInstance();
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_nd_quest_phase", EnumInt(newPhase));
    }
    MordeakQuestJournal.SyncNetQuest(game, EnumInt(newPhase), true, !Equals(newPhase, MordeakNetQuestPhase.Complete));
  }

  // ============================================================================
  // LISTENERS (Fallback Access Point Breach Listener)
  // ============================================================================

  // HackingMinigame state is handled exclusively by MordeakVanAccessPointSystem
  // so failed/cancelled van hacks properly branch into Nix's 24-hour decryption timer.
  private func RegisterHackingListener() -> Void {}

  private func UnregisterHackingListener() -> Void {}

  // ============================================================================
  // TICK LOOP (Level 20 check, NetWatch squad combat, Boss loot, Van AP hack)
  // ============================================================================

  private func ScheduleNextTick() -> Void {
    if !this.m_isAttached {
      return;
    }

    if Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
      if IsDefined(quests) && quests.GetFact(n"mordeak_net_tier_ping_notified") >= 5 {
        return;
      }
      let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
      if IsDefined(delaySys) {
        this.m_tickDelayID = delaySys.DelayCallback(MordeakNetQuestTickCallback.Create(this), 15.0, false);
      }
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
    if !this.m_isAttached || !this.m_sessionLoaded {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    let player = GetPlayer(game);

    if Equals(this.m_phase, MordeakNetQuestPhase.Complete) {
      if IsDefined(player) {
        this.CheckNetDeckUpgradeMilestone(player);
      }
      this.ScheduleNextTick();
      return;
    }

    if IsDefined(settings) && (!settings.enabled || !settings.enableNetDeckQuest) {
      this.ScheduleNextTick();
      return;
    }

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
        this.EnsureNetWatchVanSpawned(player);
        this.UpdateWarehouseEncounter(player);
        break;

      case MordeakNetQuestPhase.LootBossDeck:
        this.EnsureNetWatchVanSpawned(player);
        this.EnsureVanAccessPointArmed(false);
        this.CheckBossDeckLooted(player);
        break;

      case MordeakNetQuestPhase.HackVanAccessPoint:
        this.EnsureNetWatchVanSpawned(player);
        this.EnsureVanAccessPointArmed(true);
        this.SyncStage3MappinToLiveSocket();
        break;

      case MordeakNetQuestPhase.WaitingForNixDecrypt:
        this.CheckNixDecryptTimer(player);
        break;

      default:
        break;
    }

    this.ScheduleNextTick();
  }

  // ============================================================================
  // POST-QUEST UPGRADE MILESTONE PING TEXTS (Nix: Tier 2-5 Ripperdoc Reminders)
  // ============================================================================

  private func GetEquippedNetDeckTier(player: wref<PlayerPuppet>) -> Int32 {
    if !IsDefined(player) {
      return 0;
    }
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    let eqData = EquipmentSystem.GetData(player);
    if !IsDefined(ts) || !IsDefined(eqData) {
      return 0;
    }

    let best = 0;
    let slotCount = eqData.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true);
    let slotIdx = 0;
    while slotIdx < slotCount {
      let equippedID = eqData.GetItemInEquipSlot(gamedataEquipmentArea.SystemReplacementCW, slotIdx);
      if ItemID.IsValid(equippedID) {
        let itemData = ts.GetItemData(player, equippedID);
        if IsDefined(itemData) && itemData.HasTag(n"NetDeck") {
          let tier = this.QualityToTier(RPGManager.GetItemDataQuality(itemData));
          if tier > best {
            best = tier;
          }
        }
      }
      slotIdx += 1;
    }
    return best;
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

  private func CheckNetDeckUpgradeMilestone(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.autoUnlockLevels || !settings.showUnlockNotifications) {
      return;
    }

    // Only send Net Deck upgrade reminder texts while a Net Deck is equipped
    let equippedTier = this.GetEquippedNetDeckTier(player);
    if equippedTier <= 0 || equippedTier >= 5 {
      return;
    }

    let stats = GameInstance.GetStatsSystem(game);
    let quests = GameInstance.GetQuestsSystem(game);
    if !IsDefined(stats) || !IsDefined(quests) {
      return;
    }

    let statsID = Cast<StatsObjectID>(player.GetEntityID());
    let curLvl = Cast<Int32>(stats.GetStatValue(statsID, gamedataStatType.Level));

    let eligibleTier = 1;
    if curLvl >= 40 {
      eligibleTier = 5;
    } else if curLvl >= 35 {
      eligibleTier = 4;
    } else if curLvl >= 30 {
      eligibleTier = 3;
    } else if curLvl >= 25 {
      eligibleTier = 2;
    }

    let lastNotified = quests.GetFact(n"mordeak_net_tier_ping_notified");
    if eligibleTier <= equippedTier || eligibleTier <= lastNotified {
      return;
    }

    quests.SetFact(n"mordeak_net_tier_ping_notified", eligibleTier);

    let pingMsg = "";
    switch eligibleTier {
      case 2:
        pingMsg = "[Nix]: Rep's climbing, V. Swing by any ripperdoc to upgrade your Net Deck to Tier 2 (Uncommon) for stronger RAM, upload speed, and netrunning passives.";
        break;
      case 3:
        pingMsg = "[Nix]: Ready for deeper grid work, V. Take your Net Deck to a ripperdoc for Tier 3 (Rare) — unlocks Silent Breach and upgraded passives.";
        break;
      case 4:
        pingMsg = "[Nix]: High-grade components are circulating now — upgrade your Net Deck to Tier 4 (Epic) at any ripperdoc for elite RAM regen, stealth, and quickhack damage.";
        break;
      default:
        pingMsg = "[Nix]: Top of the food chain, V. Hit a ripperdoc and push your Net Deck to Tier 5 (Legendary) to unlock Total System Control.";
        break;
    }
    this.SendNixText(pingMsg);
  }

  // ============================================================================
  // STAGE 0: THE HOOK (LEVEL 20 -> NIX SMS ABOUT NETWATCH SPYING ON H11)
  // ============================================================================

  private func IsJoyQuestComplete() -> Bool {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && settings.unlockAnyQuestAnyOrder {
      return true;
    }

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
    if IsDefined(settings) && (!settings.enforceRequirements || settings.unlockAnyQuestAnyOrder) {
      return true;
    }
    return this.GetPlayerLevel(player) >= this.GetRequiredStartLevel();
  }

  public func ForceStartForTesting() -> Void {
    let game = this.GetGameInstance();
    this.CancelTick();
    this.UnregisterActiveMappin();

    let apSys = MordeakVanAccessPointSystem.Get(game);
    if IsDefined(apSys) {
      apSys.DisableHackInteraction(true);
    }

    // Delete any previously spawned quest van / guards so a restart never stacks two vans on top of each other
    let dynSys = GameInstance.GetDynamicEntitySystem();
    if IsDefined(dynSys) {
      dynSys.DeleteTagged(n"MordeakNetDeckVan");
      dynSys.DeleteTagged(n"MordeakNetDeckGuard");
    }

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_net_deck_unlocked", 0);
      quests.SetFact(n"mordeak_nd_decrypt_ready_hour", 0);
      quests.SetFact(n"mordeak_nd_unlocked_by_nix", 0);
      quests.SetFact(n"mordeak_nix_replied_p1", 0);
      quests.SetFact(n"mordeak_nix_replied_p2", 0);
      quests.SetFact(n"mordeak_nix_replied_p3", 0);
      quests.SetFact(n"mordeak_nix_replied_p4", 0);
      quests.SetFact(n"mordeak_nix_replied_p5", 0);
    }
    this.m_decryptReadyTotalHour = 0;
    this.m_savedDecryptReadyHour = 0;
    this.m_savedPhaseInt = 0;
    this.m_sessionLoaded = true;
    MordeakQuestJournal.ResetNetQuestForTesting(game);

    this.m_squadSpawnRequested = false;
    this.m_vanSpawnRequested = false;
    this.m_vanAccessPointArmed = false;
    this.m_bossDropVerified = false;
    this.m_bossWorkingAtAP = false;
    this.m_commanderNPC = null;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
    ArrayClear(this.m_patrolNPCs);
    ArrayClear(this.m_patrolWaypointIdx);
    ArrayClear(this.m_patrolDirection);
    ArrayClear(this.m_patrolPauseTicks);
    let phoneSys = MordeakPhoneSystem.Get(game);
    if IsDefined(phoneSys) {
      phoneSys.ResetContactHistoryForTesting(84210703);
    }
    this.StartQuest();
    this.ScheduleNextTick();
  }

  private func StartQuest() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_net_deck_unlocked", 0);
    }

    this.SetPhase(MordeakNetQuestPhase.InfiltrateWarehouse);
    this.UpdateActiveMappin();

    let hookMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_hook",
      "[Nix]: V, catching weird encrypted net traffic sweeping the Megabuilding H11 subnet in Northside. Traced the bounce to a parked NetWatch surveillance van — looks like their Senior Netrunner is running a Mordeak Technica Net Deck to spy on the whole building. Go check out the van, drop their detail, and pull that hardware."
    ) + "\n[OBJECTIVE: Head to the NetWatch surveillance van in Northside (near Megabuilding H11) and neutralize their 4-agent crew.]";
    this.SendNixText(hookMsg);
    FTLog("[NetDeckQuest] Dark Relay started at Level 20+ (Nix hook sent).");
  }

  // ============================================================================
  // STAGE 1: INVESTIGATE NETWATCH VAN & NEUTRALIZE 4-AGENT DETAIL
  // ============================================================================

  private func UpdateWarehouseEncounter(player: wref<PlayerPuppet>) -> Void {
    let vanPos = this.GetWarehousePosition();
    let spawnDist = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.NetDeck.spawnDistance", 85.0);
    let dist = Vector4.Distance2D(player.GetWorldPosition(), vanPos);

    if !this.m_squadSpawnRequested && dist <= spawnDist {
      this.SpawnNetWatchSquad(vanPos);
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
          this.InitializeSpawnedGuard(
            spawnedNpc,
            player,
            Equals(this.m_guardEntityIDs[idx], this.m_leadEntityID),
            Equals(this.m_guardEntityIDs[idx], this.m_commanderEntityID)
          );
        }
      }
      idx += 1;
    }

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
      this.OnNetWatchSquadCleared(player);
      return;
    }

    // Keep the Boss working at the van's Access Point and the other 3 agents patrolling around the van while out of combat
    this.UpdateBossWorkstation();
    this.UpdateGuardPatrols();
  }

  private func EnsureNetWatchVanSpawned(player: wref<PlayerPuppet>) -> Void {
    let vanPos = this.GetWarehousePosition();
    let spawnDist = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.NetDeck.spawnDistance", 85.0);
    let dist = Vector4.Distance2D(player.GetWorldPosition(), vanPos);
    let game = this.GetGameInstance();

    if !this.m_vanSpawnRequested && dist <= spawnDist {
      let dynSys = GameInstance.GetDynamicEntitySystem();
      if !IsDefined(dynSys) {
        return;
      }

      let spec = new DynamicEntitySpec();
      spec.recordID = t"Vehicle.Mordeak_NetDeck_NetWatchVan";
      spec.appearanceName = n"villefort_columbus__basic_netwatch_van";
      spec.position = vanPos;
      let rot: EulerAngles;
      rot.Yaw = 90.0;
      spec.orientation = EulerAngles.ToQuat(rot);
      spec.persistState = false;
      spec.persistSpawn = false;
      spec.alwaysSpawned = false;
      spec.tags = [n"MordeakNetDeckVan"];

      this.m_vanEntityID = dynSys.CreateEntity(spec);
      this.m_vanSpawnRequested = true;
      this.m_vanAccessPointArmed = false;

      let apSys = MordeakVanAccessPointSystem.Get(game);
      if IsDefined(apSys) {
        apSys.MountOnVan(vanPos, 90.0, this.m_vanEntityID);
      }

      FTLog("[NetDeckQuest] Spawned I Walk the Line NetWatch Villefort Columbus surveillance van with Access Point at Dark Relay site.");
    } else if this.m_vanSpawnRequested && dist > spawnDist + 65.0 {
      if !IsDefined(GameInstance.FindEntityByID(game, this.m_vanEntityID)) {
        this.m_vanSpawnRequested = false;
        this.m_vanAccessPointArmed = false;
      }
    }
  }

  private func SpawnNetWatchSquad(center: Vector4) -> Void {
    let dynSys = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dynSys) {
      return;
    }

    this.m_squadSpawnRequested = true;
    this.m_bossWorkingAtAP = false;
    ArrayClear(this.m_guardEntityIDs);
    ArrayClear(this.m_guardInitialized);
    ArrayClear(this.m_guardNPCs);
    ArrayClear(this.m_patrolNPCs);
    ArrayClear(this.m_patrolWaypointIdx);
    ArrayClear(this.m_patrolDirection);
    ArrayClear(this.m_patrolPauseTicks);

    // 1. Boss NetWatch Senior Netrunner stationed outside the van's open left-side Access Point
    // (van at Yaw 90 -> open left doorway faces South (-Y), Boss stands cleanly clear at -1.95m facing North)
    this.m_commanderEntityID = this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchCommander",
      new Vector4(center.X + 0.45, center.Y - 1.95, center.Z, 1.0),
      0.0
    );

    // 2. NetWatch Field Lead patrolling clockwise starting at North-East corner of van perimeter
    this.m_leadEntityID = this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchLead",
      this.GetPatrolWaypoint(center, 0),
      180.0
    );

    // 3. NetWatch Security Agent patrolling clockwise starting at South-West corner
    this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchAgent",
      this.GetPatrolWaypoint(center, 2),
      0.0
    );

    // 4. NetWatch Security Agent patrolling counter-clockwise starting at North-West corner
    this.SpawnSingleGuard(
      dynSys,
      t"Character.Mordeak_NetDeck_NetWatchAgent",
      this.GetPatrolWaypoint(center, 3),
      90.0
    );

    FTLog("[NetDeckQuest] Spawned Boss NetWatch Senior Netrunner at van Access Point + 3 patrolling NetWatch agents around the van.");
  }

  private func SpawnSingleGuard(
    dynSys: ref<DynamicEntitySystem>,
    recordID: TweakDBID,
    pos: Vector4,
    yaw: Float
  ) -> EntityID {
    let spec = new DynamicEntitySpec();
    spec.recordID = recordID;
    spec.position = pos;
    let rot: EulerAngles;
    rot.Yaw = yaw;
    spec.orientation = EulerAngles.ToQuat(rot);
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.tags = [n"MordeakNetDeckGuard"];

    let entityID = dynSys.CreateEntity(spec);
    ArrayPush(this.m_guardEntityIDs, entityID);
    ArrayPush(this.m_guardInitialized, false);
    return entityID;
  }

  private func InitializeSpawnedGuard(npc: wref<NPCPuppet>, player: wref<PlayerPuppet>, isLead: Bool, isCommander: Bool) -> Void {
    ArrayPush(this.m_guardNPCs, npc);

    // Make NetWatch detail hostile to V (stays relaxed/patrolling until they detect V or combat breaks out)
    if IsDefined(player) {
      let npcAtt = npc.GetAttitudeAgent();
      let playerAtt = player.GetAttitudeAgent();
      if IsDefined(npcAtt) && IsDefined(playerAtt) {
        npcAtt.SetAttitudeTowards(playerAtt, EAIAttitude.AIA_Hostile);
      }
    }

    // Add bonus quickhack components on the Field Lead; Boss Commander's Net Deck drops natively via LootTables.Mordeak_NetDeck_BossLoot
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if IsDefined(ts) {
      if isLead {
        ts.GiveItem(npc, ItemID.FromTDBID(t"Items.QuickHackEpicMaterial1"), 3);
      }
      if isCommander {
        this.m_commanderNPC = npc;
        this.m_bossDropVerified = false;
        this.m_bossWorkingAtAP = false;
      }
    }

    // Reinforce the high-level NetWatch Commander with extra combat durability
    if isCommander {
      let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
      if IsDefined(stats) {
        let statsID = Cast<StatsObjectID>(npc.GetEntityID());
        stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Health, gameStatModifierType.Multiplier, 1.65));
        stats.AddModifier(statsID, RPGManager.CreateStatModifier(gamedataStatType.Armor, gameStatModifierType.Additive, 150.0));
      }
    } else {
      // Register the 3 non-boss agents onto the van perimeter patrol loop
      let patrolSlot = ArraySize(this.m_patrolNPCs);
      ArrayPush(this.m_patrolNPCs, npc);
      if patrolSlot == 0 {
        ArrayPush(this.m_patrolWaypointIdx, 1);
        ArrayPush(this.m_patrolDirection, 1);
      } else if patrolSlot == 1 {
        ArrayPush(this.m_patrolWaypointIdx, 3);
        ArrayPush(this.m_patrolDirection, 1);
      } else {
        ArrayPush(this.m_patrolWaypointIdx, 2);
        ArrayPush(this.m_patrolDirection, -1);
      }
      ArrayPush(this.m_patrolPauseTicks, 0);
    }

    FTLog("[NetDeckQuest] NetWatch agent spawned (" + IntToString(ArraySize(this.m_guardNPCs)) + "/" + IntToString(this.m_expectedGuardCount) + ").");
  }

  // ============================================================================
  // BOSS ACCESS POINT WORKSTATION & 3-AGENT VAN PERIMETER PATROL
  // ============================================================================

  private func IsGuardRelaxed(npc: wref<NPCPuppet>) -> Bool {
    if !IsDefined(npc) || !ScriptedPuppet.IsAlive(npc) || ScriptedPuppet.IsDefeated(npc) {
      return false;
    }
    let state = npc.GetHighLevelStateFromBlackboard();
    return !Equals(state, gamedataNPCHighLevelState.Combat) && !Equals(state, gamedataNPCHighLevelState.Alerted);
  }

  private func GetLiveVanCenterOrDefault() -> Vector4 {
    let apSys = MordeakVanAccessPointSystem.Get(this.GetGameInstance());
    if IsDefined(apSys) && apSys.IsAlignedToLiveVan() {
      let c = apSys.GetLiveVanCenter();
      if c.X != 0.0 || c.Y != 0.0 || c.Z != 0.0 {
        return c;
      }
    }
    return this.GetWarehousePosition();
  }

  private func GetBossWorkstationPos() -> Vector4 {
    let apSys = MordeakVanAccessPointSystem.Get(this.GetGameInstance());
    if IsDefined(apSys) && apSys.IsAlignedToLiveVan() {
      let center = apSys.GetLiveVanCenter();
      let left = apSys.GetLiveVanLeftDir();
      let fwd = apSys.GetLiveVanForward();
      return new Vector4(
        center.X + left.X * 1.90 - fwd.X * 0.45,
        center.Y + left.Y * 1.90 - fwd.Y * 0.45,
        center.Z,
        1.0
      );
    }
    let fallback = this.GetWarehousePosition();
    return new Vector4(fallback.X + 0.45, fallback.Y - 1.90, fallback.Z, 1.0);
  }

  private func GetBossAccessPointFocusPos() -> Vector4 {
    let apSys = MordeakVanAccessPointSystem.Get(this.GetGameInstance());
    if IsDefined(apSys) {
      let ap = apSys.GetAccessPointPosition();
      if ap.X != 0.0 || ap.Y != 0.0 || ap.Z != 0.0 {
        return ap;
      }
    }
    let fallback = this.GetWarehousePosition();
    return new Vector4(fallback.X + 0.45, fallback.Y - 0.52, fallback.Z + 1.08, 1.0);
  }

  private func UpdateBossWorkstation() -> Void {
    let boss = this.m_commanderNPC;
    if !this.IsGuardRelaxed(boss) {
      this.m_bossWorkingAtAP = false;
      return;
    }

    let ai = boss.GetAIControllerComponent();
    if !IsDefined(ai) {
      return;
    }

    let workPos = this.GetBossWorkstationPos();
    let apFocus = this.GetBossAccessPointFocusPos();
    let dist = Vector4.Distance2D(boss.GetWorldPosition(), workPos);

    if dist > 1.15 {
      this.m_bossWorkingAtAP = false;
      let moveCmd = new AIMoveToCommand();
      let spec = new AIPositionSpec();
      let wp: WorldPosition;
      WorldPosition.SetVector4(wp, workPos);
      AIPositionSpec.SetWorldPosition(spec, wp);
      moveCmd.movementTarget = spec;
      moveCmd.movementType = moveMovementType.Walk;
      moveCmd.useStart = true;
      moveCmd.useStop = true;
      moveCmd.ignoreNavigation = false;
      ai.SendCommand(moveCmd);
      return;
    }

    // Face directly into the van's open Access Point server console and hold workstation until combat starts
    let rotCmd = new AIRotateToCommand();
    let rotSpec: AIPositionSpec;
    let rotWp: WorldPosition;
    WorldPosition.SetVector4(rotWp, apFocus);
    AIPositionSpec.SetWorldPosition(rotSpec, rotWp);
    rotCmd.target = rotSpec;
    rotCmd.angleTolerance = 8.0;
    rotCmd.speed = 2.0;
    ai.SendCommand(rotCmd);

    if !this.m_bossWorkingAtAP || !ai.IsCommandExecuting(n"AIHoldPositionCommand", false) {
      let holdCmd = new AIHoldPositionCommand();
      holdCmd.duration = 15.0;
      holdCmd.removeAfterCombat = true;
      holdCmd.ignoreInCombat = true;
      ai.SendCommand(holdCmd);
      this.m_bossWorkingAtAP = true;
    }
  }

  private func GetPatrolWaypoint(center: Vector4, index: Int32) -> Vector4 {
    let wrapped = ((index % 4) + 4) % 4;
    switch wrapped {
      case 0: // North-East corner
        return new Vector4(center.X + 4.8, center.Y + 3.6, center.Z, 1.0);
      case 1: // South-East corner
        return new Vector4(center.X + 4.8, center.Y - 4.0, center.Z, 1.0);
      case 2: // South-West corner
        return new Vector4(center.X - 4.8, center.Y - 4.0, center.Z, 1.0);
      default: // North-West corner
        return new Vector4(center.X - 4.8, center.Y + 3.6, center.Z, 1.0);
    }
  }

  private func UpdateGuardPatrols() -> Void {
    let center = this.GetLiveVanCenterOrDefault();
    let i = 0;
    while i < ArraySize(this.m_patrolNPCs) {
      let npc = this.m_patrolNPCs[i];
      if this.IsGuardRelaxed(npc) {
        let ai = npc.GetAIControllerComponent();
        if IsDefined(ai) {
          let targetPos = this.GetPatrolWaypoint(center, this.m_patrolWaypointIdx[i]);
          let dist = Vector4.Distance2D(npc.GetWorldPosition(), targetPos);

          if dist <= 1.85 {
            // Brief 1-tick (3s) lookout pause at each corner before moving to the next perimeter corner
            if this.m_patrolPauseTicks[i] < 1 {
              this.m_patrolPauseTicks[i] += 1;
            } else {
              this.m_patrolPauseTicks[i] = 0;
              this.m_patrolWaypointIdx[i] = ((this.m_patrolWaypointIdx[i] + this.m_patrolDirection[i]) % 4 + 4) % 4;
              let nextPos = this.GetPatrolWaypoint(center, this.m_patrolWaypointIdx[i]);
              this.SendGuardWalkTo(ai, nextPos);
            }
          } else if !ai.IsCommandExecuting(n"AIMoveToCommand", false) {
            this.SendGuardWalkTo(ai, targetPos);
          }
        }
      }
      i += 1;
    }
  }

  private func SendGuardWalkTo(ai: ref<AIHumanComponent>, dest: Vector4) -> Void {
    let moveCmd = new AIMoveToCommand();
    let spec = new AIPositionSpec();
    let wp: WorldPosition;
    WorldPosition.SetVector4(wp, dest);
    AIPositionSpec.SetWorldPosition(spec, wp);
    moveCmd.movementTarget = spec;
    moveCmd.movementType = moveMovementType.Walk;
    moveCmd.useStart = true;
    moveCmd.useStop = true;
    moveCmd.ignoreNavigation = false;
    ai.SendCommand(moveCmd);
  }

  private func PlayerHasNetDeck(player: wref<PlayerPuppet>) -> Bool {
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if !IsDefined(ts) || !IsDefined(player) {
      return false;
    }
    let ownedDecks: array<wref<gameItemData>>;
    ts.GetItemListByTag(player, n"NetDeck", ownedDecks);
    return ArraySize(ownedDecks) > 0;
  }

  private func OnNetWatchSquadCleared(player: wref<PlayerPuppet>) -> Void {
    // If V already looted the Net Deck off the Boss mid-fight, advance straight to hacking the van's Access Point!
    if this.PlayerHasNetDeck(player) {
      this.BeginVanAccessPointStage(true);
      return;
    }

    this.m_vanAccessPointArmed = false;
    this.SetPhase(MordeakNetQuestPhase.LootBossDeck);
    this.EnsureVanAccessPointArmed(false);
    this.UpdateActiveMappin();

    let clearedMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_cleared",
      "[Nix]: NetWatch crew's down — clean work, V. Grab that Mordeak Technica Net Deck off their Senior Netrunner's body. Heads up: it'll be firmware-locked to their van's cipher until we hack the unlock code out of its Access Point."
    ) + "\n[OBJECTIVE: Loot the locked Mordeak Technica Net Deck off the NetWatch Senior Netrunner's body.]";
    this.SendNixText(clearedMsg);
    FTLog("[NetDeckQuest] NetWatch detail neutralized — awaiting Net Deck loot from Boss Senior Netrunner.");
  }

  // ============================================================================
  // STAGE 2: LOOT FIRMWARE-LOCKED NET DECK FROM BOSS COMMANDER'S BODY
  // ============================================================================

  private func CheckBossDeckLooted(player: wref<PlayerPuppet>) -> Void {
    if this.PlayerHasNetDeck(player) {
      this.BeginVanAccessPointStage(false);
      return;
    }

    // Belt-and-suspenders guarantee: if Boss died and native lootDrop didn't place Items.Mordeak_NetDeck
    // onto his corpse (e.g. overridden by a loot-rebalance mod), drop a real loot bag at his feet.
    if !this.m_bossDropVerified && IsDefined(this.m_commanderNPC) {
      let game = this.GetGameInstance();
      let ts = GameInstance.GetTransactionSystem(game);
      if IsDefined(ts) {
        let bossDecks: array<wref<gameItemData>>;
        ts.GetItemListByTag(this.m_commanderNPC, n"NetDeck", bossDecks);
        if ArraySize(bossDecks) > 0 {
          this.m_bossDropVerified = true;
          FTLog("[NetDeckQuest] Verified native Boss corpse loot contains Items.Mordeak_NetDeck.");
        } else {
          let lootMgr = GameInstance.GetLootManager(game);
          if IsDefined(lootMgr) {
            let deckQueryID = ItemID.CreateQuery(t"Items.Mordeak_NetDeck");
            ts.GiveItem(this.m_commanderNPC, deckQueryID, 1);
            let dropList: array<DropInstruction>;
            ArrayPush(dropList, DropInstruction.Create(deckQueryID, 1));
            let dropPos = this.m_commanderNPC.GetWorldPosition() + new Vector4(0.0, 0.0, 0.25, 0.0);
            let dropRot = this.m_commanderNPC.GetWorldOrientation();
            lootMgr.SpawnItemDropOfManyItems(this.m_commanderNPC, dropList, n"playerDropBag", dropPos, dropRot);
            this.m_bossDropVerified = true;
            FTLog("[NetDeckQuest] Spawned fallback Boss loot bag with Items.Mordeak_NetDeck at Boss Commander's body.");
          }
        }
      }
    }

    // Fallback safety: if Boss body streamed out/despawned, walking to the marker claims the locked deck
    if !IsDefined(this.m_commanderNPC) {
      let fallbackPos = this.GetServerRackPosition();
      let pickupRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.NetDeck.serverRackPickupRadius", 5.0);
      let playerPos = player.GetWorldPosition();
      let dist2D = Vector4.Distance2D(playerPos, fallbackPos);
      let deltaZ = AbsF(playerPos.Z - fallbackPos.Z);
      if dist2D <= pickupRadius && deltaZ <= 6.0 {
        let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
        if IsDefined(ts) {
          ts.GiveItem(player, ItemID.FromTDBID(t"Items.Mordeak_NetDeck"), 1);
        }
        this.BeginVanAccessPointStage(false);
      }
    }
  }

  // ============================================================================
  // STAGE 3: HACK NETWATCH VAN ACCESS POINT TO EXTRACT NET DECK UNLOCK CODE
  // ============================================================================

  private func BeginVanAccessPointStage(skippedLootStep: Bool) -> Void {
    this.m_vanAccessPointArmed = false;
    this.SetPhase(MordeakNetQuestPhase.HackVanAccessPoint);
    this.EnsureVanAccessPointArmed(true);
    this.UpdateActiveMappin();

    let crackedMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_cracked",
      "[Nix]: Got the Net Deck? Good — NetWatch firmware-locked its neural interface to their van's local cipher so you can't run it yet. Jack into the Access Point inside the open side bay of that NetWatch van and breach its ICE to pull the unlock code."
    ) + "\n[OBJECTIVE: Jack into the Access Point inside the NetWatch van's open side bay and breach its ICE for the unlock code.]";
    this.SendNixText(crackedMsg);
    if skippedLootStep {
      FTLog("[NetDeckQuest] Boss Net Deck already looted — armed NetWatch van Access Point for Breach Protocol unlock.");
    } else {
      FTLog("[NetDeckQuest] Boss Net Deck looted — armed NetWatch van Access Point for Breach Protocol unlock.");
    }
  }

  private func EnsureVanAccessPointArmed(hackUnlocked: Bool) -> Void {
    if this.m_vanAccessPointArmed {
      return;
    }
    let apSys = MordeakVanAccessPointSystem.Get(this.GetGameInstance());
    if !IsDefined(apSys) {
      return;
    }

    let label = hackUnlocked
      ? "Jack In — Hack NetWatch Van (Unlock Net Deck)"
      : "Jack In — Loot Locked Net Deck From Boss First";

    apSys.EnableHackInteraction(
      this.GetWarehousePosition(),
      90.0,
      this.m_vanEntityID,
      "NETWATCH VAN // ACCESS POINT",
      label,
      hackUnlocked,
      MordeakNetVanBreachCallback.Create(this)
    );
    this.m_vanAccessPointArmed = true;
    if hackUnlocked {
      this.UpdateActiveMappin();
    }
  }

  public func OnVanAccessPointNeedsBossDeck(player: wref<PlayerPuppet>) -> Void {
    this.ShowQuickFeedback("NetWatch Van Access Point: Grab the locked Net Deck off the Boss NetWatch Senior Netrunner's body first, then jack in here to pull the unlock code.");
  }

  // Primary completion callback invoked by MordeakVanAccessPointSystem when V beats the van's Breach Protocol
  public func OnVanAccessPointHacked(player: wref<PlayerPuppet>) -> Void {
    if !Equals(this.m_phase, MordeakNetQuestPhase.HackVanAccessPoint) {
      return;
    }
    let p: wref<PlayerPuppet> = player;
    if !IsDefined(p) {
      p = GetPlayer(this.GetGameInstance());
    }
    if IsDefined(p) {
      this.CompleteQuest(p, false);
    }
  }

  // Fallback branch when V fails or backs out of the van's Breach Protocol hack:
  // NetWatch ICE burns the port, the Net Deck remains locked, and Nix starts a 24h decryption run.
  public func OnVanAccessPointFailed(player: wref<PlayerPuppet>) -> Void {
    if !Equals(this.m_phase, MordeakNetQuestPhase.HackVanAccessPoint) {
      return;
    }

    let game = this.GetGameInstance();
    this.UnregisterActiveMappin();
    this.m_vanAccessPointArmed = false;

    let readyHour = this.GetCurrentTotalHours() + 24;
    this.m_decryptReadyTotalHour = readyHour;
    this.m_savedDecryptReadyHour = readyHour;

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_net_deck_unlocked", 0);
      quests.SetFact(n"mordeak_nd_decrypt_ready_hour", readyHour);
    }

    this.SetPhase(MordeakNetQuestPhase.WaitingForNixDecrypt);

    let failMsg = this.GetLocalizedOrFallback(
      n"mordeak_net_sms_hack_failed",
      "[Nix]: Van's ICE slammed shut and scorched the port before you could pull the cipher, V. Don't sweat it — send me the deck's firmware header and give me a day or so. I might be able to brute-force the Net Deck unlock code from my rig at the Afterlife. Hang tight, I'll ping you once it cracks."
    ) + "\n[OBJECTIVE: Wait/skip 24 in-game hours for Nix to finish brute-forcing the Net Deck unlock code.]";
    this.SendNixText(failMsg);
    this.ShowQuickFeedback("Van ICE tripped — Nix will text you in 24h once he cracks the Net Deck unlock code.");
    FTLog("[NetDeckQuest] Van hack failed — started 24h Nix decryption timer (ready at total hour " + IntToString(readyHour) + ").");
  }

  private func CheckNixDecryptTimer(player: wref<PlayerPuppet>) -> Void {
    if this.m_decryptReadyTotalHour <= 0 {
      let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
      if IsDefined(quests) {
        this.m_decryptReadyTotalHour = quests.GetFact(n"mordeak_nd_decrypt_ready_hour");
      }
      if this.m_decryptReadyTotalHour <= 0 {
        this.m_decryptReadyTotalHour = this.GetCurrentTotalHours() + 24;
        if IsDefined(quests) {
          quests.SetFact(n"mordeak_nd_decrypt_ready_hour", this.m_decryptReadyTotalHour);
        }
      }
    }

    if this.GetCurrentTotalHours() >= this.m_decryptReadyTotalHour {
      this.CompleteQuest(player, true);
    }
  }

  public func GetRemainingDecryptHours() -> Int32 {
    if !Equals(this.m_phase, MordeakNetQuestPhase.WaitingForNixDecrypt) {
      return 0;
    }
    let rem = this.m_decryptReadyTotalHour - this.GetCurrentTotalHours();
    return rem > 0 ? rem : 0;
  }

  private func CompleteQuest(player: wref<PlayerPuppet>, unlockedByNix: Bool) -> Void {
    let game = this.GetGameInstance();
    this.UnregisterActiveMappin();
    this.m_vanAccessPointArmed = false;

    let apSys = MordeakVanAccessPointSystem.Get(game);
    if IsDefined(apSys) {
      apSys.DisableHackInteraction(false);
    }

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_net_deck_unlocked", 1);
      quests.SetFact(n"mordeak_nd_decrypt_ready_hour", 0);
      quests.SetFact(n"mordeak_nd_unlocked_by_nix", unlockedByNix ? 1 : 0);
    }
    this.m_decryptReadyTotalHour = 0;
    this.m_savedDecryptReadyHour = 0;
    this.SetPhase(MordeakNetQuestPhase.Complete);

    // Ensure V has the Tier 1 Net Deck + grant scraped high-tier custom quickhacks + components + Eddies
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      let netDeckID = ItemID.FromTDBID(t"Items.Mordeak_NetDeck");
      if !this.PlayerHasNetDeck(player) {
        ts.GiveItem(player, netDeckID, 1);
      }

      // High-tier confiscated quickhacks pulled from the van's buffer
      this.GrantQuickhackOrComponents(ts, player, t"Items.Mordeak_ChromeTaxProgram_Epic");
      this.GrantQuickhackOrComponents(ts, player, t"Items.Mordeak_FrictionBurnProgram_Epic");
      this.GrantQuickhackOrComponents(ts, player, t"Items.Mordeak_AlibiSpoofProgram_Legendary");

      // Bonus quickhack components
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

    let completeMsg = (unlockedByNix
      ? this.GetLocalizedOrFallback(
          n"mordeak_net_sms_nix_unlocked",
          "[Nix]: Good news, V — brute-force run just popped the NetWatch cipher. Pushing the unlock code to your Mordeak Technica Net Deck now, so you're cleared to install and use it at any ripperdoc. Pulled a few high-tier daemons (Chrome Tax, Friction Burn, Alibi Spoof) from the dump too. Upgrade it through Tier 5 to unlock Total System Control."
        )
      : this.GetLocalizedOrFallback(
          n"mordeak_net_sms_complete",
          "[Nix]: Boom — unlock code extracted and H11's subnet just went quiet. Your Mordeak Technica Net Deck is decrypted and ready to install at any ripperdoc, plus I scraped their high-tier daemons (Chrome Tax, Friction Burn, Alibi Spoof) out of the van's buffer. Upgrade the deck through Tier 5 to unlock Total System Control."
        )) + "\n[QUEST COMPLETE - DARK RELAY: Net Deck firmware is unlocked and ready to install at any ripperdoc. No further quest steps from Nix.]";
    this.SendNixText(completeMsg);
    this.ShowQuickFeedback(
      unlockedByNix
        ? "NET DECK UNLOCKED — Nix cracked the NetWatch cipher; ready to install at any ripperdoc."
        : "NET DECK UNLOCKED — Decryption code extracted from NetWatch surveillance van."
    );
    FTLog("[NetDeckQuest] Dark Relay complete — Net Deck firmware unlocked.");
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
      return new Vector4(-1368.7933, 1888.0337, 18.148224, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func GetServerRackPosition() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.NetDeck.serverRackPosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-1365.2, 1888.0337, 18.148224, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func UpdateActiveMappin() -> Void {
    switch this.m_phase {
      case MordeakNetQuestPhase.InfiltrateWarehouse:
        this.RegisterMappinAt(this.GetWarehousePosition(), gamedataMappinVariant.ExclamationMarkVariant);
        break;
      case MordeakNetQuestPhase.LootBossDeck:
        let lootPos = IsDefined(this.m_commanderNPC) ? this.m_commanderNPC.GetWorldPosition() : this.GetServerRackPosition();
        this.RegisterMappinAt(lootPos, gamedataMappinVariant.RetrievingVariant);
        break;
      case MordeakNetQuestPhase.HackVanAccessPoint:
        let apSys = MordeakVanAccessPointSystem.Get(this.GetGameInstance());
        let apPos = IsDefined(apSys) ? apSys.GetAccessPointPosition() : this.GetServerRackPosition();
        if apPos.X == 0.0 && apPos.Y == 0.0 && apPos.Z == 0.0 {
          apPos = this.GetServerRackPosition();
        }
        this.RegisterMappinAt(apPos, gamedataMappinVariant.ExclamationMarkVariant);
        break;
      default:
        this.UnregisterActiveMappin();
        break;
    }
  }

  private func SyncStage3MappinToLiveSocket() -> Void {
    let apSys = MordeakVanAccessPointSystem.Get(this.GetGameInstance());
    if !IsDefined(apSys) {
      return;
    }
    let livePos = apSys.GetAccessPointPosition();
    if livePos.X == 0.0 && livePos.Y == 0.0 && livePos.Z == 0.0 {
      return;
    }
    if !this.m_hasMappin || Vector4.Distance(livePos, this.m_activeMappinPos) > 0.15 {
      this.RegisterMappinAt(livePos, gamedataMappinVariant.ExclamationMarkVariant);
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
    switch this.m_phase {
      case MordeakNetQuestPhase.InfiltrateWarehouse:
        return MordeakQuestMappinScriptData.Create(
          n"mordeak_net_quest_name",
          "Dark Relay",
          n"mordeak_jq_net_infiltrate",
          "Investigate the NetWatch surveillance van spying on Megabuilding H11 and neutralize the agents."
        );
      case MordeakNetQuestPhase.LootBossDeck:
        return MordeakQuestMappinScriptData.Create(
          n"mordeak_net_quest_name",
          "Dark Relay",
          n"mordeak_jq_net_crack_terminal",
          "Loot the locked Mordeak Technica Net Deck from the NetWatch Senior Netrunner's body."
        );
      case MordeakNetQuestPhase.HackVanAccessPoint:
        return MordeakQuestMappinScriptData.Create(
          n"mordeak_net_quest_name",
          "Dark Relay",
          n"mordeak_jq_net_loot_rack",
          "Jack into the NetWatch van's Access Point and hack it to pull the Net Deck unlock code."
        );
      default:
        return MordeakQuestMappinScriptData.Create(
          n"mordeak_net_quest_name",
          "Dark Relay",
          n"mordeak_net_quest_desc",
          "Investigate the NetWatch surveillance van spying on Megabuilding H11."
        );
    }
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
    FTLog("[NetDeckQuest] " + message);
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
          "[Nix]: Investigate the NetWatch surveillance van spying on Megabuilding H11 in Northside and neutralize their detail."
        ) + "\n[OBJECTIVE: Head to the NetWatch surveillance van in Northside (near Megabuilding H11) and neutralize their 4-agent crew.]";
      case MordeakNetQuestPhase.LootBossDeck:
        return this.GetLocalizedOrFallback(
          n"mordeak_net_sms_cleared",
          "[Nix]: Loot the locked Mordeak Technica Net Deck off the NetWatch Senior Netrunner's body, then hack the van's Access Point for the unlock code."
        ) + "\n[OBJECTIVE: Loot the locked Mordeak Technica Net Deck off the NetWatch Senior Netrunner's body.]";
      case MordeakNetQuestPhase.HackVanAccessPoint:
        return this.GetLocalizedOrFallback(
          n"mordeak_net_sms_cracked",
          "[Nix]: Jack into the Access Point inside the open side bay of the NetWatch surveillance van and hack it to pull the Net Deck unlock code."
        ) + "\n[OBJECTIVE: Jack into the Access Point inside the NetWatch van's open side bay and breach its ICE for the unlock code.]";
      case MordeakNetQuestPhase.WaitingForNixDecrypt:
        let remHrs = this.GetRemainingDecryptHours();
        return "[Nix]: Still brute-forcing that NetWatch cipher at the Afterlife, V — about " + IntToString(remHrs) + "h left before I can push the unlock code to your Net Deck.\n[OBJECTIVE: Wait/skip time (~" + IntToString(remHrs) + "h remaining) for Nix to finish decrypting your Net Deck.]";
      case MordeakNetQuestPhase.Complete:
        return "[Nix]: Dark Relay complete. Your Mordeak Technica Net Deck firmware is unlocked and ready to install at any ripperdoc (upgrade through Tier 5 for Total System Control).\n[QUEST COMPLETE - DARK RELAY: No further quest steps from Nix.]";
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

// ==============================================================================
// BOSS SKULL INDICATOR HOOK
// Displays Cyberpunk's floating skull icon (m_levelIcon) over our Boss NetWatch
// Senior Netrunner (and Black Deck Boss target) alongside their Boss health bar.
// ==============================================================================

@wrapMethod(StealthMappinController)
protected cb func OnUpdate() -> Bool {
  let result = wrappedMethod();
  if IsDefined(this.m_ownerNPC) {
    let recID = this.m_ownerNPC.GetRecordID();
    if recID == t"Character.Mordeak_NetDeck_NetWatchCommander" || recID == t"Character.Mordeak_BlackDeck_Target" {
      let showBossSkull = !this.m_statusEffectShowing && !this.m_detectionVisible;
      inkImageRef.SetVisible(this.m_levelIcon, showBossSkull);
    }
  }
  return result;
}
