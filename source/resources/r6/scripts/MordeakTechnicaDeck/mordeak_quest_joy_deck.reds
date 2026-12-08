// Mordeak Technica - "Valued Customer" Joy Deck Quest System
// Tracks DollChip installation (or direct start when DollChip requirement is disabled),
// waits 1.5 in-game days (36h) via native TimeSystem + DelaySystem (works across time skips
// and save/load via QuestsSystem facts), notifies V, places a Courier Mappin and 3D parcel
// box (via Codeware StaticEntitySystem) at V's H10 apartment with a native [F] Open Parcel
// interaction prompt, removes the box when opened, and awards Items.Mordeak_JoyDeck + 500 Eddies + Street Cred XP.

module MordeakTechnica.Quests.JoyDeck

import MordeakTechnica.Settings.*
import MordeakTechnica.Decks.JoyRipper.*
import MordeakTechnica.Phone.*
import MordeakTechnica.Quests.Parcel.*
import MordeakTechnica.Quests.Journal.*

public class MordeakJoyParcelOpenDelegate extends MordeakParcelOpenDelegate {
  private let m_quest: wref<MordeakJoyDeckQuest>;

  public static func Create(questSys: ref<MordeakJoyDeckQuest>) -> ref<MordeakJoyParcelOpenDelegate> {
    let d = new MordeakJoyParcelOpenDelegate();
    d.m_quest = questSys;
    return d;
  }

  public func OnParcelOpened(player: wref<PlayerPuppet>) -> Void {
    if IsDefined(this.m_quest) {
      this.m_quest.OnParcelOpened(player);
    }
  }
}

// ==============================================================================
// QUEST PHASE ENUM (Persisted as Int32 in QuestsSystem fact "mordeak_qc_phase")
// ==============================================================================

public enum MordeakJoyQuestPhase {
  Inactive = 0,
  WaitingForTrigger = 1,
  DeliveryInTransit = 2,
  PackageAvailable = 3,
  Complete = 4
}

// ==============================================================================
// DATA CLASS
// ==============================================================================

public class JoyDeckQuestData {
  public let questID: String;
  public let questName: String;
  public let phase: MordeakJoyQuestPhase;
  public let dollChipInstallDay: Int32;
  public let dollChipInstallTotalHour: Int32;
  public let dispatchTotalHour: Int32;
  public let questComplete: Bool;
}

// ==============================================================================
// PERIODIC TICK CALLBACK (Lightweight 5s poll via DelaySystem)
// ==============================================================================

public class MordeakQuestTickCallback extends DelayCallback {
  private let m_quest: wref<MordeakJoyDeckQuest>;

