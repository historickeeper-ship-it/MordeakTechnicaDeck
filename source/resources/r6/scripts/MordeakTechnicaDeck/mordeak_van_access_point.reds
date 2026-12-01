// Mordeak Technica - NetWatch Surveillance Van Physical Access Point & Personal Link Breach System
// Spawns a real physical Cyberpunk Access Point socket (access_point_access_point_socket_a_entropy)
// flush on the center jack panel inside the open left-side server bay of the "I Walk the Line"
// Villefort Columbus van, displays a native [F] "Jack In" prompt with the official Jack-In icon,
// triggers V's real first-person Personal Link wrist-cable jack-in animation (TogglePersonalLink /
// InitiatePersonalLinkWorkspot), launches Cyberpunk 2077's native Breach Protocol minigame to
// extract the Net Deck unlock code, and cleanly unplugs V's Personal Link wire when finished.

module MordeakTechnica.Quests.VanAccessPoint

// ==============================================================================
// DEVICE PERSONAL LINK HELPERS (Runs inside Device class for protected API access)
// ==============================================================================

@addMethod(Device)
public func MordeakDisableAllCollision() -> Void {
  let components = this.GetComponents();
  let i = 0;
  while i < ArraySize(components) {
    let physMesh = components[i] as PhysicalMeshComponent;
    let collider = components[i] as ColliderComponent;
    let simpleCollider = components[i] as SimpleColliderComponent;
    if IsDefined(physMesh) {
      physMesh.filterData = new physicsFilterData();
      physMesh.ToggleCollision(false);
    } else if IsDefined(collider) && collider.IsEnabled() {
      collider.Toggle(false);
    } else if IsDefined(simpleCollider) && simpleCollider.IsEnabled() {
      simpleCollider.Toggle(false);
    } else if (components[i].IsA(n"gameStaticAreaShapeComponent")
        || components[i].IsA(n"entDynamicActorRepellingComponent"))
      && components[i].IsEnabled() {
      components[i].Toggle(false);
    }
    i += 1;
  }
}

@addMethod(Device)
public func MordeakEnablePersonalLinkSlot() -> Void {
  let ps = this.GetDevicePS();
  if IsDefined(ps) {
    ps.SetHasPersonalLinkSlot(true);
  }
}

@addMethod(Device)
public func MordeakConnectPersonalLink(player: ref<PlayerPuppet>) -> Bool {
  if !IsDefined(player) {
    return false;
  }
  this.MordeakEnablePersonalLinkSlot();
  this.TogglePersonalLink(true, player);
  return true;
}

@addMethod(Device)
public func MordeakDisconnectPersonalLink(player: ref<PlayerPuppet>) -> Void {
  if !IsDefined(player) {
    return;
  }
  this.TogglePersonalLink(false, player);
  this.LeaveWorkspot(player);
}

// ==============================================================================
// ACCESS POINT BREACHED DELEGATE
// ==============================================================================

public class MordeakVanBreachDelegate extends IScriptable {
  public func OnVanAccessPointHacked(player: wref<PlayerPuppet>) -> Void {}
  public func OnVanAccessPointFailed(player: wref<PlayerPuppet>) -> Void {}
  public func OnVanAccessPointLockedPrompt(player: wref<PlayerPuppet>) -> Void {}
}

// ==============================================================================
// NATIVE BREACH PROTOCOL ACTION (Triggers Cyberpunk's Real Hacking Minigame)
// ==============================================================================

public class MordeakNetVanBreachAction extends PuppetAction {
  public let m_minigameDef: TweakDBID;
  public let m_networkName: String;
  public let m_entityForMinigame: wref<Entity>;
  public let m_attempt: Int32;

  public func CanPayCost(opt user: ref<GameObject>, opt checkOverclock: Bool) -> Bool {
    return true;
  }

  public func PayCost(opt checkOverclock: Bool) -> Bool {
    return true;
  }

  private func CompleteAction(gameInstance: GameInstance) -> Void {
    let requesterID: EntityID = this.GetRequesterID();
    let bbSys = GameInstance.GetBlackboardSystem(gameInstance);
    if !IsDefined(bbSys) {
      return;
    }

    let netDef = GetAllBlackboardDefs().NetworkBlackboard;
    let netBB = bbSys.Get(netDef);
    if IsDefined(netBB) {
      netBB.SetInt(netDef.DevicesCount, 1, true);
      netBB.SetBool(netDef.OfficerBreach, false, true);
      netBB.SetBool(netDef.RemoteBreach, true, true);
      netBB.SetBool(netDef.SuicideBreach, false, true);
      netBB.SetVariant(netDef.MinigameDef, ToVariant(this.m_minigameDef), true);
      netBB.SetString(netDef.NetworkName, this.m_networkName, true);
      netBB.SetEntityID(netDef.DeviceID, requesterID, true);
      netBB.SetInt(netDef.Attempt, this.m_attempt, true);
    }

    let minigameDef = GetAllBlackboardDefs().HackingMinigame;
    let minigameBB = bbSys.Get(minigameDef);
    if IsDefined(minigameBB) {
      let entityForMinigame: wref<Entity> = this.m_entityForMinigame;
      if !IsDefined(entityForMinigame) {
        entityForMinigame = GameInstance.FindEntityByID(gameInstance, requesterID) as Entity;
      }
      if IsDefined(entityForMinigame) {
        minigameBB.SetVariant(minigameDef.Entity, ToVariant(entityForMinigame), true);
      }
    }

    let playerObj = GameInstance.GetPlayerSystem(gameInstance).GetLocalPlayerMainGameObject();
    if IsDefined(playerObj) {
      let psmEvent = new PSMPostponedParameterBool();
      psmEvent.id = n"NanoWireRemoteBreach";
      psmEvent.value = true;
      playerObj.QueueEvent(psmEvent);
    }
  }
}

