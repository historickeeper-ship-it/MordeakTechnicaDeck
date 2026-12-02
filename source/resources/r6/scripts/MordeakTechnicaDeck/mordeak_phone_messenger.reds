// Mordeak Technica Deck - Phone SMS, NightlyNow Core (#28966) & Better Phone UI Integration
// Sends real Cyberpunk 2077 phone text messages with custom "Mordeak Technica",
// "ECHO-09", and "Nix" contacts, SMS push notifications, chat history, and
// interactive in-phone replies for both NightlyNow Core (NightlyNow.Holo) and
// Better Phone UI (BetterPhoneUI.API). Falls back to native HUD notifications if neither is installed.

module MordeakTechnica.Phone

import MordeakTechnica.Settings.*

@if(ModuleExists("NightlyNow.Holo"))
import NightlyNow.Holo.*

@if(ModuleExists("BetterPhoneUI.API"))
import BetterPhoneUI.API.*

// ==============================================================================
// REPLY DELEGATE & TYPING CALLBACK
// ==============================================================================

public class MordeakPhoneReplyDelegate extends IScriptable {
  public func BuildReply(player: wref<PlayerPuppet>) -> String {
    return "";
  }
}

@if(ModuleExists("BetterPhoneUI.API"))
public class MordeakBPUTypingCallback extends DelayCallback {
  private let m_phoneSys: wref<MordeakPhoneSystem>;
  private let m_contactHash: Int32;
  private let m_replyId: Int32;

  public static func Create(phoneSys: wref<MordeakPhoneSystem>, contactHash: Int32, replyId: Int32) -> ref<MordeakBPUTypingCallback> {
    let callback = new MordeakBPUTypingCallback();
    callback.m_phoneSys = phoneSys;
    callback.m_contactHash = contactHash;
    callback.m_replyId = replyId;
    return callback;
  }

