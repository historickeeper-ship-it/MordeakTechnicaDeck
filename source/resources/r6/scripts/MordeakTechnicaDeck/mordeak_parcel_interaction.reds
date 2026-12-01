// Mordeak Technica - 3D Parcel Spawner & Native [F] Interaction Hub System (Codeware)
// Spawns a physical 3D cardboard parcel box via Codeware's StaticEntitySystem,
// displays a native Cyberpunk [F] "Open Parcel" choice hub when V approaches,
// handles ChoiceApply input cleanly alongside vanilla apartment interactions,
// and immediately despawns/removes the 3D box once opened.

module MordeakTechnica.Quests.Parcel

// ==============================================================================
// PARCEL OPENED DELEGATE (Decouples quest reward logic from UI/entity handling)
// ==============================================================================

public class MordeakParcelOpenDelegate extends IScriptable {
  public func OnParcelOpened(player: wref<PlayerPuppet>) -> Void {}
}

// ==============================================================================
// POLL CALLBACK & INPUT LISTENER
// ==============================================================================

public class MordeakParcelPollCallback extends DelayCallback {
  private let m_owner: wref<MordeakParcelSystem>;
  private let m_token: Int32;

  public static func Create(owner: ref<MordeakParcelSystem>, token: Int32) -> ref<MordeakParcelPollCallback> {
    let cb = new MordeakParcelPollCallback();
    cb.m_owner = owner;
    cb.m_token = token;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_owner) {
      this.m_owner.OnPoll(this.m_token);
    }
  }
}

public class MordeakParcelInputListener extends IScriptable {
  protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let parcelSys = MordeakParcelSystem.Get(GetGameInstance());
    if IsDefined(parcelSys) {
      parcelSys.OnChoiceAction(action, consumer);
    }
    return false;
  }
}

// ==============================================================================
// MAIN 3D PARCEL & INTERACTION HUB SYSTEM
// ==============================================================================

public class MordeakParcelSystem extends ScriptableSystem {
  private let m_ui: wref<InteractionUIBase>;
  private let m_bb: wref<IBlackboard>;
  private let m_defs: ref<UIInteractionsDef>;
  private let m_listener: ref<MordeakParcelInputListener>;

  private let m_active: Bool;
  private let m_shown: Bool;
  private let m_polling: Bool;
  private let m_pollToken: Int32;

  private let m_hub: ListChoiceHubData;
  private let m_position: Vector4;
  private let m_yaw: Float;
  private let m_pickupRadius: Float;
  private let m_hubTitle: String;
  private let m_choiceLabel: String;

  private let m_parcelEntityID: EntityID;
  private let m_spawnRequested: Bool;
  private let m_delegate: ref<MordeakParcelOpenDelegate>;
  private let m_lastInput: CName;