// ==============================================================================
// DELAY CALLBACKS & INPUT LISTENER
// ==============================================================================

public class MordeakVanAPPollCallback extends DelayCallback {
  private let m_owner: wref<MordeakVanAccessPointSystem>;
  private let m_token: Int32;

  public static func Create(owner: ref<MordeakVanAccessPointSystem>, token: Int32) -> ref<MordeakVanAPPollCallback> {
    let cb = new MordeakVanAPPollCallback();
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

public class MordeakVanLaunchMinigameCallback extends DelayCallback {
  private let m_owner: wref<MordeakVanAccessPointSystem>;
  private let m_token: Int32;

  public static func Create(owner: ref<MordeakVanAccessPointSystem>, token: Int32) -> ref<MordeakVanLaunchMinigameCallback> {
    let cb = new MordeakVanLaunchMinigameCallback();
    cb.m_owner = owner;
    cb.m_token = token;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_owner) {
      this.m_owner.OnPersonalLinkPluggedIn(this.m_token);
    }
  }
}

public class MordeakVanAPInputListener extends IScriptable {
  protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let apSys = MordeakVanAccessPointSystem.Get(GetGameInstance());
    if IsDefined(apSys) {
      apSys.OnChoiceAction(action, consumer);
    }
    return false;
  }
}

// ==============================================================================
// MAIN VAN ACCESS POINT & PERSONAL LINK SYSTEM
// ==============================================================================

public class MordeakVanAccessPointSystem extends ScriptableSystem {
  private let m_ui: wref<InteractionUIBase>;
  private let m_bb: wref<IBlackboard>;
  private let m_defs: ref<UIInteractionsDef>;
  private let m_listener: ref<MordeakVanAPInputListener>;

  // Breach Protocol + Personal Link workspot state
  private let m_hackingBB: wref<IBlackboard>;
  private let m_hackingStateHandle: ref<CallbackHandle>;
  private let m_breachInProgress: Bool;
  private let m_personalLinkConnected: Bool;
  private let m_breachToken: Int32;
  private let m_attempt: Int32;

  // Physical Access Point socket + interaction state
  private let m_vanMounted: Bool;
  private let m_interactionEnabled: Bool;
  private let m_hackUnlocked: Bool; // false in Stage 2 (loot Boss first), true in Stage 3 (jack in & hack)
  private let m_shown: Bool;
  private let m_polling: Bool;
  private let m_pollToken: Int32;

  private let m_hub: ListChoiceHubData;
  private let m_vanPosition: Vector4;
  private let m_vanYaw: Float;
  private let m_vanEntityID: EntityID;
  private let m_liveVanCenter: Vector4;
  private let m_liveVanForward: Vector4;
  private let m_liveVanLeftDir: Vector4;
  private let m_apPosition: Vector4;
  private let m_apOrientation: Quaternion;
  private let m_apYaw: Float;
  private let m_lastSyncedVanPos: Vector4;
  private let m_lastSyncedVanYaw: Float;
  private let m_doorsConfigured: Bool;
  private let m_interactRadius: Float;
  private let m_hubTitle: String;
  private let m_choiceLabel: String;

  // Physical Access Point socket entity (supports V's Personal Link wrist-cable IK workspot)
  private let m_apEntityID: EntityID;
  private let m_apSpawnRequested: Bool;
  private let m_apDeviceInitialized: Bool;

  // Official Jack-In mappin pinned on the van's server panel during Stage 2
  private let m_panelMappinID: NewMappinID;
  private let m_hasPanelMappin: Bool;

  private let m_alignedToLiveVan: Bool;
  private let m_delegate: ref<MordeakVanBreachDelegate>;
  private let m_lastInput: CName;

