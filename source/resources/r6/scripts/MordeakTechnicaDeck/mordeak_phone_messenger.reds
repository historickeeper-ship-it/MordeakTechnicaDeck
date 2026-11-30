// Mordeak Technica Deck - Phone SMS & NightlyNow Core (#28966) Integration
// Sends real Cyberpunk 2077 phone text messages with custom "Mordeak Technica",
// "ECHO-09", and "Nix" contacts, SMS push notifications, persistent chat history,
// and interactive in-phone replies when NightlyNow Core (module NightlyNow.Holo)
// is installed. Automatically falls back to native HUD notifications if not installed.

module MordeakTechnica.Phone

import MordeakTechnica.Settings.*

@if(ModuleExists("NightlyNow.Holo"))
import NightlyNow.Holo.*

// ==============================================================================
// REPLY DELEGATE (Decouples live status replies without circular imports)
// ==============================================================================

public class MordeakPhoneReplyDelegate extends IScriptable {
  public func BuildReply(player: wref<PlayerPuppet>) -> String {
    return "";
  }
}

// ==============================================================================
// NIGHTLYNOW HOLO CONTACT HANDLERS (Compiled only when NightlyNow Core exists)
// ==============================================================================

@if(ModuleExists("NightlyNow.Holo"))
public class MordeakTechnicaContactHandler extends ContactHandler {
  private let m_phoneSys: wref<MordeakPhoneSystem>;
  private let m_messenger: wref<MessengerDialogViewController>;

  public static func Create(phoneSys: ref<MordeakPhoneSystem>) -> ref<MordeakTechnicaContactHandler> {
    let h = new MordeakTechnicaContactHandler();
    h.m_phoneSys = phoneSys;
    return h;
  }

  public func GetHash() -> Int32 {
    return 84210701;
  }

  public func AlwaysTop() -> Bool {
    return false;
  }

  public func CreateContactData(forMessages: Bool) -> ref<ContactData> {
    let count = IsDefined(this.m_phoneSys) ? this.m_phoneSys.GetMordeakMessageCount() : 0;
    let preview = IsDefined(this.m_phoneSys) ? this.m_phoneSys.GetMordeakLastPreview() : "Mordeak Technica Joyware Support";
    let pending = count > 0 && this.HasPendingMessages();

    let data = new ContactData();
    data.hash = this.GetHash();
    data.localizedName = "Mordeak Technica";
    data.contactId = "MordeakTechnicaContact";
    data.id = "MTJOYWARE";
    data.avatarID = t"UIIcon.Mordeak_JoyDeck";
    data.questRelated = count > 0;
    data.isCallable = false;
    if forMessages {
      data.type = MessengerContactType.SingleThread;
      data.lastMesssagePreview = preview;
    } else {
      data.type = MessengerContactType.Contact;
    }
    data.messagesCount = count;
    data.hasMessages = count > 0;
    data.playerIsLastSender = false;
    if pending {
      data.unreadMessegeCount = 1;
      ArrayPush(data.unreadMessages, this.GetHash());
    } else {
      data.unreadMessegeCount = 0;
    }
    return data;
  }

  public func OnDialogOpen(messenger: wref<MessengerDialogViewController>) -> Bool {
    if !IsDefined(messenger) || !IsDefined(this.m_phoneSys) {
      return false;
    }

    this.m_messenger = messenger;
    messenger.ClearMessages();
    messenger.ClearReplies();

    let texts = this.m_phoneSys.GetMordeakTexts();
    let senders = this.m_phoneSys.GetMordeakSenders();
    let count = ArraySize(texts);

    if count == 0 {
      messenger.AddMessage(
        "Welcome to Mordeak Technica Joyware Support. Install our chrome and build your Bed Cred on Jig-Jig Street to unlock ripperdoc firmware upgrades. - MT",
        MessageViewType.Received,
        "Mordeak Technica",
        false
      );
    } else {
      let i = 0;
      while i < count {
        let isPlayer = i < ArraySize(senders) && senders[i] == 1;
        let viewType = isPlayer ? MessageViewType.Sent : MessageViewType.Received;
        let senderName = isPlayer ? "V" : "Mordeak Technica";
        messenger.AddMessage(texts[i], viewType, senderName, false);
        i += 1;
      }
    }

    messenger.AddReply(1, "Check my Joy Deck upgrade clearance.", false, true, true);
    return true;
  }

