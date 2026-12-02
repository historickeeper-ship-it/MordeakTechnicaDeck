// Mordeak Technica Deck - Native Quest Journal Sync Helper
// Drives Cyberpunk 2077's native JournalManager entries defined in
// mordeak_technica\journal\mordeak_quests.journal (registered via ArchiveXL)
// so Valued Customer, Dark Relay, and Signal Beyond the Wall appear natively
// under Side Jobs in the Quest Journal (J) and HUD Quest Tracker.

module MordeakTechnica.Quests.Journal

public abstract class MordeakQuestJournal {

  // ============================================================================
  // LOW-LEVEL SAFE JOURNAL HELPERS
  // ============================================================================

  private static func SetState(jm: ref<JournalManager>, path: String, className: String, state: gameJournalEntryState, notify: Bool) -> Void {
    let entry = jm.GetEntryByString(path, className);
    if !IsDefined(entry) {
      return;
    }
    if Equals(jm.GetEntryState(entry), state) {
      return;
    }
    let opt = notify ? JournalNotifyOption.Notify : JournalNotifyOption.DoNotNotify;
    jm.ChangeEntryState(path, className, state, opt);
  }

  private static func ActivateQuestContainer(jm: ref<JournalManager>, questPath: String, notifyNewQuest: Bool) -> Void {
    let questEntry = jm.GetEntryByString(questPath, "gameJournalQuest");
    if !IsDefined(questEntry) {
      return;
    }
    let wasInactive = !Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Active)
                      && !Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Succeeded);
    MordeakQuestJournal.SetState(jm, questPath, "gameJournalQuest", gameJournalEntryState.Active, notifyNewQuest && wasInactive);
    MordeakQuestJournal.SetState(jm, questPath + "/description", "gameJournalQuestDescription", gameJournalEntryState.Active, false);
    MordeakQuestJournal.SetState(jm, questPath + "/phases", "gameJournalQuestPhase", gameJournalEntryState.Active, false);
  }

  private static func ActivateObjective(jm: ref<JournalManager>, objPath: String, notify: Bool, track: Bool) -> Void {
    let entry = jm.GetEntryByString(objPath, "gameJournalQuestObjective");
    if !IsDefined(entry) {
      return;
    }
    MordeakQuestJournal.SetState(jm, objPath, "gameJournalQuestObjective", gameJournalEntryState.Active, notify);
    if track {
      jm.TrackEntry(entry);
    }
  }

  private static func SucceedIfActiveOrAlways(jm: ref<JournalManager>, objPath: String, onlyIfActive: Bool) -> Void {
    let entry = jm.GetEntryByString(objPath, "gameJournalQuestObjective");
    if !IsDefined(entry) {
      return;
    }
    let cur = jm.GetEntryState(entry);
    if Equals(cur, gameJournalEntryState.Succeeded) {
      return;
    }
    if onlyIfActive && !Equals(cur, gameJournalEntryState.Active) {
      return;
    }
    jm.ChangeEntryState(objPath, "gameJournalQuestObjective", gameJournalEntryState.Succeeded, JournalNotifyOption.DoNotNotify);
  }

  private static func CompleteQuestContainer(jm: ref<JournalManager>, questPath: String, notify: Bool) -> Void {
    let questEntry = jm.GetEntryByString(questPath, "gameJournalQuest");
    if !IsDefined(questEntry) {
      return;
    }
    // If quest was never activated (e.g. player already finished before journal existed),
    // quietly activate description/phase first so Completed tab displays full details cleanly.
    if Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Inactive)
       || Equals(jm.GetEntryState(questEntry), gameJournalEntryState.Undefined) {
      jm.ChangeEntryState(questPath, "gameJournalQuest", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
      jm.ChangeEntryState(questPath + "/description", "gameJournalQuestDescription", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
      jm.ChangeEntryState(questPath + "/phases", "gameJournalQuestPhase", gameJournalEntryState.Active, JournalNotifyOption.DoNotNotify);
    }
    MordeakQuestJournal.SetState(jm, questPath + "/phases", "gameJournalQuestPhase", gameJournalEntryState.Succeeded, false);
    MordeakQuestJournal.SetState(jm, questPath, "gameJournalQuest", gameJournalEntryState.Succeeded, notify);
  }

  // ============================================================================
  // 1. JOY DECK QUEST: "Valued Customer"
  // Phase indices match MordeakJoyQuestPhase:
  //   0=Inactive, 1=WaitingForTrigger, 2=DeliveryInTransit, 3=PackageAvailable, 4=Complete
  // ============================================================================

  public static func SyncJoyQuest(game: GameInstance, phaseIndex: Int32, notify: Bool, track: Bool) -> Void {
    let jm = GameInstance.GetJournalManager(game);
    if !IsDefined(jm) {
      return;
    }
    let q = "quests/side_quest/mordeak_joy_deck_quest";
    if !IsDefined(jm.GetEntryByString(q, "gameJournalQuest")) {
      return;
    }

    if phaseIndex == 3 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, notify);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_open_parcel", notify, track);
    } else if phaseIndex == 4 {
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_open_parcel", false);
      MordeakQuestJournal.CompleteQuestContainer(jm, q, notify);
    }
  }

  // ============================================================================
  // 2. NET DECK QUEST: "Dark Relay"
  // Phase indices match MordeakNetQuestPhase:
  //   0=Inactive, 1=InfiltrateWarehouse, 2=LootBossDeck, 3=HackVanAccessPoint,
  //   4=Complete, 5=WaitingForNixDecrypt (24h fallback after failed van hack)
  // ============================================================================

  public static func ResetNetQuestForTesting(game: GameInstance) -> Void {
    let jm = GameInstance.GetJournalManager(game);
    if !IsDefined(jm) {
      return;
    }
    let q = "quests/side_quest/mordeak_net_deck_quest";
    if !IsDefined(jm.GetEntryByString(q, "gameJournalQuest")) {
      return;
    }
    MordeakQuestJournal.SetState(jm, q + "/desc_waiting_nix", "gameJournalQuestDescription", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/desc_complete_hacked", "gameJournalQuestDescription", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/desc_complete_nix", "gameJournalQuestDescription", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_infiltrate", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_crack_terminal", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_loot_rack", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_wait_nix", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases", "gameJournalQuestPhase", gameJournalEntryState.Active, false);
    MordeakQuestJournal.SetState(jm, q, "gameJournalQuest", gameJournalEntryState.Active, false);
  }

  public static func SyncNetQuest(game: GameInstance, phaseIndex: Int32, notify: Bool, track: Bool) -> Void {
    let jm = GameInstance.GetJournalManager(game);
    if !IsDefined(jm) {
      return;
    }
    let q = "quests/side_quest/mordeak_net_deck_quest";
    if !IsDefined(jm.GetEntryByString(q, "gameJournalQuest")) {
      return;
    }

    let quests = GameInstance.GetQuestsSystem(game);
    let unlockedByNix = IsDefined(quests) && quests.GetFact(n"mordeak_nd_unlocked_by_nix") > 0;

    if phaseIndex == 1 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, notify);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_infiltrate", notify, track);
    } else if phaseIndex == 2 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_infiltrate", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_crack_terminal", notify, track);
    } else if phaseIndex == 3 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_infiltrate", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_crack_terminal", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_loot_rack", notify, track);
    } else if phaseIndex == 5 {
      // Failed van hack -> mark van hack objective Failed, append Nix 24h description, activate Wait for Nix objective
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_infiltrate", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_crack_terminal", false);
      MordeakQuestJournal.SetState(jm, q + "/phases/obj_loot_rack", "gameJournalQuestObjective", gameJournalEntryState.Failed, false);
      MordeakQuestJournal.SetState(jm, q + "/desc_waiting_nix", "gameJournalQuestDescription", gameJournalEntryState.Active, false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_wait_nix", notify, track);
    } else if phaseIndex == 4 {
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_infiltrate", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_crack_terminal", false);
      if unlockedByNix {
        MordeakQuestJournal.SetState(jm, q + "/phases/obj_loot_rack", "gameJournalQuestObjective", gameJournalEntryState.Failed, false);
        MordeakQuestJournal.SetState(jm, q + "/desc_waiting_nix", "gameJournalQuestDescription", gameJournalEntryState.Active, false);
        MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_wait_nix", false);
        MordeakQuestJournal.SetState(jm, q + "/desc_complete_nix", "gameJournalQuestDescription", gameJournalEntryState.Active, false);
      } else {
        MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_loot_rack", false);
        MordeakQuestJournal.SetState(jm, q + "/desc_complete_hacked", "gameJournalQuestDescription", gameJournalEntryState.Active, false);
      }
      MordeakQuestJournal.CompleteQuestContainer(jm, q, notify);
    }
  }

  // ============================================================================
  // 3. BLACK DECK QUEST: "Signal Beyond the Wall"
  // Phase indices match MordeakBlackQuestPhase:
  //   0=Inactive, 1=Clue1_Kabuki, 2=Clue2_JigJig, 3=Clue3_SantoDomingo,
  //   4=Clue4_Pacifica, 5=HuntTarget, 6=LootTarget, 7=Complete, 8=DecodingWait
  // ============================================================================

  public static func ResetBlackQuestForTesting(game: GameInstance) -> Void {
    let jm = GameInstance.GetJournalManager(game);
    if !IsDefined(jm) {
      return;
    }
    let q = "quests/side_quest/mordeak_black_deck_quest";
    if !IsDefined(jm.GetEntryByString(q, "gameJournalQuest")) {
      return;
    }
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_decoding", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_clue1", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_clue2", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_clue3", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_clue4", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_hunt_target", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases/obj_loot_target", "gameJournalQuestObjective", gameJournalEntryState.Inactive, false);
    MordeakQuestJournal.SetState(jm, q + "/phases", "gameJournalQuestPhase", gameJournalEntryState.Active, false);
    MordeakQuestJournal.SetState(jm, q, "gameJournalQuest", gameJournalEntryState.Active, false);
  }

  public static func SyncBlackQuest(game: GameInstance, phaseIndex: Int32, notify: Bool, track: Bool) -> Void {
    let jm = GameInstance.GetJournalManager(game);
    if !IsDefined(jm) {
      return;
    }
    let q = "quests/side_quest/mordeak_black_deck_quest";
    if !IsDefined(jm.GetEntryByString(q, "gameJournalQuest")) {
      return;
    }

    if phaseIndex == 8 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, notify);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_decoding", notify, track);
    } else if phaseIndex == 1 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, notify);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_clue1", notify, track);
    } else if phaseIndex == 2 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue1", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_clue2", notify, track);
    } else if phaseIndex == 3 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue1", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue2", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_clue3", notify, track);
    } else if phaseIndex == 4 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue1", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue2", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue3", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_clue4", notify, track);
    } else if phaseIndex == 5 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue1", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue2", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue3", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue4", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_hunt_target", notify, track);
    } else if phaseIndex == 6 {
      MordeakQuestJournal.ActivateQuestContainer(jm, q, false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue1", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue2", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue3", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue4", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_hunt_target", false);
      MordeakQuestJournal.ActivateObjective(jm, q + "/phases/obj_loot_target", notify, track);
    } else if phaseIndex == 7 {
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_decoding", true);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue1", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue2", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue3", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_clue4", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_hunt_target", false);
      MordeakQuestJournal.SucceedIfActiveOrAlways(jm, q + "/phases/obj_loot_target", false);
      MordeakQuestJournal.CompleteQuestContainer(jm, q, notify);
    }
  }
}

