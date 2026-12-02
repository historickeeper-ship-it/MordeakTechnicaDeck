// Mordeak Technica - "Signal Beyond the Wall" Existing World Access Point Tap
// Allows V to jack into ANY real Night City Access Point inside the active clue
// district (Kabuki Market, Jig-Jig Street, Rancho Coronado Substation, or
// Pacifica Coastview) — even if that Access Point was already hacked or locked
// by another vanilla quest or gig.
// Spawns ZERO extra props or antennas and ignores non-AccessPoint devices (such
// as Fast Travel DataTerms or random terminals): attaches a native [F] "Jack In -
// Breach ECHO-09 Relay" choice strictly to real world AccessPoint devices and
// launches Cyberpunk's native Breach Protocol minigame.

module MordeakTechnica.Quests.BlackRelay

import MordeakTechnica.Quests.VanAccessPoint.*

// ==============================================================================
// DELAY CALLBACKS & INPUT LISTENER
// ==============================================================================

public class MordeakBlackRelayPollCallback extends DelayCallback {
  private let m_owner: wref<MordeakBlackRelaySystem>;
  private let m_token: Int32;

  public static func Create(owner: ref<MordeakBlackRelaySystem>, token: Int32) -> ref<MordeakBlackRelayPollCallback> {
    let cb = new MordeakBlackRelayPollCallback();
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

public class MordeakBlackRelayLaunchCallback extends DelayCallback {
  private let m_owner: wref<MordeakBlackRelaySystem>;
  private let m_token: Int32;

  public static func Create(owner: ref<MordeakBlackRelaySystem>, token: Int32) -> ref<MordeakBlackRelayLaunchCallback> {
    let cb = new MordeakBlackRelayLaunchCallback();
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

public class MordeakBlackRelayInputListener extends IScriptable {
  protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    let relaySys = MordeakBlackRelaySystem.Get(GetGameInstance());
    if IsDefined(relaySys) {
      relaySys.OnChoiceAction(action, consumer);
    }
    return false;
  }
}

// ==============================================================================
// MAIN WORLD ACCESS POINT / TERMINAL TAP SYSTEM (ZERO SPAWNED PROPS)
// ==============================================================================

public class MordeakBlackRelaySystem extends ScriptableSystem {
  private let m_ui: wref<InteractionUIBase>;
  private let m_bb: wref<IBlackboard>;
  private let m_defs: ref<UIInteractionsDef>;
  private let m_listener: ref<MordeakBlackRelayInputListener>;

  // Breach Protocol + Personal Link state
  private let m_hackingBB: wref<IBlackboard>;
  private let m_hackingStateHandle: ref<CallbackHandle>;
  private let m_breachInProgress: Bool;
  private let m_waitingForLaunch: Bool;
  private let m_personalLinkConnected: Bool;
  private let m_breachToken: Int32;
  private let m_attempt: Int32;

  // Clue zone & live nearby world device state
  private let m_active: Bool;
  private let m_shown: Bool;
  private let m_polling: Bool;
  private let m_pollToken: Int32;

  private let m_hub: ListChoiceHubData;
  private let m_zoneCenter: Vector4;
  private let m_zoneRadius: Float;
  private let m_interactRadius: Float;
  private let m_hubTitle: String;
  private let m_choiceLabel: String;
  private let m_networkName: String;

  private let m_activeDevice: wref<Device>;
  private let m_connectedDevice: wref<Device>;
  private let m_lockedAccessPointPos: Vector4;
  private let m_hasLockedAccessPoint: Bool;
  private let m_lastInput: CName;

  public static func Get(game: GameInstance) -> ref<MordeakBlackRelaySystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Quests.BlackRelay.MordeakBlackRelaySystem") as MordeakBlackRelaySystem;
  }

  public static func HubId() -> Int32 {
    return -842109;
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
      this.m_listener = new MordeakBlackRelayInputListener();
      player.RegisterInputListener(this.m_listener);
    }

    if this.m_active {
      this.StartPolling();
    }
  }

  private func OnPlayerDetach(request: ref<PlayerDetachRequest>) -> Void {
    this.DisconnectPersonalLinkIfNeeded();
    this.HideHub();
    this.StopPolling();
    this.UnregisterHackingListener();

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) && IsDefined(this.m_listener) {
      player.UnregisterInputListener(this.m_listener);
    }
    this.m_listener = null;
    this.m_bb = null;
    this.m_defs = null;
    this.m_activeDevice = null;
    this.m_connectedDevice = null;
    this.m_breachInProgress = false;
    this.m_waitingForLaunch = false;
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

  public func HasLockedAccessPoint() -> Bool {
    return this.m_hasLockedAccessPoint;
  }

  public func GetLockedAccessPointPosition() -> Vector4 {
    return this.m_lockedAccessPointPos;
  }

  public func ActivateRelay(
    zoneCenter: Vector4,
    zoneRadius: Float,
    hubTitle: String,
    choiceLabel: String,
    networkName: String
  ) -> Void {
    this.DisconnectPersonalLinkIfNeeded();
    this.HideHub();

    this.m_zoneCenter = zoneCenter;
    this.m_zoneRadius = zoneRadius > 20.0 ? zoneRadius : 450.0;
    this.m_interactRadius = 3.6;
    this.m_hubTitle = NotEquals(hubTitle, "") ? hubTitle : "ECHO-09 // ENCRYPTED RELAY";
    this.m_choiceLabel = NotEquals(choiceLabel, "") ? choiceLabel : "Jack In - Breach ECHO-09 Relay";
    this.m_networkName = NotEquals(networkName, "") ? networkName : "ECHO-09 // ROUTING RELAY";
    this.m_active = true;
    this.m_breachInProgress = false;
    this.m_waitingForLaunch = false;
    this.m_activeDevice = null;
    this.m_connectedDevice = null;
    this.m_hasLockedAccessPoint = false;
    this.m_breachToken += 1;
    this.m_lastInput = n"None";

    // Clean up any legacy spawned relay entities from an earlier build if present
    let staticSys = GameInstance.GetStaticEntitySystem();
    if IsDefined(staticSys) {
      staticSys.DespawnTagged(n"MordeakBlackDeckRelayAP");
    }

    this.EnsureBlackboard();
    this.BuildHub();
    this.StartPolling();
  }

  public func DeactivateRelay() -> Void {
    this.DisconnectPersonalLinkIfNeeded();
    this.m_active = false;
    this.m_breachInProgress = false;
    this.m_waitingForLaunch = false;
    this.m_activeDevice = null;
    this.m_connectedDevice = null;
    this.m_hasLockedAccessPoint = false;
    this.m_breachToken += 1;
    this.m_lastInput = n"None";
    this.HideHub();
    this.StopPolling();
  }

  // Checks whether a world AccessPoint is truly outdoors (not sealed inside a
  // locked quest/gig building like Fingers' upstairs clinic on Jig-Jig Street).
  private func IsOutdoorOpenAirAccessPoint(spatialSys: ref<SpatialQueriesSystem>, apPos: Vector4) -> Bool {
    if !IsDefined(spatialSys) {
      return true;
    }

    let origin = new Vector4(apPos.X, apPos.Y, apPos.Z + 0.6, 1.0);
    let tr: TraceResult;

    // 1. Direct vertical sky check
    let skyUp = new Vector4(apPos.X, apPos.Y, apPos.Z + 22.0, 1.0);
    if !spatialSys.SyncRaycastByCollisionGroup(origin, skyUp, n"Static", tr, false, false) {
      return true;
    }

    // 2. Angled sky checks (allows outdoor wall Access Points under awnings or open
    //    industrial bays while rejecting Access Points sealed inside closed rooms)
    let dirsX: array<Float> = [4.0, -4.0, 0.0, 0.0, 8.0, -8.0, 0.0, 0.0];
    let dirsY: array<Float> = [0.0, 0.0, 4.0, -4.0, 0.0, 0.0, 8.0, -8.0];
    let i = 0;
    while i < 8 {
      let stepOut = new Vector4(apPos.X + dirsX[i], apPos.Y + dirsY[i], apPos.Z + 1.0, 1.0);
      if !spatialSys.SyncRaycastByCollisionGroup(origin, stepOut, n"Static", tr, false, false) {
        let outSky = new Vector4(stepOut.X, stepOut.Y, stepOut.Z + 22.0, 1.0);
        if !spatialSys.SyncRaycastByCollisionGroup(stepOut, outSky, n"Static", tr, false, false) {
          return true;
        }
      }
      i += 1;
    }

    return false;
  }

  // Ground-snaps a fallback district marker coordinate from ABOVE the player's
  // street elevation so it never floats in the sky or sinks underground.
  public func GetGroundSnappedZoneCenter(player: wref<PlayerPuppet>) -> Vector4 {
    if !IsDefined(player) {
      return this.m_zoneCenter;
    }
    let playerPos = player.GetWorldPosition();
    if Vector4.Distance2D(playerPos, this.m_zoneCenter) > 120.0 {
      return this.m_zoneCenter;
    }
    let spatialSys = GameInstance.GetSpatialQueriesSystem(this.GetGameInstance());
    if !IsDefined(spatialSys) {
      return this.m_zoneCenter;
    }
    let topZ = this.m_zoneCenter.Z > playerPos.Z ? this.m_zoneCenter.Z + 25.0 : playerPos.Z + 25.0;
    let botZ = playerPos.Z - 15.0;
    let startPos = new Vector4(this.m_zoneCenter.X, this.m_zoneCenter.Y, topZ, 1.0);
    let endPos = new Vector4(this.m_zoneCenter.X, this.m_zoneCenter.Y, botZ, 1.0);
    let tr: TraceResult;
    if spatialSys.SyncRaycastByCollisionGroup(startPos, endPos, n"Static", tr, false, false) {
      return new Vector4(this.m_zoneCenter.X, this.m_zoneCenter.Y, tr.position.Z + 1.2, 1.0);
    }
    return this.m_zoneCenter;
  }

  // Finds the nearest REAL, OPEN-AIR OUTDOOR AccessPoint inside the active clue
  // district so the quest marker NEVER snaps inside a locked building.
  public func RefreshNearestDistrictAccessPoint(player: wref<PlayerPuppet>) -> Bool {
    if !this.m_active || !IsDefined(player) {
      return false;
    }

    let game = this.GetGameInstance();
    let playerPos = player.GetWorldPosition();
    if Vector4.Distance2D(playerPos, this.m_zoneCenter) > this.m_zoneRadius + 30.0 {
      return false;
    }

    let targeting = GameInstance.GetTargetingSystem(game);
    if !IsDefined(targeting) {
      return false;
    }

    let query: TargetSearchQuery;
    query.searchFilter = TSF_All(TSFMV.Obj_Device);
    query.maxDistance = 140.0;

    let parts: array<TS_TargetPartInfo>;
    targeting.GetTargetParts(player, query, parts);

    let spatialSys = GameInstance.GetSpatialQueriesSystem(game);
    let eyePos = new Vector4(playerPos.X, playerPos.Y, playerPos.Z + 1.5, 1.0);

    let bestPos: Vector4;
    let found = false;
    let bestScore = 99999.0;

    let i = 0;
    while i < ArraySize(parts) {
      let comp = TS_TargetPartInfo.GetComponent(parts[i]);
      if IsDefined(comp) {
        let ap = comp.GetEntity() as AccessPoint;
        if IsDefined(ap) {
          let apPos = ap.GetWorldPosition();
          let distToZone = Vector4.Distance2D(apPos, this.m_zoneCenter);
          let dz = AbsF(apPos.Z - playerPos.Z);
          if distToZone <= this.m_zoneRadius {
            let hasDirectLOS = false;
            if IsDefined(spatialSys) {
              let targetPos = new Vector4(apPos.X, apPos.Y, apPos.Z + 0.5, 1.0);
              let tr: TraceResult;
              if !spatialSys.SyncRaycastByCollisionGroup(eyePos, targetPos, n"Static", tr, false, false) {
                hasDirectLOS = true;
              } else {
                let hitPos = new Vector4(tr.position.X, tr.position.Y, tr.position.Z, 1.0);
                if Vector4.Distance(hitPos, targetPos) <= 1.8 {
                  hasDirectLOS = true;
                }
              }
            }

            // Strictly accept ONLY directly visible Access Points OR verified open-air
            // outdoor Access Points near street level (never locked indoor rooms!).
            let isReachableOutdoor = hasDirectLOS
              || (dz <= 6.0 && this.IsOutdoorOpenAirAccessPoint(spatialSys, apPos));

            if isReachableOutdoor {
              let distToPlayer = Vector4.Distance(playerPos, apPos);
              let score = distToPlayer + (dz * 2.0);
              if hasDirectLOS {
                score -= 20.0;
              }
              if score < bestScore {
                bestScore = score;
                bestPos = apPos;
                found = true;
              }
            }
          }
        }
      }
      i += 1;
    }

    if found {
      let changed = !this.m_hasLockedAccessPoint || Vector4.Distance(bestPos, this.m_lockedAccessPointPos) > 2.0;
      this.m_lockedAccessPointPos = bestPos;
      this.m_hasLockedAccessPoint = true;
      return changed;
    }
    return false;
  }

  // ============================================================================
  // EXISTING WORLD ACCESS POINT DISCOVERY (STRICTLY REAL ACCESS POINTS ONLY)
  // ============================================================================

  private func IsSupportedNetworkDevice(device: wref<Device>) -> Bool {
    if !IsDefined(device) {
      return false;
    }
    return IsDefined(device as AccessPoint);
  }

  private func FindNearbyNetworkDevice(game: GameInstance, player: wref<PlayerPuppet>) -> wref<Device> {
    let targeting = GameInstance.GetTargetingSystem(game);
    if !IsDefined(targeting) || !IsDefined(player) {
      return null;
    }

    let playerPos = player.GetWorldPosition();

    // 1. Check direct crosshair look-at target first
    let lookAtDev = targeting.GetLookAtObject(player, false, false) as Device;
    if this.IsSupportedNetworkDevice(lookAtDev) {
      let lookDist = Vector4.Distance(playerPos, lookAtDev.GetWorldPosition());
      if lookDist <= this.m_interactRadius + 0.6 {
        return lookAtDev;
      }
    }

    // 2. Otherwise find the nearest real AccessPoint within reach
    let query: TargetSearchQuery;
    query.searchFilter = TSF_All(TSFMV.Obj_Device);
    query.maxDistance = this.m_interactRadius + 1.0;

    let parts: array<TS_TargetPartInfo>;
    targeting.GetTargetParts(player, query, parts);

    let bestDev: wref<Device> = null;
    let bestDist = 999.0;

    let i = 0;
    while i < ArraySize(parts) {
      let comp = TS_TargetPartInfo.GetComponent(parts[i]);
      if IsDefined(comp) {
        let dev = comp.GetEntity() as Device;
        if this.IsSupportedNetworkDevice(dev) {
          let devPos = dev.GetWorldPosition();
          let dist = Vector4.Distance(playerPos, devPos);
          let dz = AbsF(playerPos.Z - devPos.Z);
          if dist <= this.m_interactRadius && dz <= 2.4 && dist < bestDist {
            bestDev = dev;
            bestDist = dist;
          }
        }
      }
      i += 1;
    }

    return bestDev;
  }

  // ============================================================================
  // PERSONAL LINK JACK-IN -> NATIVE BREACH PROTOCOL -> CLEAN UNPLUG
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
    this.m_waitingForLaunch = true;
    this.m_breachToken += 1;
    let token = this.m_breachToken;
    this.HideHub();

    GameObject.PlaySoundEvent(player, n"ui_menu_onpress");

    // Only play the physical Personal Link workspot on real AccessPoints
    // (DataTerms/standalone terminals open Breach Protocol cleanly right away)
    let ap = this.m_activeDevice as AccessPoint;
    if IsDefined(ap) {
      this.m_connectedDevice = ap;
      this.m_personalLinkConnected = ap.MordeakConnectPersonalLink(player);
      let delaySys = GameInstance.GetDelaySystem(game);
      if this.m_personalLinkConnected && IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakBlackRelayLaunchCallback.Create(this, token), 1.4, false);
        FTLog("[BlackDeckQuest] Connected Personal Link to existing world Access Point — opening Breach Protocol...");
        return;
      }
    }

    this.LaunchRelayBreachMinigame(player);
  }

  public func OnPersonalLinkPluggedIn(token: Int32) -> Void {
    if !this.m_breachInProgress || token != this.m_breachToken {
      return;
    }

    this.m_waitingForLaunch = false;
    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if !IsDefined(player) {
      this.m_breachInProgress = false;
      this.DisconnectPersonalLinkIfNeeded();
      return;
    }

    if IsDefined(this.m_hackingBB) {
      let curState = IntEnum<HackingMinigameState>(this.m_hackingBB.GetInt(GetAllBlackboardDefs().HackingMinigame.State));
      if Equals(curState, HackingMinigameState.InProgress) {
        return;
      }
    }

    this.LaunchRelayBreachMinigame(player);
  }

  private func LaunchRelayBreachMinigame(player: wref<PlayerPuppet>) -> Void {
    if !IsDefined(player) {
      return;
    }

    this.m_waitingForLaunch = false;
    let game = this.GetGameInstance();
    this.EnsureBlackboard();
    this.m_attempt += 1;

    let targetEnt: wref<Entity> = this.m_activeDevice;
    if !IsDefined(targetEnt) {
      targetEnt = player;
    }

    let action = new MordeakNetVanBreachAction();
    action.SetObjectActionID(t"QuickHack.Mordeak_NetVanBreachTrigger");
    action.RegisterAsRequester(player.GetEntityID());
    action.SetExecutor(player);
    action.m_minigameDef = t"minigame_v2.DefaultMinigame";
    action.m_networkName = this.m_networkName;
    action.m_entityForMinigame = targetEnt;
    action.m_attempt = this.m_attempt;
    action.ProcessRPGAction(game);

    FTLog("[BlackDeckQuest] Launched native Breach Protocol via ECHO-09 world device tap (attempt " + IntToString(this.m_attempt) + ").");
  }

  private func DisconnectPersonalLinkIfNeeded() -> Void {
    if !this.m_personalLinkConnected {
      return;
    }
    this.m_personalLinkConnected = false;

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    if IsDefined(this.m_connectedDevice) && IsDefined(player) {
      this.m_connectedDevice.MordeakDisconnectPersonalLink(player);
    } else if IsDefined(player) {
      let ws = GameInstance.GetWorkspotSystem(game);
      if IsDefined(ws) && ws.IsActorInWorkspot(player) {
        ws.SendFastExitSignal(player);
      }
    }
    this.m_connectedDevice = null;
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
    this.m_waitingForLaunch = false;
    this.m_breachToken += 1;
    this.DisconnectPersonalLinkIfNeeded();

    let player = GetPlayer(this.GetGameInstance());
    if Equals(state, HackingMinigameState.Succeeded) {
      if IsDefined(player) {
        GameObject.PlaySoundEvent(player, n"ui_hacking_access_granted");
      }
    } else {
      if IsDefined(player) {
        GameObject.PlaySoundEvent(player, n"ui_menu_item_crafting_fail");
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
      delaySys.DelayCallback(MordeakBlackRelayPollCallback.Create(this, this.m_pollToken), 0.15, false);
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
      this.RefreshProximity(game, player);
    } else {
      this.m_activeDevice = null;
      this.HideHub();
    }

    if this.m_polling && this.m_active {
      let delaySys = GameInstance.GetDelaySystem(game);
      if IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakBlackRelayPollCallback.Create(this, token), 0.15, false);
      }
    }
  }

  private func RefreshProximity(game: GameInstance, player: wref<PlayerPuppet>) -> Void {
    // Safety recovery if the minigame exited without firing a state change
    if this.m_breachInProgress && !this.m_waitingForLaunch && IsDefined(this.m_hackingBB) {
      let curState = IntEnum<HackingMinigameState>(this.m_hackingBB.GetInt(GetAllBlackboardDefs().HackingMinigame.State));
      if NotEquals(curState, HackingMinigameState.InProgress) {
        this.m_breachInProgress = false;
        this.DisconnectPersonalLinkIfNeeded();
      }
    }

    let blocked = this.m_breachInProgress || player.IsInCombat() || VehicleComponent.IsMountedToVehicle(game, player);
    if blocked {
      this.m_activeDevice = null;
      this.HideHub();
      return;
    }

    // Only activate inside the active clue's Night City district
    let zoneDist = Vector4.Distance2D(player.GetWorldPosition(), this.m_zoneCenter);
    if zoneDist > this.m_zoneRadius {
      this.m_activeDevice = null;
      this.HideHub();
      return;
    }

    let nearbyDev = this.FindNearbyNetworkDevice(game, player);
    if IsDefined(nearbyDev) {
      this.m_activeDevice = nearbyDev;
      if !this.m_shown {
        this.ShowHub();
      } else if !this.HasNativeDialogHubs() {
        this.Highlight();
      }
    } else {
      this.m_activeDevice = null;
      if this.m_shown {
        this.HideHub();
      }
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
    hub.id = MordeakBlackRelaySystem.HubId();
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
      if this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID) == MordeakBlackRelaySystem.HubId() {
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
    this.m_bb.SetInt(this.m_defs.ActiveChoiceHubID, MordeakBlackRelaySystem.HubId());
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
      if data.choiceHubs[i].id != MordeakBlackRelaySystem.HubId() {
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
      return this.m_bb.GetInt(this.m_defs.ActiveChoiceHubID) == MordeakBlackRelaySystem.HubId();
    }
    return false;
  }

  // ============================================================================
  // INPUT HANDLING ([F] ChoiceApply + Scroll Coexistence)
  // ============================================================================

  public func OnChoiceAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Void {
    if !this.m_shown || !this.m_active || this.m_breachInProgress {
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
        if activeId == MordeakBlackRelaySystem.HubId() {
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
        this.BeginPhysicalJackIn(player);
      }
      return;
    }

    this.m_lastInput = n"None";
  }
}