  public static func Create(questSys: wref<MordeakJoyDeckQuest>) -> ref<MordeakQuestTickCallback> {
    let callback = new MordeakQuestTickCallback();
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
// MAIN QUEST SYSTEM
// ==============================================================================

public class MordeakJoyDeckQuest extends ScriptableSystem {
  private persistent let m_savedPhaseInt: Int32;
  private let m_questData: ref<JoyDeckQuestData>;
  private let m_tickDelayID: DelayID;
  private let m_packageMappinID: NewMappinID;
  private let m_hasMappin: Bool;
  private let m_dollChipListenerID: Uint32;
  private let m_isAttached: Bool;
  private let m_sessionLoaded: Bool;

  public static func Get(game: GameInstance) -> ref<MordeakJoyDeckQuest> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.JoyDeck.MordeakJoyDeckQuest") as MordeakJoyDeckQuest;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_sessionLoaded = false;
    this.m_hasMappin = false;
    this.m_dollChipListenerID = 0u;

    this.m_questData = new JoyDeckQuestData();
    this.m_questData.questID = "mordeak_joy_deck_quest_01";
    this.m_questData.questName = "Valued Customer";
    this.m_questData.phase = MordeakJoyQuestPhase.Inactive;
    this.m_questData.dollChipInstallDay = 0;
    this.m_questData.dollChipInstallTotalHour = 0;
    this.m_questData.dispatchTotalHour = -1;
    this.m_questData.questComplete = false;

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
    this.UnsubscribeFromDollChipFact();
    this.CancelTick();
    this.UnregisterPackageMappin();
    this.DeactivateH10Parcel();
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      this.m_sessionLoaded = false;
      return;
    }

    this.UnsubscribeFromDollChipFact();
    this.CancelTick();
    this.UnregisterPackageMappin();
    this.DeactivateH10Parcel();
    this.LoadStateFromFacts();
    this.m_sessionLoaded = true;
    this.SubscribeToDollChipFact();

    // Immediately upgrade legacy DeliveryInTransit saves so the parcel is already waiting at H10
    if Equals(this.m_questData.phase, MordeakJoyQuestPhase.DeliveryInTransit) {
      this.m_questData.phase = MordeakJoyQuestPhase.PackageAvailable;
      this.SaveStateToFacts();
    }

    // Restore H10 Courier mappin and 3D parcel box if save loaded while parcel is waiting for pickup
    if Equals(this.m_questData.phase, MordeakJoyQuestPhase.PackageAvailable) {
      this.RegisterPackageMappin();
      this.ActivateH10Parcel();
    } else {
      let parcelSys = MordeakParcelSystem.Get(this.GetGameInstance());
      if IsDefined(parcelSys) {
        parcelSys.CleanupStrayParcels();
      }
    }

    // Sync native Quest Journal entry quietly on save load
    let game = this.GetGameInstance();
    MordeakQuestJournal.SyncJoyQuest(game, EnumInt(this.m_questData.phase), false, false);

    // Sync Mordeak Technica phone SMS thread & [!] quest badge with live quest state
    let phoneSys = MordeakPhoneSystem.Get(game);
    if IsDefined(phoneSys) && (EnumInt(this.m_questData.phase) >= 2 || this.m_questData.questComplete) {
      phoneSys.SyncQuestThreadWithLiveState(
        84210701,
        EnumInt(this.m_questData.phase),
        this.GetCurrentObjectiveMessage(),
        this.m_questData.questComplete
      );
    }

    if !this.m_questData.questComplete {
      this.OnTick();
    }
  }

  // ============================================================================
  // STATE PERSISTENCE (QuestsSystem Facts + Persistent ScriptableSystem + Journal)
  // ============================================================================