  public func Call() -> Void {
    if IsDefined(this.m_phoneSys) {
      this.m_phoneSys.OnBPUTypingFinished(this.m_contactHash, this.m_replyId);
    }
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
    let hasSys = IsDefined(this.m_phoneSys);
    let count = hasSys ? this.m_phoneSys.GetMordeakMessageCount() : 0;
    let unlocked = hasSys && this.m_phoneSys.IsContactUnlocked(this.GetHash());
    let hasDeck = hasSys && this.m_phoneSys.HasJoyDeck();
    let canReply = hasSys && this.m_phoneSys.HasAvailableMordeakReply();
    let preview = hasSys ? this.m_phoneSys.GetMordeakLastPreview() : "Mordeak Technica Joyware Support";
    let hasAnyMessages = count > 0 || unlocked;
    let pending = hasAnyMessages && this.HasPendingMessages();

    let data = new ContactData();
    data.hash = this.GetHash();
    data.localizedName = "Mordeak Technica";
    data.contactId = "MordeakTechnicaContact";
    data.id = "MTJOYWARE";
    data.avatarID = t"UIIcon.Mordeak_JoyDeck";
    data.questRelated = (hasAnyMessages && !hasDeck) || pending;
    data.isCallable = false;
    data.lastMesssagePreview = preview;
    if forMessages {
      data.type = MessengerContactType.SingleThread;
    } else {
      data.type = MessengerContactType.Contact;
    }
    data.messagesCount = count > 0 ? count : (unlocked ? 1 : 0);
    data.hasMessages = hasAnyMessages;
    data.playerIsLastSender = hasSys && this.m_phoneSys.IsMordeakLastSenderPlayer();
    data.playerCanReply = canReply;
    data.hasQuestImportantReply = canReply && !hasDeck;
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

    let hasDeck = this.m_phoneSys.HasJoyDeck();
    let joyPhase = this.m_phoneSys.GetJoyQuestPhase();

    if count == 0 {
      messenger.AddMessage(
        this.m_phoneSys.BuildMordeakLiveStatusReply(),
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

    if hasDeck {
      messenger.AddReply(1, "Check my Joy Deck upgrade clearance.", false, true, true);
    } else if joyPhase <= 3 && !this.m_phoneSys.HasRepliedToJoyPhase(2) {
      messenger.AddReply(2, "Wait — how do you know where I live? What kind of gift are we talking about?", true, true, true);
    }
    return true;
  }

  public func OnReplySelected(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let playerText = "";
    if replyId == 2 {
      playerText = "Wait — how do you know where I live? What kind of gift are we talking about?";
      this.m_phoneSys.MarkRepliedToJoyPhase(2);
    } else if replyId == 3 {
      playerText = "Got it. I'll swing by my H10 apartment and see what you left me.";
      this.m_phoneSys.MarkRepliedToJoyPhase(3);
    } else {
      playerText = "Check my Joy Deck upgrade clearance.";
    }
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

    let replyText = "";
    if replyId == 2 {
      replyText = "Discretion is our specialty, V. The parcel is already waiting inside your Megabuilding H10 apartment — follow the marker on your map and unpack it whenever you're ready. - MT";
    } else if replyId == 3 {
      replyText = "Enjoy the hardware, valued customer. Let us know once you've unpacked it. - MT";
    } else {
      replyText = this.m_phoneSys.BuildMordeakLiveStatusReply();
    }
    this.m_phoneSys.AppendMordeakEntry(replyText, 0);

    if IsDefined(this.m_messenger) {
      this.m_messenger.AddMessage(replyText, MessageViewType.Received, "Mordeak Technica", true);
      if this.m_phoneSys.HasJoyDeck() {
        this.m_messenger.AddReply(1, "Check my Joy Deck upgrade clearance.", false, true, true);
      }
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
    let hasSys = IsDefined(this.m_phoneSys);
    let count = hasSys ? this.m_phoneSys.GetEchoMessageCount() : 0;
    let unlocked = hasSys && this.m_phoneSys.IsContactUnlocked(this.GetHash());
    let hasDeck = hasSys && this.m_phoneSys.HasBlackDeck();
    let canReply = hasSys && this.m_phoneSys.HasAvailableEchoReply();
    let preview = hasSys ? this.m_phoneSys.GetEchoLastPreview() : "Encrypted Channel // Blackwall";
    let hasAnyMessages = count > 0 || unlocked;
    let pending = hasAnyMessages && this.HasPendingMessages();

    let data = new ContactData();
    data.hash = this.GetHash();
    data.localizedName = "ECHO-09";
    data.contactId = "MordeakEcho09Contact";
    data.id = "ECHO09AI";
    data.avatarID = t"UIIcon.Mordeak_BlackDeck";
    data.questRelated = (hasAnyMessages && !hasDeck) || pending;
    data.isCallable = false;
    data.lastMesssagePreview = preview;
    if forMessages {
      data.type = MessengerContactType.SingleThread;
    } else {
      data.type = MessengerContactType.Contact;
    }
    data.messagesCount = count > 0 ? count : (unlocked ? 1 : 0);
    data.hasMessages = hasAnyMessages;
    data.playerIsLastSender = hasSys && this.m_phoneSys.IsEchoLastSenderPlayer();
    data.playerCanReply = canReply;
    data.hasQuestImportantReply = canReply && !hasDeck;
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

    let hasDeck = this.m_phoneSys.HasBlackDeck();
    let blackPhase = this.m_phoneSys.GetBlackQuestPhase();

    if count == 0 {
      messenger.AddMessage(
        this.m_phoneSys.BuildEchoLiveStatusReply(),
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

    if hasDeck {
      if !this.m_phoneSys.HasRepliedToBlackPhase(7) {
        messenger.AddReply(7, "Got the Black Deck. What exactly did I just jack into?", false, true, true);
      } else {
        messenger.AddReply(1, "Check my Black Deck upgrade clearance.", false, true, true);
      }
    } else if blackPhase == 8 && !this.m_phoneSys.HasRepliedToBlackPhase(8) {
      messenger.AddReply(8, "Got your signal. Ping me once those files finish decoding.", true, true, true);
    } else if blackPhase == 1 && !this.m_phoneSys.HasRepliedToBlackPhase(1) {
      messenger.AddReply(11, "Who the hell are you — and why should I chase Vance's trace?", true, true, true);
    } else if blackPhase == 2 && !this.m_phoneSys.HasRepliedToBlackPhase(2) {
      messenger.AddReply(12, "Pulled the trace. Heading for Jig-Jig Street next.", true, true, true);
    } else if blackPhase == 3 && !this.m_phoneSys.HasRepliedToBlackPhase(3) {
      messenger.AddReply(13, "Got the packet dump. Santo Domingo substation, right?", true, true, true);
    } else if blackPhase == 4 && !this.m_phoneSys.HasRepliedToBlackPhase(4) {
      messenger.AddReply(14, "One hop left. Moving on Pacifica Coastview.", true, true, true);
    } else if blackPhase == 5 && !this.m_phoneSys.HasRepliedToBlackPhase(5) {
      messenger.AddReply(15, "Got the lock on Vance. Heading to Coastview Pier.", true, true, true);
    } else if blackPhase == 6 && !this.m_phoneSys.HasRepliedToBlackPhase(6) {
      messenger.AddReply(16, "Vance is flatlined. Grabbing the deck now.", true, true, true);
    }
    return true;
  }

  public func OnReplySelected(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let playerText = "";
    switch replyId {
      case 8:
        playerText = "Got your signal. Ping me once those files finish decoding.";
        this.m_phoneSys.MarkRepliedToBlackPhase(8);
        break;
      case 11:
        playerText = "Who the hell are you — and why should I chase Vance's trace?";
        this.m_phoneSys.MarkRepliedToBlackPhase(1);
        break;
      case 12:
        playerText = "Pulled the trace. Heading for Jig-Jig Street next.";
        this.m_phoneSys.MarkRepliedToBlackPhase(2);
        break;
      case 13:
        playerText = "Got the packet dump. Santo Domingo substation, right?";
        this.m_phoneSys.MarkRepliedToBlackPhase(3);
        break;
      case 14:
        playerText = "One hop left. Moving on Pacifica Coastview.";
        this.m_phoneSys.MarkRepliedToBlackPhase(4);
        break;
      case 15:
        playerText = "Got the lock on Vance. Heading to Coastview Pier.";
        this.m_phoneSys.MarkRepliedToBlackPhase(5);
        break;
      case 16:
        playerText = "Vance is flatlined. Grabbing the deck now.";
        this.m_phoneSys.MarkRepliedToBlackPhase(6);
        break;
      case 7:
        playerText = "Got the Black Deck. What exactly did I just jack into?";
        this.m_phoneSys.MarkRepliedToBlackPhase(7);
        break;
      default:
        playerText = "Check my Black Deck upgrade clearance.";
        break;
    }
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

    let replyText = "";
    switch replyId {
      case 8:
        replyText = "[ECHO-09]: Acknowledged. Decryption routines remain active — I will transmit the first relay coordinates as soon as your neural headroom stabilizes.";
        break;
      case 11:
        replyText = "[ECHO-09]: Names mean nothing beyond the Wall. Breach an access point at Kabuki Market and you'll see what Vance stole — and why you want it.";
        break;
      case 12:
        replyText = "[ECHO-09]: Tyger Claws node won't hold you long. Breach an access point on Jig-Jig Street and feed me the dump.";
        break;
      case 13:
        replyText = "[ECHO-09]: Confirmed. Vance's scav crew routed through Rancho Coronado Substation. Breach the relay there to narrow the lock.";
        break;
      case 14:
        replyText = "[ECHO-09]: Final node sits along the Coastview strip outside Dogtown's wall. Crack it and I'll hand you Vance's exact position.";
        break;
      case 15:
        replyText = "[ECHO-09]: Vance is running military-grade ICE. Put him down and pull the prototype off his body.";
        break;
      case 16:
        replyText = "[ECHO-09]: Move fast, V — NetWatch sweepers will be on that pier any minute.";
        break;
      case 7:
        replyText = "[ECHO-09]: Something NetWatch buried for a reason. Upgrade it through Tier 5 at any ripperdoc when your neural port can handle the strain — and watch the backlash.";
        break;
      default:
        replyText = this.m_phoneSys.BuildBlackDeckOwnedStatusReply();
        break;
    }
    this.m_phoneSys.AppendEchoEntry(replyText, 0);

    if IsDefined(this.m_messenger) {
      this.m_messenger.AddMessage(replyText, MessageViewType.Received, "ECHO-09", true);
      if this.m_phoneSys.HasBlackDeck() {
        this.m_messenger.AddReply(1, "Check my Black Deck upgrade clearance.", false, true, true);
      }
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
    let hasSys = IsDefined(this.m_phoneSys);
    let count = hasSys ? this.m_phoneSys.GetNixMessageCount() : 0;
    let unlocked = hasSys && this.m_phoneSys.IsContactUnlocked(this.GetHash());
    let hasDeck = hasSys && this.m_phoneSys.HasNetDeck();
    let canReply = hasSys && this.m_phoneSys.HasAvailableNixReply();
    let preview = hasSys ? this.m_phoneSys.GetNixLastPreview() : "Afterlife Netrunner // Dark Relay";
    let hasAnyMessages = count > 0 || unlocked;
    let pending = hasAnyMessages && this.HasPendingMessages();

    let data = new ContactData();
    data.hash = this.GetHash();
    data.localizedName = "Nix";
    data.contactId = "MordeakNixContact";
    data.id = "NIXRELAY";
    data.avatarID = t"UIIcon.Mordeak_NetDeck";
    data.questRelated = (hasAnyMessages && !hasDeck) || pending;
    data.isCallable = false;
    data.lastMesssagePreview = preview;
    if forMessages {
      data.type = MessengerContactType.SingleThread;
    } else {
      data.type = MessengerContactType.Contact;
    }
    data.messagesCount = count > 0 ? count : (unlocked ? 1 : 0);
    data.hasMessages = hasAnyMessages;
    data.playerIsLastSender = hasSys && this.m_phoneSys.IsNixLastSenderPlayer();
    data.playerCanReply = canReply;
    data.hasQuestImportantReply = canReply && !hasDeck;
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

    let hasDeck = this.m_phoneSys.HasNetDeck();
    let netPhase = this.m_phoneSys.GetNetQuestPhase();

    if count == 0 {
      messenger.AddMessage(
        this.m_phoneSys.BuildNixLiveStatusReply(),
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

    if hasDeck {
      if !this.m_phoneSys.HasRepliedToNetPhase(4) {
        messenger.AddReply(4, "Net Deck's unlocked and ready. Clean work, Nix.", false, true, true);
      }
    } else if netPhase == 1 && !this.m_phoneSys.HasRepliedToNetPhase(1) {
      messenger.AddReply(11, "NetWatch spying on Megabuilding H11? On my way — what am I walking into?", true, true, true);
    } else if netPhase == 2 && !this.m_phoneSys.HasRepliedToNetPhase(2) {
      messenger.AddReply(12, "NetWatch detail's down. You said the Boss has the Net Deck?", true, true, true);
    } else if netPhase == 3 && !this.m_phoneSys.HasRepliedToNetPhase(3) {
      messenger.AddReply(13, "Got the locked Net Deck off their Boss. Jacking into the van's Access Point now.", true, true, true);
    } else if netPhase == 5 && !this.m_phoneSys.HasRepliedToNetPhase(5) {
      messenger.AddReply(15, "Sending you the firmware header now, Nix. Ping me once it cracks.", true, true, true);
    }
    return true;
  }

  public func OnReplySelected(replyId: Int32) {
    if !IsDefined(this.m_phoneSys) {
      return;
    }

    let playerText = "";
    switch replyId {
      case 11:
        playerText = "NetWatch spying on Megabuilding H11? On my way — what am I walking into?";
        this.m_phoneSys.MarkRepliedToNetPhase(1);
        break;
      case 12:
        playerText = "NetWatch detail's down. You said the Boss has the Net Deck?";
        this.m_phoneSys.MarkRepliedToNetPhase(2);
        break;
      case 13:
        playerText = "Got the locked Net Deck off their Boss. Jacking into the van's Access Point now.";
        this.m_phoneSys.MarkRepliedToNetPhase(3);
        break;
      case 15:
        playerText = "Sending you the firmware header now, Nix. Ping me once it cracks.";
        this.m_phoneSys.MarkRepliedToNetPhase(5);
        break;
      default:
        playerText = "Net Deck's unlocked and ready. Clean work, Nix.";
        this.m_phoneSys.MarkRepliedToNetPhase(4);
        break;
    }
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

    let replyText = "";
    switch replyId {
      case 11:
        replyText = "[Nix]: Four-agent NetWatch crew guarding a surveillance van in Northside, led by a Senior Netrunner working the van's Access Point. Drop their detail and pull that Net Deck off the Boss.";
        break;
      case 12:
        replyText = "[Nix]: Yeah — pull the locked Mordeak Technica Net Deck off their Senior Netrunner's body, then jack into the van's Access Point to rip the unlock code.";
        break;
      case 13:
        replyText = "[Nix]: Crack their ICE and pull the cipher clean. If the port locks you out, let me know — I'll see what I can brute-force from the Afterlife.";
        break;
      case 15:
        replyText = "[Nix]: Header received — feeding it into my Afterlife rig now. Give me a day or so, V. I'll text you the second your Net Deck unlock code pops.";
        break;
      default:
        replyText = "[Nix]: Told you it was worth the heat. Slot it at any ripperdoc and upgrade that chassis through Tier 5 when you're ready to run the whole grid.";
        break;
    }
    this.m_phoneSys.AppendNixEntry(replyText, 0);

    if IsDefined(this.m_messenger) {
      this.m_messenger.AddMessage(replyText, MessageViewType.Received, "Nix", true);
    }
  }
}

// ==============================================================================
// MAIN PHONE MESSENGER SYSTEM (Save-Persistent Thread History + NightlyNow Bridge)
// ==============================================================================

public class MordeakPhoneSystem extends ScriptableSystem {
  // Note: REDengine does not allow persistent String / array<String> fields.
  // Thread history is kept in memory during play and cleanly reconstructed from
  // save-persistent quest phases & facts on every Session/Ready via SyncQuestThreadWithLiveState.
  private let m_mordeakTexts: array<String>;
  private let m_mordeakSenders: array<Int32>;
  private let m_echoTexts: array<String>;
  private let m_echoSenders: array<Int32>;
  private let m_nixTexts: array<String>;
  private let m_nixSenders: array<Int32>;

  // Tracks which quest phase was last synced into each contact's SMS thread
  private persistent let m_mordeakSyncedPhase: Int32;
  private persistent let m_echoSyncedPhase: Int32;
  private persistent let m_nixSyncedPhase: Int32;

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

  private let m_bpuMordeakCreated: Bool;
  private let m_bpuEchoCreated: Bool;
  private let m_bpuNixCreated: Bool;
  private let m_bpuMordeakReplyId: Int32;
  private let m_bpuEchoReplyId: Int32;
  private let m_bpuNixReplyId: Int32;

  public static func Get(game: GameInstance) -> ref<MordeakPhoneSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"MordeakTechnica.Phone.MordeakPhoneSystem") as MordeakPhoneSystem;
  }

  public func GetOwnerGame() -> GameInstance {
    return this.GetGameInstance();
  }

  private func OnAttach() -> Void {
    this.m_contactsRegistered = false;
    this.ResetBPUState();
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.RegisterBetterPhoneCallbacks();
  }

  private func OnDetach() -> Void {
    let callbacks = GameInstance.GetCallbackSystem();
    if IsDefined(callbacks) {
      callbacks.UnregisterCallback(n"Session/Ready", this, n"OnSessionReady");
    }
    this.UnregisterBetterPhoneCallbacks();
    this.UnregisterHoloContacts();
    ArrayClear(this.m_mordeakTexts);
    ArrayClear(this.m_mordeakSenders);
    ArrayClear(this.m_echoTexts);
    ArrayClear(this.m_echoSenders);
    ArrayClear(this.m_nixTexts);
    ArrayClear(this.m_nixSenders);
    this.m_contactsRegistered = false;
    this.ResetBPUState();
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
    this.SyncAllUnlockedBPUContacts();
  }

  private func ResetBPUState() -> Void {
    this.m_bpuMordeakCreated = false;
    this.m_bpuEchoCreated = false;
    this.m_bpuNixCreated = false;
    this.m_bpuMordeakReplyId = 0;
    this.m_bpuEchoReplyId = 0;
    this.m_bpuNixReplyId = 0;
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
    if !this.HasJoyDeck() {
      let joyPhase = this.GetJoyQuestPhase();
      if joyPhase >= 2 && joyPhase <= 3 {
        return "Valued customer. Your interest in Mordeak Technica has not gone unnoticed. A gift awaits at your residence. - MT\n[OBJECTIVE: Open the Mordeak Technica parcel inside your Megabuilding H10 apartment to claim your Tier 1 Joy Deck.]";
      }
    }
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(this.m_mordeakDelegate) && IsDefined(player) {
      let text = this.m_mordeakDelegate.BuildReply(player);
      if NotEquals(text, "") {
        return text;
      }
    }
    if this.HasJoyDeck() {
      return "Welcome to the Joyware family. Use your gift wisely. - Mordeak Technica\n[QUEST COMPLETE - VALUED CUSTOMER: Tier 1 Joy Deck & 500 Eddies claimed. No further quest steps here — install at any ripperdoc and upgrade through Tier 5 as your Bed Cred grows.]";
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
    if this.HasBlackDeck() {
      return "[ECHO-09]: Deck transfer verified. The Tier 1 Black Deck is yours, V.\n[QUEST COMPLETE - SIGNAL BEYOND THE WALL: No further quest steps — install at any ripperdoc and upgrade through Tier 5 (Lv.55 / Street Cred 50) to unshackle THE BLACKWALL.]";
    }
    let blackPhase = this.GetBlackQuestPhase();
    switch blackPhase {
      case 8:
        return "[ECHO-09]: Encrypted Black Deck files are still decoding.\n[STATUS: Reach Level 35 to receive Clue 1/4 coordinates.]";
      case 1:
        return "[ECHO-09]: Trace active.\n[OBJECTIVE: Hack an outdoor Access Point at Kabuki Market in Watson (Clue 1/4).]";
      case 2:
        return "[ECHO-09]: Clue 1/4 decoded.\n[OBJECTIVE: Hack an outdoor Access Point on Jig-Jig Street in Westbrook (Clue 2/4).]";
      case 3:
        return "[ECHO-09]: Clue 2/4 decoded.\n[OBJECTIVE: Hack an outdoor Access Point at Rancho Coronado in Santo Domingo (Clue 3/4).]";
      case 4:
        return "[ECHO-09]: Clue 3/4 decoded.\n[OBJECTIVE: Hack an outdoor Access Point at Pacifica Coastview (Clue 4/4).]";
      case 5:
        return "[ECHO-09]: Target locked.\n[OBJECTIVE: Eliminate Vektor Vance and his kill-team at the Coastview Pier lot in Pacifica.]";
      case 6:
        return "[ECHO-09]: Flatline confirmed.\n[OBJECTIVE: Loot the Tier 1 Black Deck off Vektor Vance's body.]";
      default:
        return "[ECHO-09]: Signal nominal. Check your Quest Journal for active relay coordinates.";
    }
  }

  public func BuildNixLiveStatusReply() -> String {
    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(this.m_nixDelegate) && IsDefined(player) {
      let text = this.m_nixDelegate.BuildReply(player);
      if NotEquals(text, "") {
        return text;
      }
    }
    if this.HasNetDeck() {
      return "[Nix]: Your Mordeak Technica Net Deck is decrypted and ready to install at any ripperdoc.\n[QUEST COMPLETE - DARK RELAY: No further quest steps from Nix — upgrade your Net Deck through Tier 5 to unlock Total System Control.]";
    }
    let netPhase = this.GetNetQuestPhase();
    switch netPhase {
      case 1:
        return "[Nix]: NetWatch van is parked near Megabuilding H11 in Northside.\n[OBJECTIVE: Neutralize the 4-agent NetWatch crew guarding the van.]";
      case 2:
        return "[Nix]: NetWatch detail's down.\n[OBJECTIVE: Loot the locked Mordeak Technica Net Deck off the Senior Netrunner's body.]";
      case 3:
        return "[Nix]: Got the locked Net Deck.\n[OBJECTIVE: Jack into the Access Point inside the NetWatch van's open side bay to pull the unlock code.]";
      case 5:
        return "[Nix]: Still brute-forcing that NetWatch cipher at the Afterlife, V.\n[OBJECTIVE: Wait/skip time for Nix to finish decrypting your Net Deck.]";
      default:
        return "[Nix]: Channel quiet, V. Check your Quest Journal when you're ready for the next run.";
    }
  }

  // ============================================================================
  // QUEST-STATE THREAD SYNCHRONIZATION (Fixes reloads, pauses & older saves)
  // ============================================================================

  public func ResetContactHistoryForTesting(contactHash: Int32) -> Void {
    if contactHash == 84210701 {
      ArrayClear(this.m_mordeakTexts);
      ArrayClear(this.m_mordeakSenders);
      this.m_mordeakSyncedPhase = 0;
    } else if contactHash == 84210702 {
      ArrayClear(this.m_echoTexts);
      ArrayClear(this.m_echoSenders);
      this.m_echoSyncedPhase = 0;
    } else if contactHash == 84210703 {
      ArrayClear(this.m_nixTexts);
      ArrayClear(this.m_nixSenders);
      this.m_nixSyncedPhase = 0;
    }
    if this.IsContactUnlocked(contactHash) {
      this.SyncBPUContact(contactHash, false);
      this.RefreshHoloPhoneContacts();
    }
  }

  private func HasAnyEntryContaining(texts: array<String>, needle: String) -> Bool {
    let i = 0;
    while i < ArraySize(texts) {
      if StrContains(texts[i], needle) {
        return true;
      }
      i += 1;
    }
    return false;
  }

  public func SyncQuestThreadWithLiveState(contactHash: Int32, currentPhase: Int32, statusMessage: String, isComplete: Bool) -> Void {
    if currentPhase <= 0 && !isComplete {
      return;
    }

    this.MarkContactUnlocked(contactHash);

    let needsResync = false;
    if contactHash == 84210701 {
      let count = ArraySize(this.m_mordeakTexts);
      let lastText = count > 0 ? this.m_mordeakTexts[count - 1] : "";
      let missingCompleteTag = isComplete && !this.HasAnyEntryContaining(this.m_mordeakTexts, "[QUEST COMPLETE");
      if count == 0 || this.m_mordeakSyncedPhase != currentPhase || missingCompleteTag {
        if NotEquals(statusMessage, "") && !Equals(lastText, statusMessage) {
          this.AppendMordeakEntry(statusMessage, 0);
        }
        this.m_mordeakSyncedPhase = currentPhase;
        needsResync = true;
      }
    } else if contactHash == 84210702 {
      let count = ArraySize(this.m_echoTexts);
      let lastText = count > 0 ? this.m_echoTexts[count - 1] : "";
      let missingCompleteTag = isComplete && !this.HasAnyEntryContaining(this.m_echoTexts, "[QUEST COMPLETE");
      if count == 0 || this.m_echoSyncedPhase != currentPhase || missingCompleteTag {
        if NotEquals(statusMessage, "") && !Equals(lastText, statusMessage) {
          this.AppendEchoEntry(statusMessage, 0);
        }
        this.m_echoSyncedPhase = currentPhase;
        needsResync = true;
      }
    } else if contactHash == 84210703 {
      let count = ArraySize(this.m_nixTexts);
      let lastText = count > 0 ? this.m_nixTexts[count - 1] : "";
      let missingCompleteTag = isComplete && !this.HasAnyEntryContaining(this.m_nixTexts, "[QUEST COMPLETE");
      if count == 0 || this.m_nixSyncedPhase != currentPhase || missingCompleteTag {
        if NotEquals(statusMessage, "") && !Equals(lastText, statusMessage) {
          this.AppendNixEntry(statusMessage, 0);
        }
        this.m_nixSyncedPhase = currentPhase;
        needsResync = true;
      }
    } else {
      return;
    }

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, contactHash, true);
    }
    if isComplete {
      this.MarkHoloContactRead(contactHash);
    }
    this.RefreshHoloPhoneContacts();

    // Always re-sync BetterPhoneUI cleanly so the thread text and [!] quest badge match live state
    if needsResync || this.IsContactUnlocked(contactHash) {
      this.SyncBPUContact(contactHash, false);
    }
  }

  // ============================================================================
  // PUBLIC SMS ENTRY POINTS (Used by Joy Ripper, Joy, Net & Black Deck Quests)
  // ============================================================================

  public func SendMordeakSMS(body: String) -> Void {
    FTLog("[MordeakPhone] [Mordeak Technica] " + body);
    this.AppendMordeakEntry(body, 0);
    this.m_mordeakSyncedPhase = this.GetJoyQuestPhase();
    this.MarkContactUnlocked(84210701);

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, 84210701, false);
    }
    this.PushBPUMessage(84210701, body);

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
    FTLog("[MordeakPhone] [ECHO-09] " + body);
    this.AppendEchoEntry(body, 0);
    this.m_echoSyncedPhase = this.GetBlackQuestPhase();
    this.MarkContactUnlocked(84210702);

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, 84210702, false);
    }
    this.PushBPUMessage(84210702, body);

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
    FTLog("[MordeakPhone] [Nix] " + body);
    this.AppendNixEntry(body, 0);
    this.m_nixSyncedPhase = this.GetNetQuestPhase();
    this.MarkContactUnlocked(84210703);

    let player = GetPlayer(this.GetGameInstance());
    if IsDefined(player) {
      this.EnsureContactRegistered(player, 84210703, false);
    }
    this.PushBPUMessage(84210703, body);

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
    if count > 0 {
      return this.m_mordeakTexts[count - 1];
    }
    if this.IsContactUnlocked(84210701) {
      return this.BuildMordeakLiveStatusReply();
    }
    return "Mordeak Technica Joyware Support";
  }

  public func GetEchoLastPreview() -> String {
    let count = ArraySize(this.m_echoTexts);
    if count > 0 {
      return this.m_echoTexts[count - 1];
    }
    if this.IsContactUnlocked(84210702) {
      return this.BuildEchoLiveStatusReply();
    }
    return "Encrypted Channel // Blackwall";
  }

  public func GetNixLastPreview() -> String {
    let count = ArraySize(this.m_nixTexts);
    if count > 0 {
      return this.m_nixTexts[count - 1];
    }
    if this.IsContactUnlocked(84210703) {
      return this.BuildNixLiveStatusReply();
    }
    return "Afterlife Netrunner // Dark Relay";
  }

  public func IsMordeakLastSenderPlayer() -> Bool {
    let count = ArraySize(this.m_mordeakSenders);
    return count > 0 && this.m_mordeakSenders[count - 1] == 1;
  }

  public func IsEchoLastSenderPlayer() -> Bool {
    let count = ArraySize(this.m_echoSenders);
    return count > 0 && this.m_echoSenders[count - 1] == 1;
  }

  public func IsNixLastSenderPlayer() -> Bool {
    let count = ArraySize(this.m_nixSenders);
    return count > 0 && this.m_nixSenders[count - 1] == 1;
  }

  public func HasAvailableMordeakReply() -> Bool {
    if this.HasJoyDeck() {
      return true;
    }
    let joyPhase = this.GetJoyQuestPhase();
    if joyPhase <= 3 && !this.HasRepliedToJoyPhase(2) {
      return true;
    }
    return false;
  }

  public func HasAvailableEchoReply() -> Bool {
    if this.HasBlackDeck() {
      return true;
    }
    let blackPhase = this.GetBlackQuestPhase();
    if blackPhase >= 1 && blackPhase <= 8 && blackPhase != 7 && !this.HasRepliedToBlackPhase(blackPhase) {
      return true;
    }
    return false;
  }

  public func HasAvailableNixReply() -> Bool {
    if this.HasNetDeck() {
      return !this.HasRepliedToNetPhase(4);
    }
    let netPhase = this.GetNetQuestPhase();
    if ((netPhase >= 1 && netPhase <= 3) || netPhase == 5) && !this.HasRepliedToNetPhase(netPhase) {
      return true;
    }
    return false;
  }

  // ============================================================================
  // CONTACT UNLOCK & CONVERSATION STATE
  // ============================================================================

  private func IsJournalQuestSucceeded(questPath: String) -> Bool {
    let jm = GameInstance.GetJournalManager(this.GetGameInstance());
    if !IsDefined(jm) {
      return false;
    }
    let entry = jm.GetEntryByString(questPath, "gameJournalQuest");
    return IsDefined(entry) && Equals(jm.GetEntryState(entry), gameJournalEntryState.Succeeded);
  }

  public func HasJoyDeck() -> Bool {
    let game = this.GetGameInstance();
    if this.IsJournalQuestSucceeded("quests/side_quest/mordeak_joy_deck_quest") {
      return true;
    }
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      if quests.GetFact(n"mordeak_joy_deck_unlocked") > 0 || quests.GetFact(n"mordeak_qc_phase") >= 4 {
        return true;
      }
    }

    let player = GetPlayer(game);
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(player) && IsDefined(ts) {
      let owned: array<wref<gameItemData>>;
      ts.GetItemListByTag(player, n"JoyDeck", owned);
      if ArraySize(owned) > 0 {
        return true;
      }
    }
    return false;
  }