  public static func Get(game: GameInstance) -> ref<MordeakVanAccessPointSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.VanAccessPoint.MordeakVanAccessPointSystem") as MordeakVanAccessPointSystem;
  }

  public static func HubId() -> Int32 {
    return -842108;
  }

  public static func AccessPointTag() -> CName {
    return n"MordeakNetWatchVanAP";
  }

  public static func AccessPointTemplate() -> ResRef {
    return r"base\\gameplay\\devices\\masters\\access_points\\antenna_access_point_small.ent";
  }

  public static func AccessPointSocketAppearance() -> CName {
    return n"access_point_access_point_socket_a_entropy";
  }

  private func EnsureBlackboard() -> Void {
    let bbSys = GameInstance.GetBlackboardSystem(this.GetGameInstance());
    if !IsDefined(bbSys) {
      return;
    }

    if !IsDefined(this.m_defs) {
      this.m_defs = GetAllBlackboardDefs().UIInteractions;
    }
    if !IsDefined(this.m_bb) && IsDefined(this.m_defs) {
      this.m_bb = bbSys.Get(this.m_defs);
    }

    if !IsDefined(this.m_hackingBB) {
      this.m_hackingBB = bbSys.Get(GetAllBlackboardDefs().HackingMinigame);
      if IsDefined(this.m_hackingBB) && !IsDefined(this.m_hackingStateHandle) {
        this.m_hackingStateHandle = this.m_hackingBB.RegisterListenerInt(
          GetAllBlackboardDefs().HackingMinigame.State,
          this,
          n"OnHackingMinigameStateChanged"
        );
      }
    }
  }

  private func UnregisterHackingListener() -> Void {
    if IsDefined(this.m_hackingBB) && IsDefined(this.m_hackingStateHandle) {
      this.m_hackingBB.UnregisterListenerInt(GetAllBlackboardDefs().HackingMinigame.State, this.m_hackingStateHandle);
    }
    this.m_hackingStateHandle = null;
    this.m_hackingBB = null;
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
    let game = this.GetGameInstance();
    this.EnsureBlackboard();

    let player = GetPlayer(game);
    if IsDefined(player) {
      this.m_listener = new MordeakVanAPInputListener();
      player.RegisterInputListener(this.m_listener);
    }

    if this.m_vanMounted || this.m_interactionEnabled {
      this.StartPolling();
    }
  }

  private func OnPlayerDetach(request: ref<PlayerDetachRequest>) -> Void {
    this.DisconnectPersonalLinkIfNeeded();
    this.HideHub();
    this.UnregisterPanelMappin();
    this.StopPolling();
    this.DespawnAccessPointSocket();
    this.UnregisterHackingListener();

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) && IsDefined(this.m_listener) {
      player.UnregisterInputListener(this.m_listener);
    }
    this.m_listener = null;
    this.m_bb = null;
    this.m_defs = null;
    this.m_breachInProgress = false;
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

  public func GetHub() -> ListChoiceHubData {
    return this.m_hub;
  }

  public func GetAccessPointPosition() -> Vector4 {
    return this.m_apPosition;
  }

  public func GetLiveVanCenter() -> Vector4 {
    return this.m_liveVanCenter;
  }

  public func GetLiveVanForward() -> Vector4 {
    return this.m_liveVanForward;
  }

  public func GetLiveVanLeftDir() -> Vector4 {
    return this.m_liveVanLeftDir;
  }

  public func IsAlignedToLiveVan() -> Bool {
    return this.m_alignedToLiveVan;
  }

  public func IsBreachInProgress() -> Bool {
    return this.m_breachInProgress;
  }

  // Mounts the physical Access Point socket onto the van's built-in center server jack box
  public func MountOnVan(vanPosition: Vector4, vanYaw: Float, vanEntityID: EntityID) -> Void {
    this.m_vanPosition = vanPosition;
    this.m_vanYaw = vanYaw;
    this.m_vanEntityID = vanEntityID;
    this.m_vanMounted = true;
    this.m_alignedToLiveVan = false;
    this.m_doorsConfigured = false;
    this.ComputeFallbackAccessPointTransform();

    let player = GetPlayer(this.GetGameInstance());
    this.TryAlignToLiveVan();
    if IsDefined(player) {
      this.EnsureAccessPointSocket(player);
    }
    this.StartPolling();
  }

  // Enables the [F] Jack In prompt on the van's side server bay Access Point
  public func EnableHackInteraction(
    vanPosition: Vector4,
    vanYaw: Float,
    vanEntityID: EntityID,
    hubTitle: String,
    choiceLabel: String,
    hackUnlocked: Bool,
    delegate: ref<MordeakVanBreachDelegate>
  ) -> Void {
    this.m_vanPosition = vanPosition;
    this.m_vanYaw = vanYaw;
    this.m_vanEntityID = vanEntityID;
    this.m_interactRadius = 3.5;
    this.m_hubTitle = NotEquals(hubTitle, "") ? hubTitle : "NETWATCH VAN // ACCESS POINT";
    this.m_choiceLabel = NotEquals(choiceLabel, "") ? choiceLabel : "Jack In — Hack NetWatch Van";
    this.m_hackUnlocked = hackUnlocked;
    this.m_delegate = delegate;
    this.m_vanMounted = true;
    this.m_interactionEnabled = true;
    this.m_breachInProgress = false;
    this.m_lastInput = n"None";

    if !this.m_alignedToLiveVan {
      this.ComputeFallbackAccessPointTransform();
    }

    this.EnsureBlackboard();
    this.BuildHub();
    if this.m_shown {
      this.ReloadHubs();
    }

    let player = GetPlayer(this.GetGameInstance());
    this.TryAlignToLiveVan();
    if IsDefined(player) {
      this.EnsureAccessPointSocket(player);
    }
    this.RefreshPanelMappin();
    this.StartPolling();
  }

  // Disables the [F] prompt & Access Point icon (unplugging V cleanly if still connected)
  public func DisableHackInteraction(unmountVan: Bool) -> Void {
    this.DisconnectPersonalLinkIfNeeded();
    this.m_interactionEnabled = false;
    this.m_hackUnlocked = false;
    this.m_breachInProgress = false;
    this.m_breachToken += 1;
    this.m_lastInput = n"None";
    this.HideHub();
    this.UnregisterPanelMappin();
    this.m_delegate = null;

    if unmountVan {
      this.m_vanMounted = false;
      this.m_alignedToLiveVan = false;
      this.m_doorsConfigured = false;
      this.StopPolling();
      this.DespawnAccessPointSocket();
    }
  }

  // ============================================================================
  // PHYSICAL ACCESS POINT SOCKET TRANSFORM & SPAWN
  // ============================================================================

  private func ComputeFallbackAccessPointTransform() -> Void {
    // Villefort Columbus (villefort_columbus__basic_netwatch_van):
    // Center personal-link jack box inside the open left-side (-right) sliding doorway.
    let rad = Deg2Rad(this.m_vanYaw);
    let fwdX = -SinF(rad);
    let fwdY = CosF(rad);
    let rightX = CosF(rad);
    let rightY = SinF(rad);

    this.m_liveVanCenter = this.m_vanPosition;
    this.m_liveVanForward = new Vector4(fwdX, fwdY, 0.0, 0.0);
    this.m_liveVanLeftDir = new Vector4(-rightX, -rightY, 0.0, 0.0);
    this.m_apPosition = new Vector4(
      this.m_vanPosition.X - rightX * 0.66 - fwdX * 0.63,
      this.m_vanPosition.Y - rightY * 0.66 - fwdY * 0.63,
      this.m_vanPosition.Z + 0.83,
      1.0
    );
    // Socket front (+X local, yellow/silver jack face) points PERPENDICULAR OUTWARD (-right) at localRot.Yaw = 180
    this.m_apYaw = this.m_vanYaw + 180.0;
    let fallbackAngles: EulerAngles;
    fallbackAngles.Yaw = this.m_apYaw;
    this.m_apOrientation = EulerAngles.ToQuat(fallbackAngles);
  }

  // Continuously tracks the live van transform so physics settling or bumps never leave the socket floating
  private func TryAlignToLiveVan() -> Void {
    if this.m_breachInProgress || !EntityID.IsDefined(this.m_vanEntityID) {
      return;
    }

    let vanObj = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_vanEntityID) as GameObject;
    if !IsDefined(vanObj) {
      return;
    }

    // Configure van doors, brakes, and invulnerability once when the vehicle first resolves
    if !this.m_doorsConfigured {
      let veh = vanObj as VehicleObject;
      if IsDefined(veh) {
        let godSys = GameInstance.GetGodModeSystem(this.GetGameInstance());
        if IsDefined(godSys) {
          godSys.AddGodMode(veh.GetEntityID(), gameGodModeType.Invulnerable, n"MordeakNetDeckVan");
        }
        veh.ForceBrakesFor(9999.0);

        let ps = veh.GetVehiclePS();
        if IsDefined(ps) {
          ps.SetDoorInteractionState(EVehicleDoor.seat_front_left, VehicleDoorInteractionState.Disabled, "MordeakNetDeckVan");
          ps.SetDoorInteractionState(EVehicleDoor.seat_front_right, VehicleDoorInteractionState.Disabled, "MordeakNetDeckVan");
          ps.SetDoorInteractionState(EVehicleDoor.seat_back_left, VehicleDoorInteractionState.Disabled, "MordeakNetDeckVan");
          ps.SetDoorInteractionState(EVehicleDoor.seat_back_right, VehicleDoorInteractionState.Disabled, "MordeakNetDeckVan");
        }

        let openLeft = new VehicleDoorOpen();
        openLeft.slotID = n"seat_back_left";
        openLeft.forceScene = false;
        veh.QueueEvent(openLeft);

        let openRight = new VehicleDoorOpen();
        openRight.slotID = n"seat_back_right";
        openRight.forceScene = false;
        veh.QueueEvent(openRight);
      }
      this.m_doorsConfigured = true;
    }

    let pos = vanObj.GetWorldPosition();
    let yaw = vanObj.GetWorldYaw();

    // Only reposition if this is the first alignment or the van settled/shifted (> 8cm or > 2 deg)
    let moved = !this.m_alignedToLiveVan
      || Vector4.Distance(pos, this.m_lastSyncedVanPos) > 0.08
      || AbsF(yaw - this.m_lastSyncedVanYaw) > 2.0;

    if !moved {
      return;
    }

    let fwd = vanObj.GetWorldForward();
    let right = vanObj.GetWorldRight();
    let up = vanObj.GetWorldUp();

    this.m_lastSyncedVanPos = pos;
    this.m_lastSyncedVanYaw = yaw;
    this.m_liveVanCenter = pos;
    this.m_liveVanForward = new Vector4(fwd.X, fwd.Y, 0.0, 0.0);
    this.m_liveVanLeftDir = new Vector4(-right.X, -right.Y, 0.0, 0.0);

    // Flush on the front face of the dark center box under the crosshairs (-right * 0.66, -fwd * 0.63, +up * 0.83),
    // with socket front (+X local) rotated +180 deg so it faces PERPENDICULAR OUTWARD toward V on the street!
    this.m_apPosition = pos - right * 0.66 - fwd * 0.63 + up * 0.83;
    this.m_apYaw = yaw + 180.0;

    let localRot: EulerAngles;
    localRot.Yaw = 180.0;
    this.m_apOrientation = vanObj.GetWorldOrientation() * EulerAngles.ToQuat(localRot);
    this.m_alignedToLiveVan = true;

    // Move the already-collisionless socket in-place via SetWorldTransform (NEVER respawn with active colliders!)
    if this.m_apDeviceInitialized && EntityID.IsDefined(this.m_apEntityID) {
      let apDev = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_apEntityID) as Device;
      if IsDefined(apDev) {
        this.SnapSocketToVanTransform(apDev);
      }
    }

    if this.m_interactionEnabled {
      this.RefreshPanelMappin();
    }

    LogChannel(n"NetDeckQuest", "MordeakVanAccessPointSystem: Synced zero-collision Access Point socket flush onto NetWatch van server bay.");
  }

  private func SnapSocketToVanTransform(apDev: ref<Device>) -> Void {
    if !IsDefined(apDev) {
      return;
    }
    apDev.MordeakDisableAllCollision();
    let wt: WorldTransform;
    WorldTransform.SetPosition(wt, this.m_apPosition);
    WorldTransform.SetOrientation(wt, this.m_apOrientation);
    apDev.SetWorldTransform(wt);
  }

  private func EnsureAccessPointSocket(player: wref<PlayerPuppet>) -> Void {
    if !this.m_vanMounted || !IsDefined(player) {
      return;
    }

    let dist = Vector4.Distance(player.GetWorldPosition(), this.m_apPosition);
    if dist > 65.0 {
      return;
    }

    let staticSys = GameInstance.GetStaticEntitySystem();
    if !IsDefined(staticSys) || !staticSys.IsReady() {
      return;
    }

    if this.m_apSpawnRequested && EntityID.IsDefined(this.m_apEntityID) {
      if staticSys.IsSpawned(this.m_apEntityID) {
        if !this.m_apDeviceInitialized {
          let apDev = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_apEntityID) as Device;
          if IsDefined(apDev) {
            // Strip ALL colliders while socket is still 8m up in clear air, THEN snap it flush into the van!
            apDev.MordeakDisableAllCollision();
            apDev.MordeakEnablePersonalLinkSlot();
            this.SnapSocketToVanTransform(apDev);
            this.m_apDeviceInitialized = true;
            LogChannel(n"NetDeckQuest", "MordeakVanAccessPointSystem: Disabled socket collision & snapped flush into van server bay.");
          }
        }
        return;
      }
      if staticSys.IsSpawning(this.m_apEntityID) {
        return;
      }
    }

    staticSys.DespawnTagged(MordeakVanAccessPointSystem.AccessPointTag());

    // Spawn 8m up in empty air first so frame-0 colliders can NEVER touch or push the van!
    let safeSpawnPos = new Vector4(this.m_apPosition.X, this.m_apPosition.Y, this.m_apPosition.Z + 8.0, 1.0);

    let spec = new StaticEntitySpec();
    spec.templatePath = MordeakVanAccessPointSystem.AccessPointTemplate();
    spec.appearanceName = MordeakVanAccessPointSystem.AccessPointSocketAppearance();
    spec.position = safeSpawnPos;
    spec.orientation = this.m_apOrientation;
    spec.attached = true;
    ArrayPush(spec.tags, MordeakVanAccessPointSystem.AccessPointTag());

    this.m_apEntityID = staticSys.SpawnEntity(spec);
    if EntityID.IsDefined(this.m_apEntityID) {
      this.m_apSpawnRequested = true;
      this.m_apDeviceInitialized = false;
      LogChannel(n"NetDeckQuest", "MordeakVanAccessPointSystem: Spawned Access Point socket in clear air prior to zero-collision snap.");
    }
  }

  private func DespawnAccessPointSocket() -> Void {
    let staticSys = GameInstance.GetStaticEntitySystem();
    if IsDefined(staticSys) {
      if EntityID.IsDefined(this.m_apEntityID) {
        staticSys.DespawnEntity(this.m_apEntityID);
      }
      staticSys.DespawnTagged(MordeakVanAccessPointSystem.AccessPointTag());
    }
    this.m_apEntityID = new EntityID();
    this.m_apSpawnRequested = false;
    this.m_apDeviceInitialized = false;
  }

  // Shows Cyberpunk's official Jack-In icon on the built-in server console during Stage 2
  // (in Stage 3 the primary Dark Relay quest mappin uses JackInVariant at the exact same spot)
  private func RefreshPanelMappin() -> Void {
    this.UnregisterPanelMappin();
    if !this.m_interactionEnabled || this.m_hackUnlocked {
      return;
    }

    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if !IsDefined(mappinSys) {
      return;
    }

    let data: MappinData;
    data.mappinType = t"Mappins.DefaultStaticMappin";
    data.variant = gamedataMappinVariant.JackInVariant;
    data.visibleThroughWalls = false;

    this.m_panelMappinID = mappinSys.RegisterMappin(data, this.m_apPosition);
    this.m_hasPanelMappin = true;
  }

  private func UnregisterPanelMappin() -> Void {
    if !this.m_hasPanelMappin {
      return;
    }
    let mappinSys = GameInstance.GetMappinSystem(this.GetGameInstance());
    if IsDefined(mappinSys) {
      mappinSys.UnregisterMappin(this.m_panelMappinID);
    }
    this.m_hasPanelMappin = false;
  }

  // ============================================================================
  // PERSONAL LINK WIRE JACK-IN -> BREACH PROTOCOL LAUNCH -> CLEAN UNPLUG
  // ============================================================================

  private func BeginPhysicalJackIn(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) || this.m_breachInProgress {
      return;
    }

    let game = this.GetGameInstance();
    this.EnsureBlackboard();

    if IsDefined(this.m_hackingBB) {
      let curState = IntEnum<HackingMinigameState>(this.m_hackingBB.GetInt(GetAllBlackboardDefs().HackingMinigame.State));
      if Equals(curState, HackingMinigameState.InProgress) {
        return;
      }
    }

    this.m_breachInProgress = true;
    this.m_breachToken += 1;
    let token = this.m_breachToken;
    this.HideHub();

    GameObject.PlaySoundEvent(player, n"ui_menu_onpress");

    // Trigger V's real first-person Personal Link wrist-cable jack-in animation into the mounted Access Point socket
    let apDev = GameInstance.FindEntityByID(game, this.m_apEntityID) as Device;
    if IsDefined(apDev) {
      this.m_personalLinkConnected = apDev.MordeakConnectPersonalLink(player);
      let delaySys = GameInstance.GetDelaySystem(game);
      if this.m_personalLinkConnected && IsDefined(delaySys) {
        // Give V ~1.6s to pull out her Personal Link wire and snap it into the van's socket before opening Breach Protocol
        delaySys.DelayCallback(MordeakVanLaunchMinigameCallback.Create(this, token), 1.6, false);
        LogChannel(n"NetDeckQuest", "Connected V's Personal Link wire to NetWatch van Access Point socket — opening Breach Protocol...");
        return;
      }
    }

    // Immediate fallback if socket entity hasn't resolved as a Device yet
    this.LaunchVanBreachMinigame(player);
  }

  public func OnPersonalLinkPluggedIn(token: Int32) -> Void {
    if !this.m_breachInProgress || token != this.m_breachToken {
      return;
    }

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if !IsDefined(player) {
      this.m_breachInProgress = false;
      this.DisconnectPersonalLinkIfNeeded();
      return;
    }

    // If the native AccessPoint already opened Breach Protocol on its own during the workspot, don't double-launch
    if IsDefined(this.m_hackingBB) {
      let curState = IntEnum<HackingMinigameState>(this.m_hackingBB.GetInt(GetAllBlackboardDefs().HackingMinigame.State));
      if Equals(curState, HackingMinigameState.InProgress) {
        return;
      }
    }

    this.LaunchVanBreachMinigame(player);
  }

  private func LaunchVanBreachMinigame(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) {
      return;
    }

    let game = this.GetGameInstance();
    this.EnsureBlackboard();
    this.m_attempt += 1;

    let targetEnt: wref<Entity> = GameInstance.FindEntityByID(game, this.m_apEntityID);
    if !IsDefined(targetEnt) {
      targetEnt = GameInstance.FindEntityByID(game, this.m_vanEntityID);
    }
    if !IsDefined(targetEnt) {
      targetEnt = player;
    }

    let action = new MordeakNetVanBreachAction();
    action.SetObjectActionID(t"QuickHack.Mordeak_NetVanBreachTrigger");
    action.RegisterAsRequester(player.GetEntityID());
    action.SetExecutor(player);
    action.m_minigameDef = t"MordeakTechnica.Minigame.NetWatchVan";
    action.m_networkName = "NETWATCH VAN // H11 SURVEILLANCE TAP";
    action.m_entityForMinigame = targetEnt;
    action.m_attempt = this.m_attempt;
    action.ProcessRPGAction(game);

    LogChannel(n"NetDeckQuest", "Launched native Breach Protocol hacking minigame on NetWatch van Access Point (attempt " + IntToString(this.m_attempt) + ").");
  }

  private func DisconnectPersonalLinkIfNeeded() -> Void {
    if !this.m_personalLinkConnected {
      return;
    }
    this.m_personalLinkConnected = false;

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    let apDev = GameInstance.FindEntityByID(game, this.m_apEntityID) as Device;
    if IsDefined(apDev) && IsDefined(player) {
      apDev.MordeakDisconnectPersonalLink(player);
    } else if IsDefined(player) {
      let ws = GameInstance.GetWorkspotSystem(game);
      if IsDefined(ws) && ws.IsActorInWorkspot(player) {
        ws.SendFastExitSignal(player);
      }
    }
  }

  protected cb func OnHackingMinigameStateChanged(value: Int32) -> Bool {
    if !this.m_breachInProgress {
      return true;
    }

    let state = IntEnum<HackingMinigameState>(value);
    if Equals(state, HackingMinigameState.Unknown) || Equals(state, HackingMinigameState.InProgress) {
      return true;
    }

    this.m_breachInProgress = false;
    this.m_breachToken += 1;
    this.DisconnectPersonalLinkIfNeeded();

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    let delegate = this.m_delegate;

    // Require BOTH Succeeded state AND our actual Net Deck unlock daemon uploaded
    // (guards against empty buffer exits or auto-unlock mods falsely marking a failed hack as succeeded)
    let unlockedDaemonUploaded = false;
    if Equals(state, HackingMinigameState.Succeeded) && IsDefined(this.m_hackingBB) {
      let activePrograms = FromVariant<array<TweakDBID>>(
        this.m_hackingBB.GetVariant(GetAllBlackboardDefs().HackingMinigame.ActivePrograms)
      );
      let k = 0;
      while k < ArraySize(activePrograms) {
        if activePrograms[k] == t"MinigameProgramAction.MordeakNetDeckUnlockCode" {
          unlockedDaemonUploaded = true;
        }
        k += 1;
      }
      // If activePrograms was populated by another vanilla AP daemon, still accept if non-empty only when our target matched
      if !unlockedDaemonUploaded && ArraySize(activePrograms) == 0 {
        unlockedDaemonUploaded = false;
      }
    }

    // Either outcome finishes the van port interaction (success unlocks now, fail burns port -> Nix 24h decryption branch)
    this.DisableHackInteraction(false);

    if unlockedDaemonUploaded {
      if IsDefined(player) {
        GameObject.PlaySoundEvent(player, n"ui_hacking_access_granted");
      }
      if IsDefined(delegate) {
        delegate.OnVanAccessPointHacked(player);
      }
    } else {
      if IsDefined(player) {
        GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");
      }
      if IsDefined(delegate) {
        delegate.OnVanAccessPointFailed(player);
      }
    }

    return true;
  }

  // ============================================================================
  // PROXIMITY POLLING
  // ============================================================================

  private func StartPolling() -> Void {
    if this.m_polling {
      return;
    }
    this.m_polling = true;
    this.m_pollToken += 1;
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());
    if IsDefined(delaySys) {
      delaySys.DelayCallback(MordeakVanAPPollCallback.Create(this, this.m_pollToken), 0.15, false);
    }
  }

  private func StopPolling() -> Void {
    this.m_polling = false;
    this.m_pollToken += 1;
  }

  public func OnPoll(token: Int32) -> Void {
    if !this.m_polling || token != this.m_pollToken || (!this.m_vanMounted && !this.m_interactionEnabled) {
      return;
    }

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if IsDefined(player) {
      this.TryAlignToLiveVan();
      this.EnsureAccessPointSocket(player);
      if this.m_interactionEnabled {
        this.RefreshProximity(game, player);
      } else {
        this.HideHub();
      }
    } else {
      this.HideHub();
    }

    if this.m_polling && (this.m_vanMounted || this.m_interactionEnabled) {
      let delaySys = GameInstance.GetDelaySystem(game);
      if IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakVanAPPollCallback.Create(this, token), 0.15, false);
      }
    }
  }

  private func RefreshProximity(game: GameInstance, player: wref<PlayerPuppet>) -> Void {
    let playerPos = player.GetWorldPosition();
    let dist = Vector4.Distance(playerPos, this.m_apPosition);
    let dz = AbsF(playerPos.Z - this.m_apPosition.Z);

    // Ensure V is on the open left-side server bay side of the van
    let toPlayerX = playerPos.X - this.m_liveVanCenter.X;
    let toPlayerY = playerPos.Y - this.m_liveVanCenter.Y;
    let sideDot = toPlayerX * this.m_liveVanLeftDir.X + toPlayerY * this.m_liveVanLeftDir.Y;
    let onOpenServerSide = sideDot > 0.25;

    let blocked = this.m_breachInProgress || player.IsInCombat() || VehicleComponent.IsMountedToVehicle(game, player);

    if !blocked && onOpenServerSide && dist <= this.m_interactRadius && dz <= 2.4 {
      if !this.m_shown {
        this.ShowHub();
      } else if !this.HasNativeDialogHubs() {
        this.Highlight();
      }
    } else if this.m_shown && (blocked || !onOpenServerSide || dist > this.m_interactRadius + 0.45 || dz > 2.7) {
      this.HideHub();
    }
  }

  // ============================================================================
  // NATIVE INTERACTION CHOICE HUB
  // ============================================================================

  private func BuildHub() -> Void {
    let caption: InteractionChoiceCaption;
    let iconRecord = TweakDBInterface.GetChoiceCaptionPartRecord(t"ChoiceCaptionParts.JackInIcon");
    if !IsDefined(iconRecord) {
      iconRecord = TweakDBInterface.GetChoiceCaptionPartRecord(t"ChoiceCaptionParts.BreachProtocolIcon");
    }
    if !IsDefined(iconRecord) {
      iconRecord = TweakDBInterface.GetChoiceCaptionPartRecord(t"ChoiceCaptionParts.UseIcon");
    }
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
    hub.id = MordeakVanAccessPointSystem.HubId();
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
      if this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID) == MordeakVanAccessPointSystem.HubId() {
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
    this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, MordeakVanAccessPointSystem.HubId());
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
      if data.choiceHubs[i].id != MordeakVanAccessPointSystem.HubId() {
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
      return this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID) == MordeakVanAccessPointSystem.HubId();
    }
    return false;
  }

  // ============================================================================
  // INPUT HANDLING ([F] ChoiceApply + Scroll Coexistence)
  // ============================================================================

  public func OnChoiceAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Void {
    if !this.m_shown || !this.m_interactionEnabled || this.m_breachInProgress {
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
        if activeId == MordeakVanAccessPointSystem.HubId() {
          let targetIdx = Equals(actionName, n"ChoiceScrollDown") ? 0 : ArraySize(nativeHubs) - 1;
          let targetChoice = Equals(actionName, n"ChoiceScrollDown") ? 0 : Max(ArraySize(nativeHubs[targetIdx].choices) - 1, 0);
          ListenerActionConsumer.Consume(consumer);
          this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, nativeHubs[targetIdx].id);
          this.m_bb.SetInt(this.m_defs.SelectedIndex, targetChoice);
        } else {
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

        let player = GetPlayer(this.GetGameInstance());
        if this.m_hackUnlocked {
          this.BeginPhysicalJackIn(player);
        } else {
          if IsDefined(player) {
            GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");
          }
          if IsDefined(this.m_delegate) {
            this.m_delegate.OnVanAccessPointLockedPrompt(player);
          }
        }
      }
      return;
    }

    this.m_lastInput = n"None";
  }
}