// ==============================================================================
// INTERACTION UI HOOKS (Inject custom [F] Jack In — Breach ECHO-09 Relay hub)
// ==============================================================================

@wrapMethod(InteractionUIBase)
protected cb func OnInitialize() -> Bool {
  let relaySys = MordeakBlackRelaySystem.Get(GetGameInstance());
  if IsDefined(relaySys) {
    relaySys.RegisterUI(this);
  }
  return wrappedMethod();
}

@wrapMethod(InteractionUIBase)
protected cb func OnUninitialize() -> Bool {
  let relaySys = MordeakBlackRelaySystem.Get(GetGameInstance());
  if IsDefined(relaySys) {
    relaySys.RegisterUI(null);
  }
  return wrappedMethod();
}

@wrapMethod(InteractionUIBase)
protected cb func OnDialogsData(value: Variant) -> Bool {
  let relaySys = MordeakBlackRelaySystem.Get(GetGameInstance());
  if !IsDefined(relaySys) || !relaySys.IsShown() {
    return wrappedMethod(value);
  }

  relaySys.RegisterUI(this);
  let hubs = FromVariant<DialogChoiceHubs>(value);
  let hubId = MordeakBlackRelaySystem.HubId();
  let alreadyPresent = false;
  let i = 0;
  while i < ArraySize(hubs.choiceHubs) {
    if hubs.choiceHubs[i].id == hubId {
      alreadyPresent = true;
    }
    i += 1;
  }

  if !alreadyPresent {
    ArrayPush(hubs.choiceHubs, relaySys.GetHub());
  }

  return wrappedMethod(ToVariant(hubs));
}

@wrapMethod(dialogWidgetGameController)
protected func OnInteractionsChanged() -> Void {
  let relaySys = MordeakBlackRelaySystem.Get(GetGameInstance());
  if IsDefined(relaySys) {
    let hubId = MordeakBlackRelaySystem.HubId();
    let i = ArraySize(this.m_data.choiceHubs) - 1;
    while i >= 0 {
      if this.m_data.choiceHubs[i].id == hubId {
        ArrayErase(this.m_data.choiceHubs, i);
      }
      i -= 1;
    }

    if relaySys.IsShown() {
      ArrayPush(this.m_data.choiceHubs, relaySys.GetHub());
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