// ==============================================================================
// CUSTOM WORLD MAP MAPPIN TOOLTIPS (Shows Quest Name & Current Objective)
// ==============================================================================

public class MordeakQuestMappinScriptData extends MappinScriptData {
  public let questTitle: String;
  public let objectiveDesc: String;

  public static func Create(
    titleKey: CName,
    titleFallback: String,
    descKey: CName,
    descFallback: String
  ) -> ref<MordeakQuestMappinScriptData> {
    let data = new MordeakQuestMappinScriptData();
    let title = GetLocalizedTextByKey(titleKey);
    data.questTitle = NotEquals(title, "") ? title : titleFallback;
    let desc = GetLocalizedTextByKey(descKey);
    data.objectiveDesc = NotEquals(desc, "") ? desc : descFallback;
    return data;
  }
}

@wrapMethod(WorldMapTooltipController)
public func SetData(const data: script_ref<WorldMapTooltipData>, menu: ref<WorldMapMenuGameController>) -> Void {
  wrappedMethod(data, menu);

  if !IsDefined(Deref(data).mappin) {
    return;
  }

  let custom = Deref(data).mappin.GetScriptData() as MordeakQuestMappinScriptData;
  if !IsDefined(custom) {
    return;
  }

  if NotEquals(custom.questTitle, "") {
    inkTextRef.SetText(this.m_titleText, custom.questTitle);
  }
  if NotEquals(custom.objectiveDesc, "") {
    inkTextRef.SetVisible(this.m_descText, true);
    inkTextRef.SetText(this.m_descText, custom.objectiveDesc);
  }
}