// ==============================================================================
// INTERACTION UI HOOKS (Inject custom [F] Jack In — Hack NetWatch Van hub cleanly)
// ==============================================================================

@wrapMethod(InteractionUIBase)
protected cb func OnInitialize() -> Bool {
  let apSys = MordeakVanAccessPointSystem.Get(GetGameInstance());
  if IsDefined(apSys) {
    apSys.RegisterUI(this);
  }
  return wrappedMethod();
}

@wrapMethod(InteractionUIBase)
protected cb func OnUninitialize() -> Bool {
  let apSys = MordeakVanAccessPointSystem.Get(GetGameInstance());
  if IsDefined(apSys) {
    apSys.RegisterUI(null);
  }
  return wrappedMethod();
}

@wrapMethod(InteractionUIBase)
protected cb func OnDialogsData(value: Variant) -> Bool {
  let apSys = MordeakVanAccessPointSystem.Get(GetGameInstance());
  if !IsDefined(apSys) || !apSys.IsShown() {
    return wrappedMethod(value);
  }

  apSys.RegisterUI(this);
  let hubs = FromVariant<DialogChoiceHubs>(value);
  let hubId = MordeakVanAccessPointSystem.HubId();
  let alreadyPresent = false;
  let i = 0;
  while i < ArraySize(hubs.choiceHubs) {
    if hubs.choiceHubs[i].id == hubId {
      alreadyPresent = true;
    }
    i += 1;
  }

  if !alreadyPresent {
    ArrayPush(hubs.choiceHubs, apSys.GetHub());
  }

  return wrappedMethod(ToVariant(hubs));
}