  public func GetJoyQuestPhase() -> Int32 {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    return IsDefined(quests) ? quests.GetFact(n"mordeak_qc_phase") : 0;
  }

  public func HasRepliedToJoyPhase(phase: Int32) -> Bool {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return false;
    }
    if phase == 2 {
      return quests.GetFact(n"mordeak_mt_replied_phase2") > 0;
    }
    if phase == 3 {
      return quests.GetFact(n"mordeak_mt_replied_phase3") > 0;
    }
    return false;
  }

  public func MarkRepliedToJoyPhase(phase: Int32) -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }
    if phase == 2 {
      quests.SetFact(n"mordeak_mt_replied_phase2", 1);
    } else if phase == 3 {
      quests.SetFact(n"mordeak_mt_replied_phase3", 1);
    }
  }

  public func GetBlackQuestPhase() -> Int32 {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    return IsDefined(quests) ? quests.GetFact(n"mordeak_bd_quest_phase") : 0;
  }

  public func HasNetDeck() -> Bool {
    let game = this.GetGameInstance();
    if this.IsJournalQuestSucceeded("quests/side_quest/mordeak_net_deck_quest") {
      return true;
    }
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      let phase = quests.GetFact(n"mordeak_nd_quest_phase");
      let unlocked = quests.GetFact(n"mordeak_net_deck_unlocked");
      // While Dark Relay is in progress (including 24h Nix decrypt wait = phase 5), the deck is still firmware-locked
      if phase != 0 && phase != 4 && unlocked <= 0 {
        return false;
      }
      if unlocked > 0 || phase == 4 {
        return true;
      }
    }

    let player = GetPlayer(game);
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(player) && IsDefined(ts) {
      let owned: array<wref<gameItemData>>;
      ts.GetItemListByTag(player, n"NetDeck", owned);
      if ArraySize(owned) > 0 {
        return true;
      }
    }
    return false;
  }

  public func GetNetQuestPhase() -> Int32 {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    return IsDefined(quests) ? quests.GetFact(n"mordeak_nd_quest_phase") : 0;
  }

  public func HasRepliedToNetPhase(phase: Int32) -> Bool {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return false;
    }
    switch phase {
      case 1: return quests.GetFact(n"mordeak_nix_replied_p1") > 0;
      case 2: return quests.GetFact(n"mordeak_nix_replied_p2") > 0;
      case 3: return quests.GetFact(n"mordeak_nix_replied_p3") > 0;
      case 4: return quests.GetFact(n"mordeak_nix_replied_p4") > 0;
      case 5: return quests.GetFact(n"mordeak_nix_replied_p5") > 0;
      default: return false;
    }
  }

  public func MarkRepliedToNetPhase(phase: Int32) -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }
    switch phase {
      case 1: quests.SetFact(n"mordeak_nix_replied_p1", 1); break;
      case 2: quests.SetFact(n"mordeak_nix_replied_p2", 1); break;
      case 3: quests.SetFact(n"mordeak_nix_replied_p3", 1); break;
      case 4: quests.SetFact(n"mordeak_nix_replied_p4", 1); break;
      case 5: quests.SetFact(n"mordeak_nix_replied_p5", 1); break;
    }
  }

  public func HasBlackDeck() -> Bool {
    let game = this.GetGameInstance();
    if this.IsJournalQuestSucceeded("quests/side_quest/mordeak_black_deck_quest") {
      return true;
    }
    let quests = GameInstance.GetQuestsSystem(game);
    if IsDefined(quests) {
      if quests.GetFact(n"mordeak_black_deck_unlocked") > 0 || quests.GetFact(n"mordeak_bd_quest_phase") == 7 {
        return true;
      }
    }

    let player = GetPlayer(game);
    let ts = GameInstance.GetTransactionSystem(game);
    if IsDefined(player) && IsDefined(ts) {
      let owned: array<wref<gameItemData>>;
      ts.GetItemListByTag(player, n"BlackDeck", owned);
      if ArraySize(owned) > 0 {
        return true;
      }
    }
    return false;
  }

  public func HasRepliedToBlackPhase(phase: Int32) -> Bool {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return false;
    }
    switch phase {
      case 1: return quests.GetFact(n"mordeak_echo_replied_p1") > 0;
      case 2: return quests.GetFact(n"mordeak_echo_replied_p2") > 0;
      case 3: return quests.GetFact(n"mordeak_echo_replied_p3") > 0;
      case 4: return quests.GetFact(n"mordeak_echo_replied_p4") > 0;
      case 5: return quests.GetFact(n"mordeak_echo_replied_p5") > 0;
      case 6: return quests.GetFact(n"mordeak_echo_replied_p6") > 0;
      case 7: return quests.GetFact(n"mordeak_echo_replied_p7") > 0;
      case 8: return quests.GetFact(n"mordeak_echo_replied_decoding") > 0;
      default: return false;
    }
  }

  public func MarkRepliedToBlackPhase(phase: Int32) -> Void {
    let quests = GameInstance.GetQuestsSystem(this.GetGameInstance());
    if !IsDefined(quests) {
      return;
    }
    switch phase {
      case 1: quests.SetFact(n"mordeak_echo_replied_p1", 1); break;
      case 2: quests.SetFact(n"mordeak_echo_replied_p2", 1); break;
      case 3: quests.SetFact(n"mordeak_echo_replied_p3", 1); break;
      case 4: quests.SetFact(n"mordeak_echo_replied_p4", 1); break;
      case 5: quests.SetFact(n"mordeak_echo_replied_p5", 1); break;
      case 6: quests.SetFact(n"mordeak_echo_replied_p6", 1); break;
      case 7: quests.SetFact(n"mordeak_echo_replied_p7", 1); break;
      case 8: quests.SetFact(n"mordeak_echo_replied_decoding", 1); break;
    }
  }

  private func GetHighestOwnedDeckTier(tag: CName) -> Int32 {
    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    let ts = GameInstance.GetTransactionSystem(game);
    if !IsDefined(player) || !IsDefined(ts) {
      return 0;
    }

    let owned: array<wref<gameItemData>>;
    ts.GetItemListByTag(player, tag, owned);
    let best = 0;
    let i = 0;
    while i < ArraySize(owned) {
      let tier = this.QualityToTier(RPGManager.GetItemDataQuality(owned[i]));
      if tier > best {
        best = tier;
      }
      i += 1;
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

  public func BuildBlackDeckOwnedStatusReply() -> String {
    let tier = this.GetHighestOwnedDeckTier(n"BlackDeck");
    if tier >= 5 {
      return "[ECHO-09]: Tier 5 (Legendary) Black Deck verified. THE BLACKWALL protocol is fully unshackled — tread carefully, V.";
    }
    if tier <= 0 {
      return "[ECHO-09]: Black Deck hardware not detected in active inventory. Retrieve it from stash before attempting ripperdoc upgrades.";
    }

    let nextTier = tier + 1;
    let reqLvl = 40;
    let reqCred = 30;
    let costLabel = "3.5x";
    if nextTier == 3 {
      reqLvl = 45; reqCred = 38; costLabel = "4.5x";
    } else if nextTier == 4 {
      reqLvl = 50; reqCred = 45; costLabel = "5.5x";
    } else if nextTier == 5 {
      reqLvl = 55; reqCred = 50; costLabel = "7x";
    }

    let game = this.GetGameInstance();
    let player = GetPlayer(game);
    let stats = GameInstance.GetStatsSystem(game);
    let curLvl = 1;
    let curCred = 1;
    if IsDefined(player) && IsDefined(stats) {
      let statsID = Cast<StatsObjectID>(player.GetEntityID());
      curLvl = Cast<Int32>(stats.GetStatValue(statsID, gamedataStatType.Level));
      curCred = Cast<Int32>(stats.GetStatValue(statsID, gamedataStatType.StreetCred));
    }

    if curLvl >= reqLvl && curCred >= reqCred {
      return "[ECHO-09]: Tier " + IntToString(tier) + " Black Deck cleared for Tier " + IntToString(nextTier) + " ripperdoc upgrade (Lv." + IntToString(curLvl) + "/" + IntToString(reqLvl) + ", Street Cred " + IntToString(curCred) + "/" + IntToString(reqCred) + ", " + costLabel + " component cost).";
    }
    return "[ECHO-09]: Tier " + IntToString(tier) + " Black Deck requires Level " + IntToString(reqLvl) + " (Current: " + IntToString(curLvl) + ") and Street Cred " + IntToString(reqCred) + " (Current: " + IntToString(curCred) + ") for Tier " + IntToString(nextTier) + " ripperdoc upgrade (" + costLabel + " component cost).";
  }

  public func IsContactUnlocked(contactHash: Int32) -> Bool {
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
    FTLog("[MordeakPhone] Synced unlocked Mordeak contacts with NightlyNow Core HoloSystem.");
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

    holoSystem.SendPushNotification(contactHash, senderTitle, fullBody);
    holoSystem.RefreshPhoneContacts();
    return true;
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func PushHoloSMS(contactHash: Int32, senderTitle: String, fullBody: String) -> Bool {
    return false;
  }

  @if(ModuleExists("NightlyNow.Holo"))
  private func MarkHoloContactRead(contactHash: Int32) -> Void {
    let player = GetPlayer(this.GetGameInstance());
    if !IsDefined(player) {
      return;
    }
    let holoSystem = HoloSystem.Get(player);
    if IsDefined(holoSystem) && holoSystem.IsContact(contactHash) {
      holoSystem.MarkContactRead(contactHash);
    }
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func MarkHoloContactRead(contactHash: Int32) -> Void {
  }

  @if(ModuleExists("NightlyNow.Holo"))
  private func RefreshHoloPhoneContacts() -> Void {
    let player = GetPlayer(this.GetGameInstance());
    if !IsDefined(player) {
      return;
    }
    let holoSystem = HoloSystem.Get(player);
    if IsDefined(holoSystem) {
      holoSystem.RefreshPhoneContacts();
    }
  }

  @if(!ModuleExists("NightlyNow.Holo"))
  private func RefreshHoloPhoneContacts() -> Void {
  }

  // ============================================================================
  // SHARED REPLY & ANSWER RESOLVERS (Used by Better Phone UI Integration)
  // ============================================================================

  private func GetMordeakActiveReplyId() -> Int32 {
    if this.HasJoyDeck() {
      return 1;
    }
    let joyPhase = this.GetJoyQuestPhase();
    if joyPhase <= 3 && !this.HasRepliedToJoyPhase(2) {
      return 2;
    }
    return 0;
  }

  private func GetMordeakReplyText(replyId: Int32) -> String {
    if replyId == 2 {
      return "Wait — how do you know where I live? What kind of gift are we talking about?";
    }
    if replyId == 3 {
      return "Got it. I'll swing by my H10 apartment and see what you left me.";
    }
    if replyId == 1 {
      return "Check my Joy Deck upgrade clearance.";
    }
    return "";
  }

  private func BuildMordeakAnswerText(replyId: Int32) -> String {
    if replyId == 2 {
      return "Discretion is our specialty, V. The parcel is already waiting inside your Megabuilding H10 apartment — follow the marker on your map and unpack it whenever you're ready. - MT";
    }
    if replyId == 3 {
      return "Enjoy the hardware, valued customer. Let us know once you've unpacked it. - MT";
    }
    return this.BuildMordeakLiveStatusReply();
  }

  private func GetEchoActiveReplyId() -> Int32 {
    if this.HasBlackDeck() {
      if !this.HasRepliedToBlackPhase(7) {
        return 7;
      }
      return 1;
    }
    let blackPhase = this.GetBlackQuestPhase();
    if blackPhase == 8 && !this.HasRepliedToBlackPhase(8) {
      return 8;
    }
    if blackPhase >= 1 && blackPhase <= 6 && !this.HasRepliedToBlackPhase(blackPhase) {
      return 10 + blackPhase;
    }
    return 0;
  }

  private func GetEchoReplyText(replyId: Int32) -> String {
    switch replyId {
      case 8: return "Got your signal. Ping me once those files finish decoding.";
      case 11: return "Who the hell are you — and why should I chase Vance's trace?";
      case 12: return "Pulled the trace. Heading for Jig-Jig Street next.";
      case 13: return "Got the packet dump. Santo Domingo substation, right?";
      case 14: return "One hop left. Moving on Pacifica Coastview.";
      case 15: return "Got the lock on Vance. Heading to Coastview Pier.";
      case 16: return "Vance is flatlined. Grabbing the deck now.";
      case 7: return "Got the Black Deck. What exactly did I just jack into?";
      case 1: return "Check my Black Deck upgrade clearance.";
      default: return "";
    }
  }

  private func BuildEchoAnswerText(replyId: Int32) -> String {
    switch replyId {
      case 8: return "[ECHO-09]: Acknowledged. Decryption routines remain active — I will transmit the first relay coordinates as soon as your neural headroom stabilizes.";
      case 11: return "[ECHO-09]: Names mean nothing beyond the Wall. Breach an access point at Kabuki Market and you'll see what Vance stole — and why you want it.";
      case 12: return "[ECHO-09]: Tyger Claws node won't hold you long. Breach an access point on Jig-Jig Street and feed me the dump.";
      case 13: return "[ECHO-09]: Confirmed. Vance's scav crew routed through Rancho Coronado Substation. Breach the relay there to narrow the lock.";
      case 14: return "[ECHO-09]: Final node sits along the Coastview strip outside Dogtown's wall. Crack it and I'll hand you Vance's exact position.";
      case 15: return "[ECHO-09]: Vance is running military-grade ICE. Put him down and pull the prototype off his body.";
      case 16: return "[ECHO-09]: Move fast, V — NetWatch sweepers will be on that pier any minute.";
      case 7: return "[ECHO-09]: Something NetWatch buried for a reason. Upgrade it through Tier 5 at any ripperdoc when your neural port can handle the strain — and watch the backlash.";
      default: return this.BuildBlackDeckOwnedStatusReply();
    }
  }

  private func GetNixActiveReplyId() -> Int32 {
    if this.HasNetDeck() {
      if !this.HasRepliedToNetPhase(4) {
        return 4;
      }
      return 0;
    }
    let netPhase = this.GetNetQuestPhase();
    if ((netPhase >= 1 && netPhase <= 3) || netPhase == 5) && !this.HasRepliedToNetPhase(netPhase) {
      return 10 + netPhase;
    }
    return 0;
  }

  private func GetNixReplyText(replyId: Int32) -> String {
    switch replyId {
      case 11: return "NetWatch spying on Megabuilding H11? On my way — what am I walking into?";
      case 12: return "NetWatch detail's down. You said the Boss has the Net Deck?";
      case 13: return "Got the locked Net Deck off their Boss. Jacking into the van's Access Point now.";
      case 15: return "Sending you the firmware header now, Nix. Ping me once it cracks.";
      case 4: return "Net Deck's unlocked and ready. Clean work, Nix.";
      default: return "";
    }
  }

  private func BuildNixAnswerText(replyId: Int32) -> String {
    switch replyId {
      case 11: return "[Nix]: Four-agent NetWatch crew guarding a surveillance van in Northside, led by a Senior Netrunner working the van's Access Point. Drop their detail and pull that Net Deck off the Boss.";
      case 12: return "[Nix]: Yeah — pull the locked Mordeak Technica Net Deck off their Senior Netrunner's body, then jack into the van's Access Point to rip the unlock code.";
      case 13: return "[Nix]: Crack their ICE and pull the cipher clean. If the port locks you out, let me know — I'll see what I can brute-force from the Afterlife.";
      case 15: return "[Nix]: Header received — feeding it into my Afterlife rig now. Give me a day or so, V. I'll text you the second your Net Deck unlock code pops.";
      default: return "[Nix]: Told you it was worth the heat. Slot it at any ripperdoc and upgrade that chassis through Tier 5 when you're ready to run the whole grid.";
    }
  }

  // ============================================================================
  // BETTER PHONE UI NATIVE BRIDGE (BetterPhoneUI.API — Zero-duplicate native threads)
  // ============================================================================

  @if(ModuleExists("BetterPhoneUI.API"))
  private func RegisterBetterPhoneCallbacks() -> Void {
    let callbacks = GameInstance.GetCallbackSystem();
    if !IsDefined(callbacks) {
      return;
    }
    callbacks.RegisterCallback(n"BetterPhoneUI.API.SessionReadyEvent", this, n"OnBPUSessionReady");
    callbacks.RegisterCallback(n"BetterPhoneUI.API.ActiveChangedEvent", this, n"OnBPUActiveChanged");
    callbacks.RegisterCallback(n"BetterPhoneUI.API.ReplyChosenEvent", this, n"OnBPUReplyChosen");
    callbacks.RegisterCallback(n"BetterPhoneUI.API.ThreadReadEvent", this, n"OnBPUThreadRead");
  }

  @if(!ModuleExists("BetterPhoneUI.API"))
  private func RegisterBetterPhoneCallbacks() -> Void {
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  private func UnregisterBetterPhoneCallbacks() -> Void {
    let callbacks = GameInstance.GetCallbackSystem();
    if !IsDefined(callbacks) {
      return;
    }
    callbacks.UnregisterCallback(n"BetterPhoneUI.API.SessionReadyEvent", this, n"OnBPUSessionReady");
    callbacks.UnregisterCallback(n"BetterPhoneUI.API.ActiveChangedEvent", this, n"OnBPUActiveChanged");
    callbacks.UnregisterCallback(n"BetterPhoneUI.API.ReplyChosenEvent", this, n"OnBPUReplyChosen");
    callbacks.UnregisterCallback(n"BetterPhoneUI.API.ThreadReadEvent", this, n"OnBPUThreadRead");
  }

  @if(!ModuleExists("BetterPhoneUI.API"))
  private func UnregisterBetterPhoneCallbacks() -> Void {
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  protected cb func OnBPUSessionReady(event: ref<SessionReadyEvent>) -> Void {
    this.ResetBPUState();
    this.SyncAllUnlockedBPUContacts();
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  protected cb func OnBPUActiveChanged(event: ref<ActiveChangedEvent>) -> Void {
    this.ResetBPUState();
    if event.IsActive() {
      this.SyncAllUnlockedBPUContacts();
    }
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  protected cb func OnBPUThreadRead(event: ref<ThreadReadEvent>) -> Void {
    let threadId = event.GetThreadId();
    if Equals(threadId, "mordeak_mt_thread") {
      this.MarkHoloContactRead(84210701);
    } else if Equals(threadId, "mordeak_echo09_thread") {
      this.MarkHoloContactRead(84210702);
    } else if Equals(threadId, "mordeak_nix_thread") {
      this.MarkHoloContactRead(84210703);
    }
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  protected cb func OnBPUReplyChosen(event: ref<ReplyChosenEvent>) -> Void {
    let api = PhoneApi.Get();
    if !IsDefined(api) || !api.IsActive() {
      return;
    }

    let threadId = event.GetThreadId();
    let delaySys = GameInstance.GetDelaySystem(this.GetGameInstance());

    if Equals(threadId, "mordeak_mt_thread") {
      let replyId = this.m_bpuMordeakReplyId;
      if replyId == 0 {
        replyId = this.GetMordeakActiveReplyId();
      }
      if replyId == 0 {
        return;
      }
      let playerText = event.GetText();
      if Equals(playerText, "") {
        playerText = this.GetMordeakReplyText(replyId);
      }
      if replyId == 2 {
        this.MarkRepliedToJoyPhase(2);
      } else if replyId == 3 {
        this.MarkRepliedToJoyPhase(3);
      }
      this.AppendMordeakEntry(playerText, 1);
      this.m_bpuMordeakReplyId = 0;
      api.SetTyping(threadId, true);
      if IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakBPUTypingCallback.Create(this, 84210701, replyId), 1.2, false);
      } else {
        this.OnBPUTypingFinished(84210701, replyId);
      }
    } else if Equals(threadId, "mordeak_echo09_thread") {
      let replyId = this.m_bpuEchoReplyId;
      if replyId == 0 {
        replyId = this.GetEchoActiveReplyId();
      }
      if replyId == 0 {
        return;
      }
      let playerText = event.GetText();
      if Equals(playerText, "") {
        playerText = this.GetEchoReplyText(replyId);
      }
      if replyId == 8 {
        this.MarkRepliedToBlackPhase(8);
      } else if replyId == 7 {
        this.MarkRepliedToBlackPhase(7);
      } else if replyId >= 11 && replyId <= 16 {
        this.MarkRepliedToBlackPhase(replyId - 10);
      }
      this.AppendEchoEntry(playerText, 1);
      this.m_bpuEchoReplyId = 0;
      api.SetTyping(threadId, true);
      if IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakBPUTypingCallback.Create(this, 84210702, replyId), 1.0, false);
      } else {
        this.OnBPUTypingFinished(84210702, replyId);
      }
    } else if Equals(threadId, "mordeak_nix_thread") {
      let replyId = this.m_bpuNixReplyId;
      if replyId == 0 {
        replyId = this.GetNixActiveReplyId();
      }
      if replyId == 0 {
        return;
      }
      let playerText = event.GetText();
      if Equals(playerText, "") {
        playerText = this.GetNixReplyText(replyId);
      }
      if replyId == 4 {
        this.MarkRepliedToNetPhase(4);
      } else if (replyId >= 11 && replyId <= 13) || replyId == 15 {
        this.MarkRepliedToNetPhase(replyId - 10);
      }
      this.AppendNixEntry(playerText, 1);
      this.m_bpuNixReplyId = 0;
      api.SetTyping(threadId, true);
      if IsDefined(delaySys) {
        delaySys.DelayCallback(MordeakBPUTypingCallback.Create(this, 84210703, replyId), 1.0, false);
      } else {
        this.OnBPUTypingFinished(84210703, replyId);
      }
    }
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  public func OnBPUTypingFinished(contactHash: Int32, replyId: Int32) -> Void {
    let api = PhoneApi.Get();
    let answerText = "";
    let threadId = "";

    if contactHash == 84210701 {
      threadId = "mordeak_mt_thread";
      answerText = this.BuildMordeakAnswerText(replyId);
      this.AppendMordeakEntry(answerText, 0);
    } else if contactHash == 84210702 {
      threadId = "mordeak_echo09_thread";
      answerText = this.BuildEchoAnswerText(replyId);
      this.AppendEchoEntry(answerText, 0);
    } else if contactHash == 84210703 {
      threadId = "mordeak_nix_thread";
      answerText = this.BuildNixAnswerText(replyId);
      this.AppendNixEntry(answerText, 0);
    } else {
      return;
    }

    if IsDefined(api) && api.IsActive() {
      api.SetTyping(threadId, false);
      api.PushMessage(threadId, answerText, false);
      this.RefreshBPUReplies(contactHash);
    }
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  private func SyncAllUnlockedBPUContacts() -> Void {
    let api = PhoneApi.Get();
    if !IsDefined(api) || !api.IsActive() {
      return;
    }
    if this.IsContactUnlocked(84210701) && !this.m_bpuMordeakCreated {
      this.SyncBPUContact(84210701, false);
    }
    if this.IsContactUnlocked(84210702) && !this.m_bpuEchoCreated {
      this.SyncBPUContact(84210702, false);
    }
    if this.IsContactUnlocked(84210703) && !this.m_bpuNixCreated {
      this.SyncBPUContact(84210703, false);
    }
  }

  @if(!ModuleExists("BetterPhoneUI.API"))
  private func SyncAllUnlockedBPUContacts() -> Void {
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  private func PushBPUMessage(contactHash: Int32, body: String) -> Void {
    let api = PhoneApi.Get();
    if !IsDefined(api) || !api.IsActive() {
      return;
    }

    let created = false;
    let threadId = "";
    if contactHash == 84210701 {
      created = this.m_bpuMordeakCreated;
      threadId = "mordeak_mt_thread";
    } else if contactHash == 84210702 {
      created = this.m_bpuEchoCreated;
      threadId = "mordeak_echo09_thread";
    } else if contactHash == 84210703 {
      created = this.m_bpuNixCreated;
      threadId = "mordeak_nix_thread";
    } else {
      return;
    }

    if !created {
      this.SyncBPUContact(contactHash, true);
      return;
    }

    api.PushMessage(threadId, body, false);
    api.SetUnread(threadId, 1);
    this.RefreshBPUReplies(contactHash);
  }

  @if(!ModuleExists("BetterPhoneUI.API"))
  private func PushBPUMessage(contactHash: Int32, body: String) -> Void {
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  private func SyncBPUContact(contactHash: Int32, markUnread: Bool) -> Void {
    let api = PhoneApi.Get();
    if !IsDefined(api) || !api.IsActive() {
      return;
    }

    let contactId = "";
    let contactName = "";
    let avatarRec = "";
    let threadId = "";
    let texts: array<String>;
    let senders: array<Int32>;
    let fallbackText = "";

    if contactHash == 84210701 {
      contactId = "mordeak_mt";
      contactName = "Mordeak Technica";
      avatarRec = "UIIcon.Mordeak_JoyDeck";
      threadId = "mordeak_mt_thread";
      texts = this.m_mordeakTexts;
      senders = this.m_mordeakSenders;
      fallbackText = this.GetMordeakLastPreview();
      this.m_bpuMordeakCreated = true;
    } else if contactHash == 84210702 {
      contactId = "mordeak_echo09";
      contactName = "ECHO-09";
      avatarRec = "UIIcon.Mordeak_BlackDeck";
      threadId = "mordeak_echo09_thread";
      texts = this.m_echoTexts;
      senders = this.m_echoSenders;
      fallbackText = this.GetEchoLastPreview();
      this.m_bpuEchoCreated = true;
    } else if contactHash == 84210703 {
      contactId = "mordeak_nix";
      contactName = "Nix";
      avatarRec = "UIIcon.Mordeak_NetDeck";
      threadId = "mordeak_nix_thread";
      texts = this.m_nixTexts;
      senders = this.m_nixSenders;
      fallbackText = this.GetNixLastPreview();
      this.m_bpuNixCreated = true;
    } else {
      return;
    }

    api.AddContact(contactId, contactName);
    api.SetAvatar(contactId, avatarRec);
    api.SetCallable(contactId, false);
    api.LinkVanillaContact(contactId, contactHash);
    api.AddThread(threadId, contactId, "");
    api.ClearMessages(threadId);

    let count = ArraySize(texts);
    if count == 0 {
      if NotEquals(fallbackText, "") {
        api.PushMessage(threadId, fallbackText, false);
      }
    } else {
      let i = 0;
      while i < count {
        let isPlayer = i < ArraySize(senders) && senders[i] == 1;
        api.PushMessage(threadId, texts[i], isPlayer);
        i += 1;
      }
    }

    if markUnread {
      api.SetUnread(threadId, 1);
    } else {
      api.SetUnread(threadId, 0);
    }
    this.RefreshBPUReplies(contactHash);
  }

  @if(!ModuleExists("BetterPhoneUI.API"))
  private func SyncBPUContact(contactHash: Int32, markUnread: Bool) -> Void {
  }

  @if(ModuleExists("BetterPhoneUI.API"))
  private func RefreshBPUReplies(contactHash: Int32) -> Void {
    let api = PhoneApi.Get();
    if !IsDefined(api) || !api.IsActive() {
      return;
    }

    if contactHash == 84210701 {
      let threadId = "mordeak_mt_thread";
      api.ClearReplies(threadId);
      let replyId = this.GetMordeakActiveReplyId();
      this.m_bpuMordeakReplyId = replyId;
      let isQuestThread = !this.HasJoyDeck();
      api.SetQuest(threadId, isQuestThread);
      if replyId > 0 {
        let text = this.GetMordeakReplyText(replyId);
        if NotEquals(text, "") {
          api.AddReply(threadId, text, replyId == 2 || replyId == 3);
        }
      }
    } else if contactHash == 84210702 {
      let threadId = "mordeak_echo09_thread";
      api.ClearReplies(threadId);
      let replyId = this.GetEchoActiveReplyId();
      this.m_bpuEchoReplyId = replyId;
      let isQuestThread = !this.HasBlackDeck();
      api.SetQuest(threadId, isQuestThread);
      if replyId > 0 {
        let text = this.GetEchoReplyText(replyId);
        if NotEquals(text, "") {
          api.AddReply(threadId, text, replyId >= 8);
        }
      }
    } else if contactHash == 84210703 {
      let threadId = "mordeak_nix_thread";
      api.ClearReplies(threadId);
      let replyId = this.GetNixActiveReplyId();
      this.m_bpuNixReplyId = replyId;
      let isQuestThread = !this.HasNetDeck();
      api.SetQuest(threadId, isQuestThread);
      if replyId > 0 {
        let text = this.GetNixReplyText(replyId);
        if NotEquals(text, "") {
          api.AddReply(threadId, text, replyId >= 11);
        }
      }
    }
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