  private func InferPhaseFromJournal() -> Int32 {
    let jm = GameInstance.GetJournalManager(this.GetGameInstance());
    if !IsDefined(jm) {
      return 0;
    }
    let q = "quests/side_quest/mordeak_joy_deck_quest";
    let questEntry = jm.GetEntryByString(q, "gameJournalQuest");
    if !IsDefined(questEntry) {
      return 0;
    }
    if Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Succeeded) {
      return 4;
    }
    let objEntry = jm.GetEntryByString(q + "/phases/obj_open_parcel", "gameJournalQuestObjective");
    if IsDefined(objEntry) && Equals(jm.GetEntryState(objEntry), gameJournalEntryState.Active) {
      return 3;
    }
    return 0;
  }

  private func LoadStateFromFacts() -> Void {
    let game = this.GetGameInstance();
    let quests = GameInstance.GetQuestsSystem(game);
    let factPhase = IsDefined(quests) ? quests.GetFact(n"mordeak_qc_phase") : 0;
    let persistedPhase = this.m_savedPhaseInt;
    let journalPhase = this.InferPhaseFromJournal();

    let bestPhase = factPhase;
    if persistedPhase > bestPhase && persistedPhase <= 4 {
      bestPhase = persistedPhase;
    }
    if journalPhase > bestPhase && journalPhase <= 4 {
      bestPhase = journalPhase;
    }
    if IsDefined(quests) && quests.GetFact(n"mordeak_joy_deck_unlocked") > 0 {
      bestPhase = 4;
    }

    this.m_questData.phase = IntEnum<MordeakJoyQuestPhase>(bestPhase);
    this.m_savedPhaseInt = bestPhase;
    if IsDefined(quests) {
      if factPhase != bestPhase {
        quests.SetFact(n"mordeak_qc_phase", bestPhase);
      }
      this.m_questData.dollChipInstallDay = quests.GetFact(n"mordeak_qc_install_day");
      this.m_questData.dollChipInstallTotalHour = quests.GetFact(n"mordeak_qc_install_hour");
      if this.m_questData.dollChipInstallTotalHour <= 0 && this.m_questData.dollChipInstallDay > 0 {
        this.m_questData.dollChipInstallTotalHour = this.m_questData.dollChipInstallDay * 24;
      }
      this.m_questData.dispatchTotalHour = quests.GetFact(n"mordeak_qc_dispatch_hour");
    }
    this.m_questData.questComplete = Equals(this.m_questData.phase, MordeakJoyQuestPhase.Complete);
  }

  private func SaveStateToFacts() -> Void {
    this.m_savedPhaseInt = EnumInt(this.m_questData.phase);
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    quests.SetFact(n"mordeak_qc_phase", EnumInt(this.m_questData.phase));
    quests.SetFact(n"mordeak_qc_install_day", this.m_questData.dollChipInstallDay);
    quests.SetFact(n"mordeak_qc_install_hour", this.m_questData.dollChipInstallTotalHour);
    quests.SetFact(n"mordeak_qc_dispatch_hour", this.m_questData.dispatchTotalHour);
  }

  // ============================================================================
  // TICK LOOP (Handles DollChip detection, 36h / 1.5-day wait, 2h courier, H10 pickup)
  // ============================================================================

  private func ScheduleNextTick() -> Void {
    if !this.m_isAttached || this.m_questData.questComplete {
      return;
    }

    let interval = Equals(this.m_questData.phase, MordeakJoyQuestPhase.PackageAvailable) ? 1.0 : 5.0;
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      this.m_tickDelayID = delaySys.DelayCallback(MordeakQuestTickCallback.Create(this), interval, false);
    }
  }

  private func CancelTick() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_tickDelayID);
    }
  }

  public func OnTick() -> Void {
    if !this.m_isAttached || !this.m_sessionLoaded || this.m_questData.questComplete {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.enableQuestIntegration) {
      this.ScheduleNextTick();
      return;
    }

    let player = GetPlayer(game);
    if !IsDefined(player) {
      this.ScheduleNextTick();
      return;
    }

    switch this.m_questData.phase {
      case MordeakJoyQuestPhase.Inactive:
        this.CheckForDollChipInstallation(player);
        break;
      case MordeakJoyQuestPhase.WaitingForTrigger:
        this.CheckTriggerDelay(player);
        break;
      case MordeakJoyQuestPhase.DeliveryInTransit:
        this.CheckDeliveryArrival();
        break;
      case MordeakJoyQuestPhase.PackageAvailable:
        this.CheckPlayerPickupAtH10(player);
        break;
      default:
        break;
    }

    if !this.m_questData.questComplete {
      this.ScheduleNextTick();
    }
  }

  // ============================================================================
  // PHASE TRANSITIONS
  // ============================================================================

  private func CheckForDollChipInstallation(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && settings.unlockAnyQuestAnyOrder {
      this.TriggerDeliveryDispatch();
      return;
    }

    let requireDollChip = !IsDefined(settings) || (settings.enforceRequirements && settings.enableDollChipIntegration);

    if !requireDollChip || this.HasDollChip(player) {
      let currentDay = this.GetCurrentGameDay();
      let currentTotalHours = this.GetCurrentTotalHours();
      this.m_questData.dollChipInstallDay = currentDay;
      this.m_questData.dollChipInstallTotalHour = currentTotalHours;
      this.m_questData.phase = MordeakJoyQuestPhase.WaitingForTrigger;
      this.SaveStateToFacts();
      FTLog("[JoyDeck] Valued Customer: DollChip detected at hour " + IntToString(currentTotalHours) + " (day " + IntToString(currentDay) + "). Waiting 36h (1.5 days) for trigger.");
    }
  }

  private func SubscribeToDollChipFact() -> Void {
    if this.m_dollChipListenerID != 0u {
      return;
    }
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      this.m_dollChipListenerID = quests.RegisterListener(n"na_dollchip_equipped", this, n"OnDollChipFactChanged");
    }
  }

  private func UnsubscribeFromDollChipFact() -> Void {
    if this.m_dollChipListenerID == 0u {
      return;
    }
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.UnregisterListener(n"na_dollchip_equipped", this.m_dollChipListenerID);
    }
    this.m_dollChipListenerID = 0u;
  }

  // Fired immediately whenever DollChipFact updates "na_dollchip_equipped" (even if unequipped & re-equipped at the same ripperdoc)
  public func OnDollChipFactChanged(val: Int32) -> Void {
    if !this.m_isAttached || !this.m_sessionLoaded || this.m_questData.questComplete {
      return;
    }

    let game = this.GetGameInstance();
    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.enableQuestIntegration || settings.unlockAnyQuestAnyOrder) {
      return;
    }

    let requireDollChip = !IsDefined(settings) || (settings.enforceRequirements && settings.enableDollChipIntegration);
    if !requireDollChip {
      return;
    }

    if val <= 0 {
      if Equals(this.m_questData.phase, MordeakJoyQuestPhase.WaitingForTrigger) {
        this.ResetDollChipCountdown();
      }
    } else if Equals(this.m_questData.phase, MordeakJoyQuestPhase.Inactive) {
      let player = GetPlayer(game);
      if IsDefined(player) {
        this.CheckForDollChipInstallation(player);
      }
    }
  }

  private func ResetDollChipCountdown() -> Void {
    this.m_questData.phase = MordeakJoyQuestPhase.Inactive;
    this.m_questData.dollChipInstallDay = 0;
    this.m_questData.dollChipInstallTotalHour = 0;
    this.SaveStateToFacts();
    FTLog("[JoyDeck] Valued Customer: DollChip removed before trigger — 36h countdown reset and will start fresh once DollChip is re-equipped.");
  }

  private func CheckTriggerDelay(player: wref<PlayerPuppet>) -> Void {
    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && settings.unlockAnyQuestAnyOrder {
      this.TriggerDeliveryDispatch();
      return;
    }

    // Stop and reset the countdown if the DollChip was removed/unequipped before the text fires
    let requireDollChip = !IsDefined(settings) || (settings.enforceRequirements && settings.enableDollChipIntegration);
    if requireDollChip && !this.HasDollChip(player) {
      this.ResetDollChipCountdown();
      return;
    }

    let delayHours = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.triggerDelayHours", 36);
    let elapsedHours = this.GetCurrentTotalHours() - this.m_questData.dollChipInstallTotalHour;

    if elapsedHours >= delayHours {
      this.TriggerDeliveryDispatch();
    }
  }

  public func ForceStartForTesting() -> Void {
    this.CancelTick();
    this.UnregisterPackageMappin();
    this.m_questData.questComplete = false;
    this.m_questData.phase = MordeakJoyQuestPhase.Inactive;
    this.m_savedPhaseInt = 0;
    this.m_sessionLoaded = true;
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_joy_deck_unlocked", 0);
    }
    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.ResetContactHistoryForTesting(84210701);
    }
    this.SaveStateToFacts();
    this.TriggerDeliveryDispatch();
    this.ScheduleNextTick();
  }

  private func TriggerDeliveryDispatch() -> Void {
    // Parcel is waiting at H10 immediately as soon as the Valued Customer text arrives
    this.m_questData.phase = MordeakJoyQuestPhase.PackageAvailable;
    this.m_questData.dispatchTotalHour = this.GetCurrentTotalHours();
    this.SaveStateToFacts();
    this.RegisterPackageMappin();
    this.ActivateH10Parcel();
    MordeakQuestJournal.SyncJoyQuest(this.GetGameInstance(), EnumInt(this.m_questData.phase), true, true);

    let initialText = this.GetLocalizedOrFallback(
      n"mordeak_sms_valued_customer",
      "Valued customer. Your interest in Mordeak Technica has not gone unnoticed. A gift awaits at your residence. - MT"
    ) + "\n[OBJECTIVE: Open the Mordeak Technica parcel inside your Megabuilding H10 apartment to claim your Tier 1 Joy Deck.]";
    this.ShowMordeakMessage(initialText);

    FTLog("[JoyDeck] Valued Customer: 3D parcel placed at Megabuilding H10 apartment.");
  }

  private func CheckDeliveryArrival() -> Void {
    // Legacy DeliveryInTransit saves promote immediately to PackageAvailable
    this.m_questData.phase = MordeakJoyQuestPhase.PackageAvailable;
    this.SaveStateToFacts();
    this.RegisterPackageMappin();
    this.ActivateH10Parcel();
    MordeakQuestJournal.SyncJoyQuest(this.GetGameInstance(), EnumInt(this.m_questData.phase), true, true);
  }

  private func PlayerOwnsAnyJoyDeck(player: wref<PlayerPuppet>) -> Bool {
    if !IsDefined(player) {
      return false;
    }
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if !IsDefined(ts) {
      return false;
    }
    let ownedDecks: array<wref<gameItemData>>;
    ts.GetItemListByTag(player, n"JoyDeck", ownedDecks);
    if ArraySize(ownedDecks) > 0 {
      return true;
    }
    return ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.Mordeak_JoyDeck")) > 0;
  }

  private func CheckPlayerPickupAtH10(player: wref<PlayerPuppet>) -> Void {
    let game = this.GetGameInstance();

    if this.PlayerOwnsAnyJoyDeck(player) {
      this.CompleteQuest(player);
      return;
    }

    // Ensure the Codeware 3D parcel & [F] Open Parcel interaction hub stay active until opened
    let parcelSys = MordeakParcelSystem.Get(game);
    if IsDefined(parcelSys) && !parcelSys.IsActive() {
      this.ActivateH10Parcel();
    }
  }

  public func OnParcelOpened(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) || this.m_questData.questComplete {
      return;
    }

    let game = this.GetGameInstance();
    let uiSys = GameInstance.GetUISystem(game);
    if IsDefined(uiSys) {
      let shardEvt = new NotifyShardRead();
      shardEvt.title = this.GetLocalizedOrFallback(
        n"mordeak_quest_package_name",
        "Mordeak Technica Gift Package"
      );
      shardEvt.text = "VALUED CUSTOMER DELIVERY // COURIER MANIFEST\n\nRecipient: V — Megabuilding H10, Apt. 0716\nContents: Mordeak Technica Joy Deck (Tier 1) + 500 Eurodollars\n\nDiscretion is our specialty. Visit any supported ripperdoc to install your new hardware and flash higher firmware tiers as your reputation grows.\n\n— Mordeak Technica Client Relations";
      uiSys.QueueEvent(shardEvt);
    }

    this.CompleteQuest(player);
  }

  public func CompleteQuest(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) || this.m_questData.questComplete {
      return;
    }

    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      // Grant Joy Deck cyberware item (only if V does not already own/equip any Joy Deck tier)
      let deckID = ItemID.FromTDBID(t"Items.Mordeak_JoyDeck");
      if !this.PlayerOwnsAnyJoyDeck(player) {
        ts.GiveItem(player, deckID, 1);
      }

      // Grant Eddie reward
      let eddies = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.rewardEddies", 500);
      if eddies > 0 {
        ts.GiveItem(player, MarketSystem.Money(), eddies);
      }
    }

    // Grant Street Cred XP
    let devData = PlayerDevelopmentSystem.GetData(player);
    if IsDefined(devData) {
      let streetCredXP = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.rewardStreetCredXP", 100);
      if streetCredXP > 0 {
        devData.AddExperience(streetCredXP, gamedataProficiencyType.StreetCred, telemetryLevelGainReason.Gameplay);
      }
    }

    this.UnregisterPackageMappin();
    this.DeactivateH10Parcel();

    this.m_questData.phase = MordeakJoyQuestPhase.Complete;
    this.m_questData.questComplete = true;
    this.SaveStateToFacts();
    MordeakQuestJournal.SyncJoyQuest(game, EnumInt(this.m_questData.phase), true, false);

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_joy_deck_unlocked", 1);
    }

    let completionText = this.GetLocalizedOrFallback(
      n"mordeak_sms_quest_complete",
      "Welcome to the Joyware family. Use your gift wisely. - Mordeak Technica"
    ) + "\n[QUEST COMPLETE - VALUED CUSTOMER: Tier 1 Joy Deck & 500 Eddies claimed. No further quest steps here — install at any ripperdoc and upgrade through Tier 5 as your Bed Cred grows.]";
    this.ShowMordeakMessage(completionText);

    // If V already earned Negotiable Affection Bed Cred tiers, send a Mordeak reminder text to visit a ripperdoc
    let settings = MordeakDeckSettings.Get(game);
    let joyRipper = JoyDeckRipperSystem.Get(game);
    if IsDefined(joyRipper) && joyRipper.IsBedCredUpgradeGateActive() && (!IsDefined(settings) || settings.autoUnlockLevels) {
      joyRipper.CheckAndSendUpgradeReminder(player, true);
    }

    FTLog("[JoyDeck] Valued Customer: Quest Complete — Joy Deck & 500 Eddies delivered.");
  }

  // ============================================================================
  // MAPPIN, TIME & INVENTORY HELPERS
  // ============================================================================

  private func GetH10Position() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.ValuedCustomer.h10PrimaryPosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-1378.94, 1272.60, 123.06, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
  }

  private func ActivateH10Parcel() -> Void {
    let parcelSys = MordeakParcelSystem.Get(this.GetGameInstance());
    if !IsDefined(parcelSys) {
      return;
    }

    let h10Pos = this.GetH10Position();
    let yaw = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.ValuedCustomer.parcelYaw", 25.0);
    let pickupRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.ValuedCustomer.pickupRadius", 2.2);
    let hubTitle = this.GetLocalizedOrFallback(
      n"mordeak_quest_package_name",
      "Mordeak Technica Gift Package"
    );

    parcelSys.ActivateParcel(
      h10Pos,
      yaw,
      pickupRadius,
      hubTitle,
      "Open Parcel",
      MordeakJoyParcelOpenDelegate.Create(this)
    );
  }

  private func DeactivateH10Parcel() -> Void {
    let parcelSys = MordeakParcelSystem.Get(this.GetGameInstance());
    if IsDefined(parcelSys) {
      parcelSys.DeactivateParcel();
    }
  }

  private func RegisterPackageMappin() -> Void {
    if this.m_hasMappin {
      return;
    }

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if !IsDefined(mappinSys) {
      return;
    }

    let data: MappinData;
    data.mappinType = t"Mappins.DefaultStaticMappin";
    data.variant = gamedataMappinVariant.CourierVariant;
    data.visibleThroughWalls = true;
    data.scriptData = MordeakQuestMappinScriptData.Create(
      n"mordeak_quest_valued_customer_name",
      "Valued Customer",
      n"mordeak_jq_joy_open_parcel",
      "Open the Mordeak Technica parcel at your Megabuilding H10 apartment."
    );

    this.m_packageMappinID = mappinSys.RegisterMappin(data, this.GetH10Position());
    this.m_hasMappin = true;
  }

  private func UnregisterPackageMappin() -> Void {
    if !this.m_hasMappin {
      return;
    }

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if IsDefined(mappinSys) {
      mappinSys.UnregisterMappin(this.m_packageMappinID);
    }
    this.m_hasMappin = false;
  }

  private func HasDollChip(player: wref<PlayerPuppet>) -> Bool {
    if !IsDefined(player) {
      return false;
    }

    // 1. Check equipped SystemReplacementCW slots directly for all 12 DollChip.DollChip* TDBIDs
    // (Matches DollChipFact.GetTier(player) > 0 — returns false immediately once unequipped)
    let dollChipTiers: array<TweakDBID> = [
      t"DollChip.DollChip",
      t"DollChip.DollChipCommon",
      t"DollChip.DollChipCommonPlus",
      t"DollChip.DollChipUncommon",
      t"DollChip.DollChipUncommonPlus",
      t"DollChip.DollChipRare",
      t"DollChip.DollChipRarePlus",
      t"DollChip.DollChipEpic",
      t"DollChip.DollChipEpicPlus",
      t"DollChip.DollChipLegendary",
      t"DollChip.DollChipLegendaryPlus",
      t"DollChip.DollChipLegendaryPlusPlus"
    ];

    let eqData = EquipmentSystem.GetData(player);
    if IsDefined(eqData) {
      let slotCount = eqData.GetNumberOfSlots(gamedataEquipmentArea.SystemReplacementCW, true);
      let slotIdx = 0;
      while slotIdx < slotCount {
        let equippedItem = eqData.GetItemInEquipSlot(gamedataEquipmentArea.SystemReplacementCW, slotIdx);
        if ItemID.IsValid(equippedItem) {
          if ArrayFindFirst(dollChipTiers, ItemID.GetTDBID(equippedItem)) >= 0 {
            return true;
          }
        }
        slotIdx += 1;
      }
      // EquipmentSystem is authoritative: if no DollChip is in SystemReplacementCW, it is not equipped
      return false;
    }

    // 2. Fallback live equipped facts if EquipmentSystem data isn't ready yet
    // (Do NOT check na_dollchip_highest_tier or backpack inventory, which remain set after unequipping)
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if IsDefined(quests) {
      if quests.GetFact(n"na_dollchip_equipped") > 0
        || quests.GetFact(n"mordeak_dollchip_equipped") > 0 {
        return true;
      }
    }

    return false;
  }

  private func GetCurrentGameDay() -> Int32 {
    let now = GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTime();
    return GameTime.Days(now);
  }

  private func GetCurrentTotalHours() -> Int32 {
    let now = GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTime();
    return (GameTime.Days(now) * 24) + GameTime.Hours(now);
  }

  private func GetLocalizedOrFallback(key: CName, fallback: String) -> String {
    let loc = GetLocalizedTextByKey(key);
    if NotEquals(loc, "") {
      return loc;
    }
    return fallback;
  }

  private func ShowMordeakMessage(message: String) -> Void {
    let phoneSys = MordeakPhoneSystem.Get(this.GetGameInstance());
    if IsDefined(phoneSys) {
      phoneSys.SendMordeakSMS(message);
      return;
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 6.0;
    msg.message = "Mordeak Technica: " + message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }

  // ============================================================================
  // PUBLIC QUERIES
  // ============================================================================

  public func GetCurrentObjectiveMessage() -> String {
    if this.m_questData.questComplete || Equals(this.m_questData.phase, MordeakJoyQuestPhase.Complete) {
      return this.GetLocalizedOrFallback(
        n"mordeak_sms_quest_complete",
        "Welcome to the Joyware family. Use your gift wisely. - Mordeak Technica"
      ) + "\n[QUEST COMPLETE - VALUED CUSTOMER: Tier 1 Joy Deck & 500 Eddies claimed. No further quest steps here — install at any ripperdoc and upgrade through Tier 5 as your Bed Cred grows.]";
    }
    if Equals(this.m_questData.phase, MordeakJoyQuestPhase.PackageAvailable) || Equals(this.m_questData.phase, MordeakJoyQuestPhase.DeliveryInTransit) {
      return this.GetLocalizedOrFallback(
        n"mordeak_sms_valued_customer",
        "Valued customer. Your interest in Mordeak Technica has not gone unnoticed. A gift awaits at your residence. - MT"
      ) + "\n[OBJECTIVE: Open the Mordeak Technica parcel inside your Megabuilding H10 apartment to claim your Tier 1 Joy Deck.]";
    }
    return "Mordeak Technica Client Relations: No active delivery pending.";
  }

  public func GetQuestPhase() -> MordeakJoyQuestPhase {
    return this.m_questData.phase;
  }

  public func GetQuestData() -> ref<JoyDeckQuestData> {
    return this.m_questData;
  }

  public func IsQuestComplete() -> Bool {
    return this.m_questData.questComplete;
  }

  public func GetHoursUntilTrigger() -> Int32 {
    if Equals(this.m_questData.phase, MordeakJoyQuestPhase.WaitingForTrigger) {
      let delayHours = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.triggerDelayHours", 36);
      let remaining = delayHours - (this.GetCurrentTotalHours() - this.m_questData.dollChipInstallTotalHour);
      return remaining > 0 ? remaining : 0;
    }
    return 0;
  }

  public func GetDaysUntilTrigger() -> Int32 {
    let remHours = this.GetHoursUntilTrigger();
    return remHours > 0 ? (remHours + 23) / 24 : 0;
  }
}
