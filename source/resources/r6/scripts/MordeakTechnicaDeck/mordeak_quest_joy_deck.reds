// Mordeak Technica - "Valued Customer" Joy Deck Quest System
// Tracks DollChip installation (or direct start when DollChip requirement is disabled),
// waits 3 in-game days via native TimeSystem + DelaySystem (works across time skips
// and save/load via QuestsSystem facts), notifies V, places a world Mappin at V's
// H10 apartment, and awards Items.Mordeak_JoyDeck + 500 Eddies + Street Cred XP on arrival.

module MordeakTechnica.Quests.JoyDeck

import MordeakTechnica.Settings.*
import MordeakTechnica.Decks.JoyRipper.*
import MordeakTechnica.Phone.*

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
  private let m_questData: ref<JoyDeckQuestData>;
  private let m_tickDelayID: DelayID;
  private let m_packageMappinID: NewMappinID;
  private let m_hasMappin: Bool;
  private let m_isAttached: Bool;

  public static func Get(game: GameInstance) -> ref<MordeakJoyDeckQuest> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.JoyDeck.MordeakJoyDeckQuest") as MordeakJoyDeckQuest;
  }

  private func OnAttach() -> Void {
    this.m_isAttached = true;
    this.m_hasMappin = false;

    this.m_questData = new JoyDeckQuestData();
    this.m_questData.questID = "mordeak_joy_deck_quest_01";
    this.m_questData.questName = "Valued Customer";
    this.m_questData.phase = MordeakJoyQuestPhase.Inactive;
    this.m_questData.dollChipInstallDay = -1;
    this.m_questData.dispatchTotalHour = -1;
    this.m_questData.questComplete = false;

    this.LoadStateFromFacts();

    // Restore H10 mappin if save loaded while package is waiting for pickup
    if Equals(this.m_questData.phase, MordeakJoyQuestPhase.PackageAvailable) {
      this.RegisterPackageMappin();
    }

    if !this.m_questData.questComplete {
      this.ScheduleNextTick();
    }
  }

  private func OnDetach() -> Void {
    this.m_isAttached = false;
    this.CancelTick();
    this.UnregisterPackageMappin();
  }

  // ============================================================================
  // STATE PERSISTENCE (QuestsSystem Facts)
  // ============================================================================

  private func LoadStateFromFacts() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    let phaseInt = quests.GetFact(n"mordeak_qc_phase");
    this.m_questData.phase = IntEnum<MordeakJoyQuestPhase>(phaseInt);
    this.m_questData.dollChipInstallDay = quests.GetFact(n"mordeak_qc_install_day");
    this.m_questData.dispatchTotalHour = quests.GetFact(n"mordeak_qc_dispatch_hour");
    this.m_questData.questComplete = Equals(this.m_questData.phase, MordeakJoyQuestPhase.Complete);
  }

  private func SaveStateToFacts() -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    quests.SetFact(n"mordeak_qc_phase", EnumInt(this.m_questData.phase));
    quests.SetFact(n"mordeak_qc_install_day", this.m_questData.dollChipInstallDay);
    quests.SetFact(n"mordeak_qc_dispatch_hour", this.m_questData.dispatchTotalHour);
  }

  // ============================================================================
  // TICK LOOP (Handles DollChip detection, 3-day wait, 2h courier, H10 pickup)
  // ============================================================================

  private func ScheduleNextTick() -> Void {
    if !this.m_isAttached || this.m_questData.questComplete {
      return;
    }

    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      this.m_tickDelayID = delaySys.DelayCallback(MordeakQuestTickCallback.Create(this), 5.0, false);
    }
  }

  private func CancelTick() -> Void {
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.CancelCallback(this.m_tickDelayID);
    }
  }

  public func OnTick() -> Void {
    if !this.m_isAttached || this.m_questData.questComplete {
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
        this.CheckTriggerDelay();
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
    let requireDollChip = !IsDefined(settings) || (settings.enforceRequirements && settings.enableDollChipIntegration);

    if !requireDollChip || this.HasDollChip(player) {
      let currentDay = this.GetCurrentGameDay();
      this.m_questData.dollChipInstallDay = currentDay;
      this.m_questData.phase = MordeakJoyQuestPhase.WaitingForTrigger;
      this.SaveStateToFacts();
      LogChannel(n"JoyDeck", "Valued Customer: DollChip detected on day " + IntToString(currentDay) + ". Waiting for trigger.");
    }
  }

  private func CheckTriggerDelay() -> Void {
    let delayDays = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.triggerDelayDays", 3);
    let elapsedDays = this.GetCurrentGameDay() - this.m_questData.dollChipInstallDay;

    if elapsedDays >= delayDays {
      this.TriggerDeliveryDispatch();
    }
  }

  private func TriggerDeliveryDispatch() -> Void {
    this.m_questData.phase = MordeakJoyQuestPhase.DeliveryInTransit;
    this.m_questData.dispatchTotalHour = this.GetCurrentTotalHours();
    this.SaveStateToFacts();

    let initialText = this.GetLocalizedOrFallback(
      n"mordeak_sms_valued_customer",
      "Valued customer. Your interest in Mordeak Technica has not gone unnoticed. A gift awaits at your residence. - MT"
    );
    this.ShowMordeakMessage(initialText);

    LogChannel(n"JoyDeck", "Valued Customer: Mordeak Courier dispatched to H10 apartment.");
  }

  private func CheckDeliveryArrival() -> Void {
    let deliveryHours = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.deliveryDelayHours", 2);
    let elapsedHours = this.GetCurrentTotalHours() - this.m_questData.dispatchTotalHour;

    if elapsedHours >= deliveryHours {
      this.MakePackageAvailableAtH10();
    }
  }

  private func MakePackageAvailableAtH10() -> Void {
    this.m_questData.phase = MordeakJoyQuestPhase.PackageAvailable;
    this.SaveStateToFacts();
    this.RegisterPackageMappin();

    let arrivedText = this.GetLocalizedOrFallback(
      n"mordeak_sms_package_arrived",
      "Your package has arrived. Check your H10 apartment."
    );
    this.ShowMordeakMessage(arrivedText);

    LogChannel(n"JoyDeck", "Valued Customer: Package available at H10 apartment.");
  }

  private func CheckPlayerPickupAtH10(player: wref<PlayerPuppet>) -> Void {
    let h10Pos = this.GetH10Position();
    let pickupRadius = TweakDBInterface.GetFloat(t"MordeakTechnica.Quest.ValuedCustomer.pickupRadius", 2.5);
    if pickupRadius < 2.0 {
      pickupRadius = 2.5;
    }

    let dist = Vector4.Distance(player.GetWorldPosition(), h10Pos);
    if dist <= pickupRadius {
      this.CompleteQuest(player);
    }
  }

  public func CompleteQuest(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) || this.m_questData.questComplete {
      return;
    }

    let game = this.GetGameInstance();
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      // Grant Joy Deck cyberware item
      let deckID = ItemID.FromTDBID(t"Items.Mordeak_JoyDeck");
      if ts.GetItemQuantity(player, deckID) <= 0 {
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

    this.m_questData.phase = MordeakJoyQuestPhase.Complete;
    this.m_questData.questComplete = true;
    this.SaveStateToFacts();

    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      quests.SetFact(n"mordeak_joy_deck_unlocked", 1);
    }

    let completionText = this.GetLocalizedOrFallback(
      n"mordeak_sms_quest_complete",
      "Welcome to the Joyware family. Use your gift wisely. - Mordeak Technica"
    );
    this.ShowMordeakMessage(completionText);

    // If V already earned Negotiable Affection Bed Cred tiers, send a Mordeak reminder text to visit a ripperdoc
    let settings = MordeakDeckSettings.Get(game);
    let joyRipper = JoyDeckRipperSystem.Get(game);
    if IsDefined(joyRipper) && joyRipper.IsBedCredUpgradeGateActive() && (!IsDefined(settings) || settings.autoUnlockLevels) {
      joyRipper.CheckAndSendUpgradeReminder(player, true);
    }

    LogChannel(n"JoyDeck", "Valued Customer: Quest Complete — Joy Deck & 500 Eddies delivered.");
  }

  // ============================================================================
  // MAPPIN, TIME & INVENTORY HELPERS
  // ============================================================================

  private func GetH10Position() -> Vector4 {
    let v3 = FromVariant<Vector3>(TweakDBInterface.GetFlat(t"MordeakTechnica.Quest.ValuedCustomer.h10PrimaryPosition"));
    if v3.X == 0.0 && v3.Y == 0.0 && v3.Z == 0.0 {
      return new Vector4(-878.5, 249.3, 28.5, 1.0);
    }
    return new Vector4(v3.X, v3.Y, v3.Z, 1.0);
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
    data.variant = gamedataMappinVariant.CustomPositionVariant;
    data.visibleThroughWalls = true;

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
    let game = this.GetGameInstance();

    // Check companion mod quest fact first
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) && quests.GetFact(n"mordeak_dollchip_installed") > 0 {
      return true;
    }

    // Check player inventory/cyberware for DollChip item IDs
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(ts) {
      if ts.GetItemQuantity(player, ItemID.FromTDBID(t"Cyberware.mordeak_dollchip")) > 0 {
        return true;
      }
      if ts.GetItemQuantity(player, ItemID.FromTDBID(t"Items.mordeak_dollchip")) > 0 {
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

  public func GetQuestPhase() -> MordeakJoyQuestPhase {
    return this.m_questData.phase;
  }

  public func GetQuestData() -> ref<JoyDeckQuestData> {
    return this.m_questData;
  }

  public func IsQuestComplete() -> Bool {
    return this.m_questData.questComplete;
  }

  public func GetDaysUntilTrigger() -> Int32 {
    if Equals(this.m_questData.phase, MordeakJoyQuestPhase.WaitingForTrigger) {
      let delayDays = TweakDBInterface.GetInt(t"MordeakTechnica.Quest.ValuedCustomer.triggerDelayDays", 3);
      let remaining = delayDays - (this.GetCurrentGameDay() - this.m_questData.dollChipInstallDay);
      return remaining > 0 ? remaining : 0;
    }
    return 0;
  }
}