  public func OnReplySelected(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let playerText = "Check my Joy Deck upgrade clearance.";
    this.m_phoneSys.AppendMordeakEntry(playerText, 1);

    if IsDefined(this.m_messenger) {
      this.m_messenger.ClearReplies();
      this.m_messenger.AddMessage(playerText, MessageViewType.Sent, "V", false);
      this.m_messenger.ShowTypingDots("Mordeak Technica");
    }

    let delaySys = GameInstance.GetDelaySystem(this.m_phoneSys.GetOwnerGame());
    if IsDefined(delaySys) {
      this.QueueTypingDelay(delaySys, 1.2, replyId);
    }
  }

  public func OnTypingFinished(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let replyText = this.m_phoneSys.BuildMordeakLiveStatusReply();
    this.m_phoneSys.AppendMordeakEntry(replyText, 0);

    if IsDefined(this.m_messenger) {
      this.m_messenger.AddMessage(replyText, MessageViewType.Received, "Mordeak Technica", true);
      this.m_messenger.AddReply(1, "Check my Joy Deck upgrade clearance.", false, true, true);
    }
  }
}

@if(ModuleExists("NightlyNow.Holo"))
public class Echo09ContactHandler extends ContactHandler {
  private let m_phoneSys: wref<MordeakPhoneSystem>;
  private let m_messenger: wref<MessengerDialogViewController>;

  public static func Create(phoneSys: ref<MordeakPhoneSystem>) -> ref<Echo09ContactHandler> {
    let h = new Echo09ContactHandler();
    h.m_phoneSys = phoneSys;
    return h;
  }

  public func GetHash() -> Int32 {
    return 84210702;
  }

  public func AlwaysTop() -> Bool {
    return false;
  }

  public func CreateContactData(forMessages: Bool) -> ref<ContactData> {
    let count = IsDefined(this.m_phoneSys) ? this.m_phoneSys.GetEchoMessageCount() : 0;
    let preview = IsDefined(this.m_phoneSys) ? this.m_phoneSys.GetEchoLastPreview() : "Encrypted Channel // Blackwall";
    let pending = count > 0 && this.HasPendingMessages();

    let data = new ContactData();
    data.hash = this.GetHash();
    data.localizedName = "ECHO-09";
    data.contactId = "MordeakEcho09Contact";
    data.id = "ECHO09AI";
    data.avatarID = t"UIIcon.Mordeak_BlackDeck";
    data.questRelated = count > 0;
    data.isCallable = false;
    if forMessages {
      data.type = MessengerContactType.SingleThread;
      data.lastMesssagePreview = preview;
    } else {
      data.type = MessengerContactType.Contact;
    }
    data.messagesCount = count;
    data.hasMessages = count > 0;
    data.playerIsLastSender = false;
    if pending {
      data.unreadMessegeCount = 1;
      ArrayPush(data.unreadMessages, this.GetHash());
    } else {
      data.unreadMessegeCount = 0;
    }
    return data;
  }

  public func OnDialogOpen(messenger: wref<MessengerDialogViewController>) -> Bool {
    if !IsDefined(messenger) || !IsDefined(this.m_phoneSys) {
      return false;
    }

    this.m_messenger = messenger;
    messenger.ClearMessages();
    messenger.ClearReplies();

    let texts = this.m_phoneSys.GetEchoTexts();
    let senders = this.m_phoneSys.GetEchoSenders();
    let count = ArraySize(texts);

    if count == 0 {
      messenger.AddMessage(
        "[ECHO-09]: Encrypted channel dormant. Complete prior Mordeak cyberdeck progression to establish contact.",
        MessageViewType.Received,
        "ECHO-09",
        false
      );
    } else {
      let i = 0;
      while i < count {
        let isPlayer = i < ArraySize(senders) && senders[i] == 1;
        let viewType = isPlayer ? MessageViewType.Sent : MessageViewType.Received;
        let senderName = isPlayer ? "V" : "ECHO-09";
        messenger.AddMessage(texts[i], viewType, senderName, false);
        i += 1;
      }
    }

    messenger.AddReply(1, "Resend current access point / target coordinates.", true, true, true);
    return true;
  }