@wrapMethod(dialogWidgetGameController)
protected func OnInteractionsChanged() -> Void {
  let apSys = MordeakVanAccessPointSystem.Get(GetGameInstance());
  if IsDefined(apSys) {
    let hubId = MordeakVanAccessPointSystem.HubId();
    let i = ArraySize(this.m_data.choiceHubs) - 1;
    while i >= 0 {
      if this.m_data.choiceHubs[i].id == hubId {
        ArrayErase(this.m_data.choiceHubs, i);
      }
      i -= 1;
    }

    if apSys.IsShown() {
      ArrayPush(this.m_data.choiceHubs, apSys.GetHub());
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

// ==============================================================================
// PREVENT AUTO-UNLOCK BREACH MODS FROM FALSELY AUTO-PASSING THE VAN HACK
// Ensures MordeakNetDeckUnlockCode starts unfulfilled so failing the puzzle
// genuinely triggers Nix's 24-hour decryption fallback branch.
// ==============================================================================

@wrapMethod(MinigameGenerationRuleOverridePrograms)
protected func OnProcessRule(size: Uint32, out grid: array<array<GridCell>>) -> Bool {
  if !IsDefined(this.m_minigameRecord) || this.m_minigameRecord.GetID() != t"MordeakTechnica.Minigame.NetWatchVan" {
    return wrappedMethod(size, grid);
  }

  let overrideProgramList: array<wref<Program_Record>>;
  this.m_minigameRecord.OverrideProgramsList(overrideProgramList);
  let i = 0;
  while i < ArraySize(overrideProgramList) {
    let programRecord = overrideProgramList[i];
    let obj = programRecord.Program();
    let program: UnlockableProgram;
    program.programTweakID = obj.GetID();
    let minigameRecord = TweakDBInterface.GetMinigameActionRecord(program.programTweakID);
    program.name = StringToName(LocKeyToString(minigameRecord.ObjectActionUI().Caption()));
    program.note = minigameRecord.ObjectActionUI().Description();
    program.iconTweakID = minigameRecord.ObjectActionUI().CaptionIcon().TexturePartID().GetID();
    program.isFulfilled = false;

    let programChain = programRecord.CharactersChain();
    let finalChain: array<Uint32>;
    let j = 0;
    while j < ArraySize(programChain) {
      if programChain[j] == -1 {
        let rand = RandRangeF(0.0, 1.0);
        ArrayPush(finalChain, Cast<Uint32>(this.minigameController.GetRarity(rand)));
      } else {
        ArrayPush(finalChain, Cast<Uint32>(programChain[j]));
      }
      j += 1;
    }
    this.minigameController.AddUnlockableProgram(program, finalChain);
    i += 1;
  }
  return true;
}