  public static func Get(game: GameInstance) -> ref<MordeakParcelSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.Parcel.MordeakParcelSystem") as MordeakParcelSystem;
  }

  public static func HubId() -> Int32 {
    return -842107;
  }

  public static func ParcelTag() -> CName {
    return n"MordeakJoyDeckParcel";
  }

  public static func ParcelTemplate() -> ResRef {
    return r"base\\items\\interactive\\containers\\int_containers_001__cardboard_box_01_j.ent";
  }

  private func EnsureBlackboard() -> Void {
    if !IsDefined(this.m_defs) {
      this.m_defs = GetAllBlackboardDefs().UIInteractions;
    }
    if !IsDefined(this.m_bb) && IsDefined(this.m_defs) {
      let bbSys = GameInstance.GetBlackboardSystem(this.GetGameInstance());
      if IsDefined(bbSys) {
        this.m_bb = bbSys.Get(this.m_defs);
      }
    }
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
    let game = this.GetGameInstance();
    this.EnsureBlackboard();

    let player = GetPlayer(game);
    if IsDefined(player) {
      this.m_listener = new MordeakParcelInputListener();
      player.RegisterInputListener(this.m_listener);
    }

    if this.m_active {
      this.StartPolling();
    }
  }

  private func OnPlayerDetach(request: ref<PlayerDetachRequest>) -> Void {
    this.HideHub();
    this.StopPolling();
    this.DespawnParcelBox();

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) && IsDefined(this.m_listener) {
      player.UnregisterInputListener(this.m_listener);
    }
    this.m_listener = null;
    this.m_bb = null;
    this.m_defs = null;
  }

  // ============================================================================
  // PUBLIC API
  // ============================================================================

  public func RegisterUI(ui: ref<InteractionUIBase>) -> Void {
    this.m_ui = ui;
  }

  public func IsShown() -> Bool {
    return this.m_shown;
  }

  public func IsActive() -> Bool {
    return this.m_active;
  }

  public func GetHub() -> ListChoiceHubData {
    return this.m_hub;
  }

  public func ActivateParcel(
    position: Vector4,
    yaw: Float,
    pickupRadius: Float,
    hubTitle: String,
    choiceLabel: String,
    delegate: ref<MordeakParcelOpenDelegate>
  ) -> Void {
    this.m_position = position;
    this.m_yaw = yaw;
    this.m_pickupRadius = pickupRadius > 1.0 ? pickupRadius : 2.2;
    this.m_hubTitle = NotEquals(hubTitle, "") ? hubTitle : "Mordeak Technica Parcel";
    this.m_choiceLabel = NotEquals(choiceLabel, "") ? choiceLabel : "Open Parcel";
    this.m_delegate = delegate;
    this.m_active = true;
    this.m_lastInput = n"None";

    this.BuildHub();

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureParcelBox(player);
    }

    this.StartPolling();
  }

  public func DeactivateParcel() -> Void {
    this.m_active = false;
    this.m_lastInput = n"None";
    this.HideHub();
    this.StopPolling();
    this.DespawnParcelBox();
    this.m_delegate = null;
  }

  public func CleanupStrayParcels() -> Void {
    this.DespawnParcelBox();
  }

  // ============================================================================
  // CODEWARE 3D PARCEL SPAWN / DESPAWN
  // ============================================================================

  private func EnsureParcelBox(player: wref<PlayerPuppet>) -> Void {
    if !this.m_active || !IsDefined(player) {
      return;
    }

    let dist = Vector4.Distance(player.GetWorldPosition(), this.m_position);
    if dist > 40.0 {
      return;
    }

    let staticSys = GameInstance.GetStaticEntitySystem();
    if !IsDefined(staticSys) || !staticSys.IsReady() {
      return;
    }

    if this.m_spawnRequested && EntityID.IsDefined(this.m_parcelEntityID) {
      if staticSys.IsSpawned(this.m_parcelEntityID) || staticSys.IsSpawning(this.m_parcelEntityID) {
        return;
      }
    }

    // Clear any stale tagged box before spawning so duplicates can never stack
    staticSys.DespawnTagged(MordeakParcelSystem.ParcelTag());

    let angles: EulerAngles;
    angles.Roll = 0.0;
    angles.Pitch = 0.0;
    angles.Yaw = this.m_yaw;

    let spec = new StaticEntitySpec();
    spec.templatePath = MordeakParcelSystem.ParcelTemplate();
    spec.position = this.m_position;
    spec.orientation = EulerAngles.ToQuat(angles);
    spec.attached = true;
    ArrayPush(spec.tags, MordeakParcelSystem.ParcelTag());

    this.m_parcelEntityID = staticSys.SpawnEntity(spec);
    if EntityID.IsDefined(this.m_parcelEntityID) {
      this.m_spawnRequested = true;
      LogChannel(n"JoyDeck", "MordeakParcelSystem: Spawned 3D parcel box via Codeware StaticEntitySystem.");
    }
  }

  private func DespawnParcelBox() -> Void {
    let staticSys = GameInstance.GetStaticEntitySystem();
    if IsDefined(staticSys) {
      if EntityID.IsDefined(this.m_parcelEntityID) {
        staticSys.DespawnEntity(this.m_parcelEntityID);
      }
      staticSys.DespawnTagged(MordeakParcelSystem.ParcelTag());
    }
    this.m_parcelEntityID = new EntityID();
    this.m_spawnRequested = false;
  }

  // ============================================================================
  // PROXIMITY POLLING (Runs only while a parcel is waiting for pickup)
  // ============================================================================

  private func StartPolling() -> Void {
    if this.m_polling {
      return;
    }
    this.m_polling = true;
    this.m_pollToken += 1;
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.DelayCallback(MordeakParcelPollCallback.Create(this, this.m_pollToken), 0.15, false);
    }
  }

  private func StopPolling() -> Void {
    this.m_polling = false;
    this.m_pollToken += 1;
  }

  public func OnPoll(token: Int32) -> Void {
    if !this.m_polling || token != this.m_pollToken || !this.m_active {
      return;
    }

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if IsDefined(player) {
      this.EnsureParcelBox(player);
      this.RefreshProximity(game, player);
    } else {
      this.HideHub();
    }

    if this.m_polling && this.m_active {
      let delaySys = GameInstance.GetDelaySystem(game);
      if IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakParcelPollCallback.Create(this, token), 0.15, false);
      }
    }
  }

  private func RefreshProximity(game: GameInstance, player: wref<PlayerPuppet>) -> Void {
    let playerPos = player.GetWorldPosition();
    let dist = Vector4.Distance(playerPos, this.m_position);
    let dz = AbsF(playerPos.Z - this.m_position.Z);
    let blocked = player.IsInCombat() || VehicleComponent.IsMountedToVehicle(game, player);

    if !blocked && dist <= this.m_pickupRadius && dz <= 1.8 {
      if !this.m_shown {
        this.ShowHub();
      } else if !this.HasNativeDialogHubs() {
        this.Highlight();
      }
    } else if this.m_shown && (blocked || dist > this.m_pickupRadius + 0.35 || dz > 2.0) {
      this.HideHub();
    }
  }

  // ============================================================================
  // NATIVE INTERACTION CHOICE HUB
  // ============================================================================

  private func BuildHub() -> Void {
    let caption: InteractionChoiceCaption;
    let iconRecord = TweakDBInterface.GetChoiceCaptionPartRecord(t"ChoiceCaptionParts.UseIcon");
    if IsDefined(iconRecord) {
      caption.AddPartFromRecord(iconRecord);
    }

    let choice: ListChoiceData;
    choice.captionParts = caption;
    choice.inputActionName = n"None";
    choice.localizedName = this.m_choiceLabel;
    ChoiceTypeWrapper.SetType(choice.type, gameinteractionsChoiceType.QuestImportant);

    let choices: array<ListChoiceData>;
    ArrayPush(choices, choice);

    let hub: ListChoiceHubData;
    hub.activityState = EVisualizerActivityState.Active;
    hub.choices = choices;
    hub.flags = IntEnum<EVisualizerDefinitionFlags>(8);
    hub.id = MordeakParcelSystem.HubId();
    hub.hubPriority = Cast<Uint8>(0);
    hub.title = this.m_hubTitle;
    this.m_hub = hub;
  }

  private func ShowHub() -> Void {
    if this.m_shown {
      return;
    }
    this.BuildHub();
    this.m_shown = true;
    this.ReloadHubs();
    if !this.HasNativeDialogHubs() {
      this.Highlight();
    }
  }

  private func HideHub() -> Void {
    if !this.m_shown {
      return;
    }
    this.m_shown = false;
    this.ReloadHubs();

    if IsDefined(this.m_bb) && IsDefined(this.m_defs) {
      if this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID) == MordeakParcelSystem.HubId() {
        let nativeHubs = this.GetNativeDialogHubs();
        if ArraySize(nativeHubs) > 0 {
          this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, nativeHubs[0].id);
          this.m_bb.SetInt(this.m_defs.SelectedIndex, 0);
        } else {
          this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, -1);
          this.m_bb.SetInt(this.m_defs.SelectedIndex, 0);
        }
      }
    }
  }

  private func ReloadHubs() -> Void {
    this.EnsureBlackboard();
    if !IsDefined(this.m_ui) || !IsDefined(this.m_bb) || !IsDefined(this.m_defs) {
      return;
    }
    let hubs = this.m_bb.GetVariant(this.m_defs.DialogChoiceHubs);
    this.m_ui.OnDialogsData(hubs);
  }

  private func Highlight() -> Void {
    this.EnsureBlackboard();
    if !this.m_shown || !IsDefined(this.m_bb) || !IsDefined(this.m_defs) {
      return;
    }
    this.m_bb.SetInt(this.m_defs.SelectedIndex, 0);
    this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, MordeakParcelSystem.HubId());
  }

  private func GetNativeDialogHubs() -> array<ListChoiceHubData> {
    this.EnsureBlackboard();
    let result: array<ListChoiceHubData>;
    if !IsDefined(this.m_bb) || !IsDefined(this.m_defs) {
      return result;
    }
    let data = FromVariant<DialogChoiceHubs>(this.m_bb.GetVariant(this.m_defs.DialogChoiceHubs));
    let i = 0;
    while i < ArraySize(data.choiceHubs) {
      if data.choiceHubs[i].id != MordeakParcelSystem.HubId() {
        ArrayPush(result, data.choiceHubs[i]);
      }
      i += 1;
    }
    return result;
  }

  private func HasNativeDialogHubs() -> Bool {
    return ArraySize(this.GetNativeDialogHubs()) > 0;
  }

  private func IsOurHubActive() -> Bool {
    if !this.m_shown {
      return false;
    }
    if !this.HasNativeDialogHubs() {
      return true;
    }
    if IsDefined(this.m_bb) && IsDefined(this.m_defs) {
      return this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID) == MordeakParcelSystem.HubId();
    }
    return false;
  }

  // ============================================================================
  // INPUT HANDLING ([F] ChoiceApply + Scroll Coexistence)
  // ============================================================================

  public func OnChoiceAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Void {
    if !this.m_shown || !this.m_active {
      this.m_lastInput = n"None";
      return;
    }

    if NotEquals(ListenerAction.GetType(action), gameinputActionType.BUTTON_PRESSED) {
      this.m_lastInput = n"None";
      return;
    }

    let actionName = ListenerAction.GetName(action);

    if Equals(actionName, n"ChoiceScrollDown") || Equals(actionName, n"ChoiceScrollUp") {
      if Equals(this.m_lastInput, actionName) {
        return;
      }
      this.m_lastInput = actionName;

      let nativeHubs = this.GetNativeDialogHubs();
      if ArraySize(nativeHubs) == 0 {
        ListenerActionConsumer.Consume(consumer);
        this.Highlight();
        return;
      }

      if IsDefined(this.m_bb) && IsDefined(this.m_defs) {
        let activeId = this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID);
        if activeId == MordeakParcelSystem.HubId() {
          // Leave our hub back to the first/last native hub
          let targetIdx = Equals(actionName, n"ChoiceScrollDown") ? 0 : ArraySize(nativeHubs) - 1;
          let targetChoice = Equals(actionName, n"ChoiceScrollDown") ? 0 : Max(ArraySize(nativeHubs[targetIdx].choices) - 1, 0);
          ListenerActionConsumer.Consume(consumer);
          this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, nativeHubs[targetIdx].id);
          this.m_bb.SetInt(this.m_defs.SelectedIndex, targetChoice);
        } else {
          // Allow scrolling onto our parcel hub from native hub boundary
          let selectedIdx = this.m_bb.GetInt(this.m_defs.SelectedIndex);
          let lastNative = nativeHubs[ArraySize(nativeHubs) - 1];
          let firstNative = nativeHubs[0];
          let atBottom = Equals(actionName, n"ChoiceScrollDown")
            && activeId == lastNative.id
            && selectedIdx >= ArraySize(lastNative.choices) - 1;
          let atTop = Equals(actionName, n"ChoiceScrollUp")
            && activeId == firstNative.id
            && selectedIdx <= 0;
          if atBottom || atTop {
            ListenerActionConsumer.Consume(consumer);
            this.Highlight();
          }
        }
      }
      return;
    }

    if Equals(actionName, n"ChoiceApply") {
      if this.IsOurHubActive() {
        ListenerActionConsumer.Consume(consumer);
        this.m_lastInput = n"None";

        let game = this.GetGameInstance();
        let player = GetPlayer(game);
        let delegate = this.m_delegate;

        // Immediately hide prompt and remove the 3D parcel box from the world
        this.DeactivateParcel();

        if IsDefined(player) {
          GameObject.PlaySoundEvent(player, n"ui_loot_take_all");
        }

        if IsDefined(delegate) {
          delegate.OnParcelOpened(player);
        }
      }
      return;
    }

    this.m_lastInput = n"None";
  }
}