  public func OnReplySelected(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let playerText = "Resend current access point / target coordinates.";
    this.m_phoneSys.AppendEchoEntry(playerText, 1);

    if IsDefined(this.m_messenger) {
      this.m_messenger.ClearReplies();
      this.m_messenger.AddMessage(playerText, MessageViewType.Sent, "V", false);
      this.m_messenger.ShowTypingDots("ECHO-09");
    }

    let delaySys = GameInstance.GetDelaySystem(this.m_phoneSys.GetOwnerGame());
    if IsDefined(delaySys) {
      this.QueueTypingDelay(delaySys, 1.0, replyId);
    }
  }

  public func OnTypingFinished(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let replyText = this.m_phoneSys.BuildEchoLiveStatusReply();
    this.m_phoneSys.AppendEchoEntry(replyText, 0);

    if IsDefined(this.m_messenger) {
      this.m_messenger.AddMessage(replyText, MessageViewType.Received, "ECHO-09", true);
      this.m_messenger.AddReply(1, "Resend current access point / target coordinates.", true, true, true);
    }
  }
}

@if(ModuleExists("NightlyNow.Holo"))
public class NixContactHandler extends ContactHandler {
  private let m_phoneSys: wref<MordeakPhoneSystem>;
  private let m_messenger: wref<MessengerDialogViewController>;

  public static func Create(phoneSys: ref<MordeakPhoneSystem>) -> ref<NixContactHandler> {
    let h = new NixContactHandler();
    h.m_phoneSys = phoneSys;
    return h;
  }

  public func GetHash() -> Int32 {
    return 84210703;
  }

  public func AlwaysTop() -> Bool {
    return false;
  }

  public func CreateContactData(forMessages: Bool) -> ref<ContactData> {
    let count = IsDefined(this.m_phoneSys) ? this.m_phoneSys.GetNixMessageCount() : 0;
    let preview = IsDefined(this.m_phoneSys) ? this.m_phoneSys.GetNixLastPreview() : "Afterlife Netrunner // Dark Relay";
    let pending = count > 0 && this.HasPendingMessages();

    let data = new ContactData();
    data.hash = this.GetHash();
    data.localizedName = "Nix";
    data.contactId = "MordeakNixContact";
    data.id = "NIXRELAY";
    data.avatarID = t"UIIcon.Mordeak_NetDeck";
    data.questRelated = count > 0;
    data.isCallable = false;
    if forMessages {
      data.type = MessengerContactType.SingleThread;
      data.lastMesssagePreview = preview;
    } else {
      data.type = MessengerContactType.Contact;
    }
    data.messagesCount = count;
    data.hasMessages = count > 0;
    data.playerIsLastSender = false;
    if pending {
      data.unreadMessegeCount = 1;
      ArrayPush(data.unreadMessages, this.GetHash());
    } else {
      data.unreadMessegeCount = 0;
    }
    return data;
  }

  public func OnDialogOpen(messenger: wref<MessengerDialogViewController>) -> Bool {
    if !IsDefined(messenger) || !IsDefined(this.m_phoneSys) {
      return false;
    }

    this.m_messenger = messenger;
    messenger.ClearMessages();
    messenger.ClearReplies();

    let texts = this.m_phoneSys.GetNixTexts();
    let senders = this.m_phoneSys.GetNixSenders();
    let count = ArraySize(texts);

    if count == 0 {
      messenger.AddMessage(
        "[Nix]: Channel quiet, V. Finish your current Mordeak cyberdeck work and keep building your rep — I'll ping you when a job drops.",
        MessageViewType.Received,
        "Nix",
        false
      );
    } else {
      let i = 0;
      while i < count {
        let isPlayer = i < ArraySize(senders) && senders[i] == 1;
        let viewType = isPlayer ? MessageViewType.Sent : MessageViewType.Received;
        let senderName = isPlayer ? "V" : "Nix";
        messenger.AddMessage(texts[i], viewType, senderName, false);
        i += 1;
      }
    }

    messenger.AddReply(1, "Resend Dark Relay coordinates / mission status.", true, true, true);
    return true;
  }