// ==============================================================================
// INTERACTION UI HOOKS (Inject custom [F] Open Parcel hub cleanly)
// ==============================================================================

@wrapMethod(InteractionUIBase)
protected cb func OnInitialize() -> Bool {
  let parcelSys = MordeakParcelSystem.Get(GetGameInstance());
  if IsDefined(parcelSys) {
    parcelSys.RegisterUI(this);
  }
  return wrappedMethod();
}

@wrapMethod(InteractionUIBase)
protected cb func OnUninitialize() -> Bool {
  let parcelSys = MordeakParcelSystem.Get(GetGameInstance());
  if IsDefined(parcelSys) {
    parcelSys.RegisterUI(null);
  }
  return wrappedMethod();
}

@wrapMethod(InteractionUIBase)
protected cb func OnDialogsData(value: Variant) -> Bool {
  let parcelSys = MordeakParcelSystem.Get(GetGameInstance());
  if !IsDefined(parcelSys) || !parcelSys.IsShown() {
    return wrappedMethod(value);
  }

  parcelSys.RegisterUI(this);
  let hubs = FromVariant<DialogChoiceHubs>(value);
  let hubId = MordeakParcelSystem.HubId();
  let alreadyPresent = false;
  let i = 0;
  while i < ArraySize(hubs.choiceHubs) {
    if hubs.choiceHubs[i].id == hubId {
      alreadyPresent = true;
    }
    i += 1;
  }

  if !alreadyPresent {
    ArrayPush(hubs.choiceHubs, parcelSys.GetHub());
  }

  return wrappedMethod(ToVariant(hubs));
}

@wrapMethod(dialogWidgetGameController)
protected func OnInteractionsChanged() -> Void {
  let parcelSys = MordeakParcelSystem.Get(GetGameInstance());
  if IsDefined(parcelSys) {
    let hubId = MordeakParcelSystem.HubId();
    let i = ArraySize(this.m_data.choiceHubs) - 1;
    while i >= 0 {
      if this.m_data.choiceHubs[i].id == hubId {
        ArrayErase(this.m_data.choiceHubs, i);
      }
      i -= 1;
    }

    if parcelSys.IsShown() {
      ArrayPush(this.m_data.choiceHubs, parcelSys.GetHub());
      this.m_AreDialogsOpen = true;
      if this.m_activeHubID == -1 || this.m_activeHubID == 0 || this.m_activeHubID == hubId {
        this.m_activeHubID = hubId;
        this.m_selectedIndex = 0;
      }
    } else {
      if this.m_activeHubID == hubId {
        this.m_activeHubID = -1;
      }
      this.m_AreDialogsOpen = ArraySize(this.m_data.choiceHubs) > 0;
    }
  }
  wrappedMethod();
}