  public func OnReplySelected(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let playerText = "Resend Dark Relay coordinates / mission status.";
    this.m_phoneSys.AppendNixEntry(playerText, 1);

    if IsDefined(this.m_messenger) {
      this.m_messenger.ClearReplies();
      this.m_messenger.AddMessage(playerText, MessageViewType.Sent, "V", false);
      this.m_messenger.ShowTypingDots("Nix");
    }

    let delaySys = GameInstance.GetDelaySystem(this.m_phoneSys.GetOwnerGame());
    if IsDefined(delaySys) {
      this.QueueTypingDelay(delaySys, 1.0, replyId);
    }
  }

  public func OnTypingFinished(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let replyText = this.m_phoneSys.BuildNixLiveStatusReply();
    this.m_phoneSys.AppendNixEntry(replyText, 0);

    if IsDefined(this.m_messenger) {
      this.m_messenger.AddMessage(replyText, MessageViewType.Received, "Nix", true);
      this.m_messenger.AddReply(1, "Resend Dark Relay coordinates / mission status.", true, true, true);
    }
  }
}

// ==============================================================================
// MAIN PHONE MESSENGER SYSTEM (Save-Persistent Thread History + NightlyNow Bridge)
// ==============================================================================

public class MordeakPhoneSystem extends ScriptableSystem {
  private let m_mordeakTexts: array<String>;
  private let m_mordeakSenders: array<Int32>;
  private let m_echoTexts: array<String>;
  private let m_echoSenders: array<Int32>;
  private let m_nixTexts: array<String>;
  private let m_nixSenders: array<Int32>;

  private let m_mordeakDelegate: ref<MordeakPhoneReplyDelegate>;
  private let m_echoDelegate: ref<MordeakPhoneReplyDelegate>;
  private let m_nixDelegate: ref<MordeakPhoneReplyDelegate>;
  private let m_contactsRegistered: Bool;

  @if(ModuleExists("NightlyNow.Holo"))
  private let m_mordeakContact: ref<MordeakTechnicaContactHandler>;

  @if(ModuleExists("NightlyNow.Holo"))
  private let m_echoContact: ref<Echo09ContactHandler>;

  @if(ModuleExists("NightlyNow.Holo"))
  private let m_nixContact: ref<NixContactHandler>;

  public static func Get(game: GameInstance) -> ref<MordeakPhoneSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Phone.MordeakPhoneSystem") as MordeakPhoneSystem;
  }

  public func GetOwnerGame() -> GameInstance {
    return this.GetGameInstance();
  }

  private func OnAttach() -> Void {
    this.m_contactsRegistered = false;
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
  }

  private func OnDetach() -> Void {
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.UnregisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.UnregisterHoloContacts();
    this.m_contactsRegistered = false;
  }

  protected cb func OnSessionReady(event: ref<GameSessionEvent>) -> Void {
    if event.IsPreGame() {
      return;
    }
    this.m_contactsRegistered = false;
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactsRegistered(player);
    }
  }

  public func SetMordeakReplyDelegate(del: ref<MordeakPhoneReplyDelegate>) -> Void {
    this.m_mordeakDelegate = del;
  }

  public func SetEchoReplyDelegate(del: ref<MordeakPhoneReplyDelegate>) -> Void {
    this.m_echoDelegate = del;
  }

  public func SetNixReplyDelegate(del: ref<MordeakPhoneReplyDelegate>) -> Void {
    this.m_nixDelegate = del;
  }

  public func BuildMordeakLiveStatusReply() -> String {
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(this.m_mordeakDelegate) && IsDefined(player) {
      let text = this.m_mordeakDelegate.BuildReply(player);
      if NotEquals(text, "") {
        return text;
      }
    }
    return "Account status online. Upgrade your Joy Deck at any supported Night City ripperdoc once your Negotiable Affection Bed Cred reaches the next tier (T2: 2, T3: 4, T4: 7, T5: 10). - MT";
  }

  public func BuildEchoLiveStatusReply() -> String {
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(this.m_echoDelegate) && IsDefined(player) {
      let text = this.m_echoDelegate.BuildReply(player);
      if NotEquals(text, "") {
        return text;
      }
    }
    return "[ECHO-09]: Signal nominal. Check your map markers or press F8 -> Black Deck to review active coordinates.";
  }

  public func BuildNixLiveStatusReply() -> String {
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(this.m_nixDelegate) && IsDefined(player) {
      let text = this.m_nixDelegate.BuildReply(player);
      if NotEquals(text, "") {
        return text;
      }
    }
    return "[Nix]: Check your map markers or press F8 -> Net Deck to review your Dark Relay coordinates.";
  }

  // ============================================================================
  // PUBLIC SMS ENTRY POINTS (Used by Joy Ripper, Joy, Net & Black Deck Quests)
  // ============================================================================

  public func SendMordeakSMS(body: String) -> Void {
    LogChannel(n"MordeakPhone", "[Mordeak Technica] " + body);
    this.AppendMordeakEntry(body, 0);
    this.MarkContactUnlocked(84210701);

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, 84210701, false);
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let preferSMS = !IsDefined(settings) || Equals(settings.notificationStyle, MordeakNotificationStyle.TextMessage);
    if preferSMS && this.PushHoloSMS(84210701, "Mordeak Technica", body) {
      return;
    }

    this.ShowHudFallback("Mordeak Technica: " + body);
  }

  public func SendEcho09SMS(body: String) -> Void {
    LogChannel(n"MordeakPhone", "[ECHO-09] " + body);
    this.AppendEchoEntry(body, 0);
    this.MarkContactUnlocked(84210702);

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, 84210702, false);
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let preferSMS = !IsDefined(settings) || Equals(settings.notificationStyle, MordeakNotificationStyle.TextMessage);
    if preferSMS && this.PushHoloSMS(84210702, "ECHO-09", body) {
      return;
    }

    this.ShowHudFallback(body);
  }

  public func SendNixSMS(body: String) -> Void {
    LogChannel(n"MordeakPhone", "[Nix] " + body);
    this.AppendNixEntry(body, 0);
    this.MarkContactUnlocked(84210703);

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, 84210703, false);
    }

    let settings = MordeakDeckSettings.Get(this.GetGameInstance());
    if IsDefined(settings) && (!settings.showUnlockNotifications || Equals(settings.notificationStyle, MordeakNotificationStyle.Silent)) {
      return;
    }

    let preferSMS = !IsDefined(settings) || Equals(settings.notificationStyle, MordeakNotificationStyle.TextMessage);
    if preferSMS && this.PushHoloSMS(84210703, "Nix", body) {
      return;
    }

    this.ShowHudFallback(body);
  }

  // ============================================================================
  // THREAD HISTORY HELPERS (Capped at 25 messages per contact)
  // ============================================================================

  public func AppendMordeakEntry(body: String, senderType: Int32) -> Void {
    ArrayPush(this.m_mordeakTexts, body);
    ArrayPush(this.m_mordeakSenders, senderType);
    while ArraySize(this.m_mordeakTexts) > 25 {
      ArrayErase(this.m_mordeakTexts, 0);
      if ArraySize(this.m_mordeakSenders) > 0 {
        ArrayErase(this.m_mordeakSenders, 0);
      }
    }
  }

  public func AppendEchoEntry(body: String, senderType: Int32) -> Void {
    ArrayPush(this.m_echoTexts, body);
    ArrayPush(this.m_echoSenders, senderType);
    while ArraySize(this.m_echoTexts) > 25 {
      ArrayErase(this.m_echoTexts, 0);
      if ArraySize(this.m_echoSenders) > 0 {
        ArrayErase(this.m_echoSenders, 0);
      }
    }
  }

  public func AppendNixEntry(body: String, senderType: Int32) -> Void {
    ArrayPush(this.m_nixTexts, body);
    ArrayPush(this.m_nixSenders, senderType);
    while ArraySize(this.m_nixTexts) > 25 {
      ArrayErase(this.m_nixTexts, 0);
      if ArraySize(this.m_nixSenders) > 0 {
        ArrayErase(this.m_nixSenders, 0);
      }
    }
  }

  public func GetMordeakMessageCount() -> Int32 {
    return ArraySize(this.m_mordeakTexts);
  }

  public func GetEchoMessageCount() -> Int32 {
    return ArraySize(this.m_echoTexts);
  }

  public func GetNixMessageCount() -> Int32 {
    return ArraySize(this.m_nixTexts);
  }

  public func GetMordeakTexts() -> array<String> {
    return this.m_mordeakTexts;
  }

  public func GetMordeakSenders() -> array<Int32> {
    return this.m_mordeakSenders;
  }

  public func GetEchoTexts() -> array<String> {
    return this.m_echoTexts;
  }

  public func GetEchoSenders() -> array<Int32> {
    return this.m_echoSenders;
  }

  public func GetNixTexts() -> array<String> {
    return this.m_nixTexts;
  }

  public func GetNixSenders() -> array<Int32> {
    return this.m_nixSenders;
  }

  public func GetMordeakLastPreview() -> String {
    let count = ArraySize(this.m_mordeakTexts);
    if count <= 0 {
      return "Mordeak Technica Joyware Support";
    }
    return this.TruncatePreview(this.m_mordeakTexts[count - 1]);
  }

  public func GetEchoLastPreview() -> String {
    let count = ArraySize(this.m_echoTexts);
    if count <= 0 {
      return "Encrypted Channel // Blackwall";
    }
    return this.TruncatePreview(this.m_echoTexts[count - 1]);
  }

  public func GetNixLastPreview() -> String {
    let count = ArraySize(this.m_nixTexts);
    if count <= 0 {
      return "Afterlife Netrunner // Dark Relay";
    }
    return this.TruncatePreview(this.m_nixTexts[count - 1]);
  }

  private func TruncatePreview(text: String) -> String {
    if StrLen(text) > 90 {
      return StrLeft(text, 87) + "...";
    }
    return text;
  }

  // ============================================================================
  // CONTACT UNLOCK STATE (Hidden in phone book until first message received)
  // ============================================================================

  private func IsContactUnlocked(contactHash: Int32) -> Bool {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return false;
    }

    if contactHash == 84210701 {
      return quests.GetFact(n"mordeak_contact_mt_unlocked") > 0
        || quests.GetFact(n"mordeak_qc_phase") >= 2
        || quests.GetFact(n"mordeak_joy_deck_unlocked") > 0;
    }
    if contactHash == 84210702 {
      return quests.GetFact(n"mordeak_contact_echo_unlocked") > 0
        || quests.GetFact(n"mordeak_bd_quest_phase") >= 1;
    }
    if contactHash == 84210703 {
      return quests.GetFact(n"mordeak_contact_nix_unlocked") > 0
        || quests.GetFact(n"mordeak_nd_quest_phase") >= 1;
    }
    return false;
  }

  private func MarkContactUnlocked(contactHash: Int32) -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }

    if contactHash == 84210701 {
      quests.SetFact(n"mordeak_contact_mt_unlocked", 1);
    } else if contactHash == 84210702 {
      quests.SetFact(n"mordeak_contact_echo_unlocked", 1);
    } else if contactHash == 84210703 {
      quests.SetFact(n"mordeak_contact_nix_unlocked", 1);
    }
  }

  // ============================================================================
  // NIGHTLYNOW CORE BRIDGE (With automatic no-op fallback if not installed)
  // ============================================================================

  private func EnsureContactsRegistered(player: ref<PlayerPuppet>) -> Void {
    if this.m_contactsRegistered || !IsDefined(player) {
      return;
    }
    this.RegisterHoloContacts(player);
  }

  @if(ModuleExists("NightlyNow.Holo"))
  private func RegisterHoloContacts(player: ref<PlayerPuppet>) -> Void {
    let holoSystem = HoloSystem.Get(player);
    if !IsDefined(holoSystem) {
      return;
    }

    // Only restore contacts that have already messaged V in this playthrough
    if this.IsContactUnlocked(84210701) {
      this.EnsureContactRegistered(player, 84210701, true);
    }
    if this.IsContactUnlocked(84210702) {
      this.EnsureContactRegistered(player, 84210702, true);
    }
    if this.IsContactUnlocked(84210703) {
      this.EnsureContactRegistered(player, 84210703, true);
    }

    this.m_contactsRegistered = true;
    LogChannel(n"MordeakPhone", "Synced unlocked Mordeak contacts with NightlyNow Core HoloSystem.");
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func RegisterHoloContacts(player: ref<PlayerPuppet>) -> Void {
    this.m_contactsRegistered = true;
  }

  @if(ModuleExists("NightlyNow.Holo"))
  private func EnsureContactRegistered(player: ref<PlayerPuppet>, contactHash: Int32, markReadIfEmpty: Bool) -> Void {
    let holoSystem = HoloSystem.Get(player);
    if !IsDefined(holoSystem) {
      return;
    }

    if contactHash == 84210701 {
      if !IsDefined(this.m_mordeakContact) {
        this.m_mordeakContact = MordeakTechnicaContactHandler.Create(this);
      }
      if !holoSystem.IsContact(this.m_mordeakContact.GetHash()) {
        holoSystem.AddContact(this.m_mordeakContact);
        if markReadIfEmpty && this.GetMordeakMessageCount() == 0 {
          holoSystem.MarkContactRead(this.m_mordeakContact.GetHash());
        }
        holoSystem.RefreshPhoneContacts();
      }
    } else if contactHash == 84210702 {
      if !IsDefined(this.m_echoContact) {
        this.m_echoContact = Echo09ContactHandler.Create(this);
      }
      if !holoSystem.IsContact(this.m_echoContact.GetHash()) {
        holoSystem.AddContact(this.m_echoContact);
        if markReadIfEmpty && this.GetEchoMessageCount() == 0 {
          holoSystem.MarkContactRead(this.m_echoContact.GetHash());
        }
        holoSystem.RefreshPhoneContacts();
      }
    } else if contactHash == 84210703 {
      if !IsDefined(this.m_nixContact) {
        this.m_nixContact = NixContactHandler.Create(this);
      }
      if !holoSystem.IsContact(this.m_nixContact.GetHash()) {
        holoSystem.AddContact(this.m_nixContact);
        if markReadIfEmpty && this.GetNixMessageCount() == 0 {
          holoSystem.MarkContactRead(this.m_nixContact.GetHash());
        }
        holoSystem.RefreshPhoneContacts();
      }
    }
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func EnsureContactRegistered(player: ref<PlayerPuppet>, contactHash: Int32, markReadIfEmpty: Bool) -> Void {
  }

  @if(ModuleExists("NightlyNow.Holo"))
  private func UnregisterHoloContacts() -> Void {
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      let holoSystem = HoloSystem.Get(player);
      if IsDefined(holoSystem) {
        if IsDefined(this.m_mordeakContact) {
          holoSystem.RemoveContact(this.m_mordeakContact);
        }
        if IsDefined(this.m_echoContact) {
          holoSystem.RemoveContact(this.m_echoContact);
        }
        if IsDefined(this.m_nixContact) {
          holoSystem.RemoveContact(this.m_nixContact);
        }
      }
    }
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func UnregisterHoloContacts() -> Void {
  }

  @if(ModuleExists("NightlyNow.Holo"))
  private func PushHoloSMS(contactHash: Int32, senderTitle: String, fullBody: String) -> Bool {
    let player = GetPlayer(this.GetGameInstance());
    if !IsDefined(player) {
      return false;
    }

    this.EnsureContactRegistered(player, contactHash, false);

    let holoSystem = HoloSystem.Get(player);
    if !IsDefined(holoSystem) {
      return false;
    }

    holoSystem.SendPushNotification(contactHash, senderTitle, this.TruncatePreview(fullBody));
    holoSystem.RefreshPhoneContacts();
    return true;
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func PushHoloSMS(contactHash: Int32, senderTitle: String, fullBody: String) -> Bool {
    return false;
  }

  private func ShowHudFallback(message: String) -> Void {
    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 8.0;
    msg.message = message;
    GameInstance.GetBlackboardSystem(this.GetGameInstance())
      .Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
  }
}
