// Mordeak Technica - Scanner RAM-Bar Skill & Quickhack Outline HUD (Layout B)
// Displays a compact, unlocked-only two-line outline (thin cyan divider,
// action/tier header, and unlocked effect summary) directly beneath the
// Cyberdeck RAM usage bar in Cyberpunk 2077's native Tab scanner.
// Uses Cyberpunk's bright RAM / Patrol Officer cyan with a crisp dark drop
// shadow for high visibility in daylight and dark interiors, dynamically
// filtering effects to only what the player has unlocked (equipped quickhack
// tier, equipped cyberware synergies, and unlocked deck skill tiers), plus
// brief outlines for vanilla quickhacks and device hacks.

module MordeakTechnica.ScannerOutline

import MordeakTechnica.Settings.*
import MordeakTechnica.Quickhacks.*
import MordeakTechnica.Decks.Joy.*
import MordeakTechnica.Decks.Net.*
import MordeakTechnica.Decks.Black.*

// ==============================================================================
// OUTLINE DATA PAYLOAD
// ==============================================================================

public class MordeakScannerOutlineEntry {
  public let show: Bool;
  public let headerText: String;
  public let bodyText: String;
  // 0 = Cyber Cyan (Net / Vanilla / Default), 1 = Joy Magenta, 2 = Blackwall Crimson, 3 = Active Cyberware Synergy Gold
  public let accentKind: Int32;
}

// ==============================================================================
// OUTLINE BUILDER (Strictly Unlocked-Only Filtering)
// ==============================================================================

public abstract class MordeakScannerOutlineBuilder {
  public static func Build(game: GameInstance, data: ref<QuickhackData>) -> ref<MordeakScannerOutlineEntry> {
    let result = new MordeakScannerOutlineEntry();
    result.show = false;

    if !IsDefined(data) {
      return result;
    }

    let settings = MordeakDeckSettings.Get(game);
    if IsDefined(settings) && (!settings.enabled || !settings.showScannerSkillOutline) {
      return result;
    }

    let player = GetPlayer(game);
    let actionRec: wref<ObjectAction_Record> = null;
    let actionName = n"";
    if IsDefined(data.m_action) {
      actionRec = data.m_action.GetObjectActionRecord();
      if IsDefined(actionRec) {
        actionName = actionRec.ActionName();
      }
    }

    let actionNameStr = NameToString(actionName);

    // 1. Mordeak Technica Built-In Cyberdeck Skills (Joy / Net / Black)
    if StrBeginsWith(actionNameStr, "Mordeak_Deck_") {
      return MordeakScannerOutlineBuilder.BuildDeckSkillOutline(game, player, settings, actionName);
    }

    // 2. Mordeak Technica 12 Tiered Custom Quickhacks (Tier 2 -> Tier 5)
    let qhSys = MordeakQuickHackSystem.Get(game);
    if IsDefined(qhSys) && IsDefined(qhSys.GetQuickHackByActionName(actionName)) {
      return MordeakScannerOutlineBuilder.BuildMordeakQuickhackOutline(qhSys, player, actionName);
    }

    // 3. Vanilla Quickhacks & Device Hacks (if enabled in DVRCF)
    if IsDefined(settings) && !settings.showVanillaScannerOutline {
      return result;
    }
    return MordeakScannerOutlineBuilder.BuildVanillaQuickhackOutline(data);
  }

  // ============================================================================
  // 1. MORDEAK DECK SKILLS (Joy / Net / Black — Unlocked Tiers Only)
  // ============================================================================

  private static func BuildDeckSkillOutline(
    game: GameInstance,
    player: wref<PlayerPuppet>,
    settings: ref<MordeakDeckSettings>,
    actionName: CName
  ) -> ref<MordeakScannerOutlineEntry> {
    let result = new MordeakScannerOutlineEntry();
    result.show = false;

    if !IsDefined(player) {
      return result;
    }

    let enforceReqs = !IsDefined(settings) || settings.enforceRequirements;

    // --- Joy Deck Skills ---
    let joyId = MordeakScannerOutlineBuilder.MapJoyDeckActionToId(actionName);
    if StrLen(joyId) > 0 {
      let joyDeck = JoyDeck.Get(game);
      if !IsDefined(joyDeck) {
        return result;
      }
      let ability = joyDeck.GetAbility(joyId);
      if !IsDefined(ability) {
        return result;
      }
      if enforceReqs && joyDeck.GetEquippedDeckTier(player) < ability.requiredTier {
        return result;
      }

      let cd = joyDeck.GetRemainingCooldown(joyId);
      let header = ability.displayName + " // JOY DECK SKILL | TIER " + IntToString(ability.requiredTier);
      if cd > 0.0 {
        header += " | CD " + IntToString(CeilF(cd)) + "S";
      }

      result.show = true;
      result.headerText = header;
      result.bodyText = ability.description;
      result.accentKind = 1;
      return result;
    }

    // --- Net Deck Skills ---
    let netId = MordeakScannerOutlineBuilder.MapNetDeckActionToId(actionName);
    if StrLen(netId) > 0 {
      if !NetDeck.IsNetDeckCodeUnlocked(game) {
        return result;
      }
      let netDeck = NetDeck.Get(game);
      if !IsDefined(netDeck) {
        return result;
      }
      let ability = netDeck.GetAbility(netId);
      if !IsDefined(ability) {
        return result;
      }
      if enforceReqs && netDeck.GetEquippedDeckTier(player) < ability.requiredTier {
        return result;
      }

      let cd = netDeck.GetRemainingCooldown(netId);
      let header = ability.displayName + " // NET DECK SKILL | TIER " + IntToString(ability.requiredTier);
      if cd > 0.0 {
        header += " | CD " + IntToString(CeilF(cd)) + "S";
      }

      result.show = true;
      result.headerText = header;
      result.bodyText = ability.description;
      result.accentKind = 0;
      return result;
    }

    // --- Black Deck Skills ---
    let blackId = MordeakScannerOutlineBuilder.MapBlackDeckActionToId(actionName);
    if StrLen(blackId) > 0 {
      let blackDeck = BlackDeck.Get(game);
      if !IsDefined(blackDeck) {
        return result;
      }
      let ability = blackDeck.GetAbility(blackId);
      if !IsDefined(ability) {
        return result;
      }
      if enforceReqs {
        if blackDeck.GetEquippedDeckTier(player) < ability.requiredTier {
          return result;
        }
        let playerLevel = MordeakScannerOutlineBuilder.GetPlayerLevel(game, player);
        let playerCred = MordeakScannerOutlineBuilder.GetPlayerStreetCred(player);
        if playerLevel < blackDeck.GetRequiredLevelForTier(ability.requiredTier)
          || playerCred < blackDeck.GetRequiredStreetCredForTier(ability.requiredTier) {
          return result;
        }
      }

      let cd = blackDeck.GetRemainingCooldown(blackId);
      let header = ability.displayName + " // BLACK DECK SKILL | TIER " + IntToString(ability.requiredTier);
      if cd > 0.0 {
        header += " | CD " + IntToString(CeilF(cd)) + "S";
      }

      result.show = true;
      result.headerText = header;
      result.bodyText = ability.description;
      result.accentKind = 2;
      return result;
    }

    return result;
  }

  private static func MapJoyDeckActionToId(actionName: CName) -> String {
    switch actionName {
      case n"Mordeak_Deck_SweetTalk": return "SweetTalk";
      case n"Mordeak_Deck_VelvetVoice": return "VelvetVoice";
      case n"Mordeak_Deck_NegotiableTerms": return "NegotiableTerms";
      case n"Mordeak_Deck_CharmOffensive": return "CharmOffensive";
      case n"Mordeak_Deck_VelvetRopes": return "VelvetRopes";
      case n"Mordeak_Deck_HeartStopper": return "HeartStopper";
      case n"Mordeak_Deck_DesireMachine": return "DesireMachine";
      case n"Mordeak_Deck_PureJoy": return "PureJoy";
      case n"Mordeak_Deck_NegotiableFate": return "NegotiableFate";
      default: return "";
    }
  }

  private static func MapNetDeckActionToId(actionName: CName) -> String {
    switch actionName {
      case n"Mordeak_Deck_ScanNetwork": return "ScanNetwork";
      case n"Mordeak_Deck_QuickIntrusion": return "QuickIntrusion";
      case n"Mordeak_Deck_FullSystemDump": return "FullSystemDump";
      case n"Mordeak_Deck_CascadingQuickhack": return "CascadingQuickhack";
      case n"Mordeak_Deck_NetrunnerMastery": return "NetrunnerMastery";
      case n"Mordeak_Deck_SilentBreach": return "SilentBreach";
      case n"Mordeak_Deck_PhantomTrace": return "PhantomTrace";
      case n"Mordeak_Deck_MultiQuickhack": return "MultiQuickhack";
      case n"Mordeak_Deck_NetworkGhost": return "NetworkGhost";
      case n"Mordeak_Deck_TotalSystemControl": return "TotalSystemControl";
      default: return "";
    }
  }

  private static func MapBlackDeckActionToId(actionName: CName) -> String {
    switch actionName {
      case n"Mordeak_Deck_BlackICE": return "BlackICE";
      case n"Mordeak_Deck_ViralAttack": return "ViralAttack";
      case n"Mordeak_Deck_CorruptionSpread": return "CorruptionSpread";
      case n"Mordeak_Deck_KillerApplication": return "KillerApplication";
      case n"Mordeak_Deck_NetrunnerHunt": return "NetrunnerHunt";
      case n"Mordeak_Deck_DataTheft": return "DataTheft";
      case n"Mordeak_Deck_SuicideRunICE": return "SuicideRunICE";
      case n"Mordeak_Deck_NetworkFracture": return "NetworkFracture";
      case n"Mordeak_Deck_TheBlackwall": return "TheBlackwall";
      default: return "";
    }
  }

  // ============================================================================
  // 2. MORDEAK CUSTOM QUICKHACKS (Shows Only Equipped Tier + Unlocked Synergies)
  // ============================================================================

  private static func BuildMordeakQuickhackOutline(
    qhSys: ref<MordeakQuickHackSystem>,
    player: wref<PlayerPuppet>,
    actionName: CName
  ) -> ref<MordeakScannerOutlineEntry> {
    let result = new MordeakScannerOutlineEntry();
    result.show = false;

    let qh = qhSys.GetQuickHackByActionName(actionName);
    if !IsDefined(qh) {
      return result;
    }

    let tier = qhSys.GetQuickHackTierForActionName(actionName);
    let hasVelvet = IsDefined(player) && qhSys.PlayerHasCyberware(player, "VelvetTouch", n"mordeak_cw_velvettouch");
    let hasNeverLock = IsDefined(player) && qhSys.PlayerHasCyberware(player, "NeverLock", n"mordeak_cw_neverlock");
    let hasRawDog = IsDefined(player) && qhSys.PlayerHasCyberware(player, "RawDog", n"mordeak_cw_rawdog");
    let hasSmoothSkin = IsDefined(player) && qhSys.PlayerHasCyberware(player, "SmoothSkin", n"mordeak_cw_smoothskin");

    let displayName = qh.name;
    let body = "";
    let synergyActive = false;

    switch qh.name {
      case "SkimLedger":
        displayName = "SKIM LEDGER";
        if tier == 2 {
          body = "SIPHONS 10% EDDIES (1X/NPC)";
        } else if tier == 3 {
          body = "SIPHONS 15% EDDIES (1X/NPC) | CHROME TAX COMBO MARK";
        } else if tier == 4 {
          body = "SIPHONS 20% EDDIES (1X/NPC) | CHROME TAX MARK | CALMS NON-BOSS";
        } else {
          body = "SIPHONS 25% EDDIES (1X/NPC) | CHROME TAX MARK | CALMS NON-BOSS";
          if hasVelvet {
            body += " | VELVET TOUCH: +25% PAYOUT";
            synergyActive = true;
          }
        }
        break;

      case "DollhouseLoop":
        displayName = "DOLLHOUSE LOOP";
        if tier == 2 {
          body = "BLINDS TARGET";
        } else if tier == 3 {
          body = "BLIND | MEMORY WIPE";
        } else if tier == 4 {
          body = "BLIND | MEMORY WIPE | CRIPPLE MOVEMENT";
        } else {
          body = "BLIND | MEMORY WIPE | CRIPPLE | CALMS NON-BOSS";
          if hasNeverLock {
            body += " | NEVERLOCK: 10S CLOAK & +2 COOL";
            synergyActive = true;
          }
        }
        break;

      case "FrictionBurn":
        displayName = "FRICTION BURN";
        if tier == 2 {
          body = "APPLIES OVERHEAT";
        } else if tier == 3 {
          body = "OVERHEAT | POISONED";
        } else if tier == 4 {
          body = "OVERHEAT | POISONED | WEAPON GLITCH";
        } else {
          body = "OVERHEAT | POISONED | WEAPON GLITCH";
          if hasRawDog {
            body += " | RAWDOG: +50% THERMAL/CHEM RESIST (8S)";
            synergyActive = true;
          }
        }
        break;

      case "DeadZonePing":
        displayName = "DEAD-ZONE PING";
        if tier == 2 {
          body = "16M WALLHACK PING (10 TARGETS)";
        } else if tier == 3 {
          body = "22M PING (13 TARGETS) | 5S STEALTH (0.55X VIS)";
        } else if tier == 4 {
          body = "28M PING (16 TARGETS) | 7S STEALTH (0.40X VIS)";
        } else {
          if hasNeverLock {
            body = "42.5M PING (19 TARGETS, NEVERLOCK) | 9S STEALTH (0.30X VIS)";
            synergyActive = true;
          } else {
            body = "34M PING (19 TARGETS) | 9S STEALTH (0.30X VIS)";
          }
        }
        break;

      case "BadBatch":
        displayName = "BAD BATCH";
        if tier == 2 {
          body = "CONTAGION (PRIMARY TARGET)";
        } else if tier == 3 {
          body = "CONTAGION | SPREADS TO 2 NEARBY (4M)";
        } else if tier == 4 {
          body = "CONTAGION + BLIND | SPREADS TO 3 NEARBY (5.5M)";
        } else {
          body = "CONTAGION + BLIND + WEAPON GLITCH | SPREADS TO 4 NEARBY (7M)";
          if hasSmoothSkin || hasRawDog {
            body += " | +15% SPEED (6S)";
            synergyActive = true;
          }
        }
        break;

      case "AlibiSpoof":
        displayName = "ALIBI SPOOF";
        if tier == 2 {
          body = "6S STEALTH CLOAK (0.40X VIS)";
        } else if tier == 3 {
          body = "7.5S STEALTH (0.40X VIS) | HALTS ACTIVE TRACE";
        } else if tier == 4 {
          body = "9S STEALTH (0.30X VIS) | HALTS TRACE | RESETS 5 ENEMIES (14M)";
        } else {
          body = "10.5S STEALTH (0.30X VIS) | HALTS TRACE | RESETS 8 ENEMIES (20M)";
          if hasNeverLock {
            body += " | NEVERLOCK: PINGS RESET TARGETS";
            synergyActive = true;
          }
        }
        break;

      case "BlackoutTab":
        displayName = "BLACKOUT TAB";
        if tier == 2 {
          body = "MEMORY WIPE + BLIND (NON-BOSS)";
        } else if tier == 3 {
          body = "MEMORY WIPE + BLIND + CRIPPLE MOVEMENT (NON-BOSS)";
        } else if tier == 4 {
          body = "NON-LETHAL KO + MEMORY WIPE + BLIND + CRIPPLE (NON-BOSS)";
        } else {
          body = "NON-LETHAL KO (NON-BOSS) | CLEARS ACTIVE TRACE";
          if hasVelvet {
            body += " | VELVET TOUCH: 10S STEALTH (0.40X VIS)";
            synergyActive = true;
          }
        }
        break;

      case "ChromeTax":
        displayName = "CHROME TAX";
        if tier == 2 {
          body = "CYBERWARE MALFUNCTION";
        } else if tier == 3 {
          body = "CYBERWARE MALFUNCTION | EXTRACTS 1 RARE COMP (1X/NPC)";
        } else if tier == 4 {
          body = "MALFUNCTION + CRIPPLE | EXTRACTS 1 EPIC COMP (1X/NPC)";
        } else {
          body = "MALFUNCTION + CRIPPLE | 1 LEGENDARY COMP (1X/NPC) | SKIM COMBO: +1 COMP & 150 EDDIES";
        }
        break;

      case "PhantomPulse":
        displayName = "PHANTOM PULSE";
        if tier == 2 {
          body = "BLINDS SINGLE TARGET";
        } else if tier == 3 {
          body = "BLIND | DROPS NON-BOSS OUT OF ALERT";
        } else if tier == 4 {
          body = "BLIND | DROPS NON-BOSS OUT OF ALERT";
          if hasNeverLock {
            body += " | NEVERLOCK: SPREADS TO 2 NEARBY (6M)";
            synergyActive = true;
          }
        } else {
          body = "BLIND | DROPS NON-BOSS OUT OF ALERT";
          if hasNeverLock {
            body += " | NEVERLOCK: SPREADS TO 3 NEARBY (9M)";
            synergyActive = true;
          }
        }
        break;

      case "SiphonCharge":
        displayName = "SIPHON CHARGE";
        if tier == 2 {
          body = "DRAINS 20% STAMINA | RESTORES 15% STAMINA";
        } else if tier == 3 {
          body = "DRAINS 25% STAMINA | +20% STAMINA | WEAPON GLITCH";
        } else if tier == 4 {
          body = "DRAINS 30% STAMINA | +25% STAMINA | WEAPON GLITCH | +8% HP";
        } else {
          body = "DRAINS 35% STAMINA | +30% STAMINA | WEAPON GLITCH | +12% HP";
          if hasRawDog {
            body += " | RAWDOG: +2 BODY (6S)";
            synergyActive = true;
          }
        }
        break;

      case "BlackMarketSpoof":
        displayName = "BLACK-MARKET SPOOF";
        if tier == 2 {
          body = "WEAPON GLITCH + BLIND (NON-BOSS)";
        } else if tier == 3 {
          body = "WEAPON GLITCH + BLIND + CYBERWARE MALFUNCTION (NON-BOSS)";
        } else if tier == 4 {
          body = "MADNESS FRENZY + MALFUNCTION + GLITCH + BLIND (NON-BOSS)";
        } else {
          body = "MADNESS FRENZY + MALFUNCTION + GLITCH + BLIND (NON-BOSS)";
          if hasSmoothSkin {
            body += " | SMOOTHSKIN: 10S STEALTH (0.35X VIS)";
            synergyActive = true;
          }
        }
        break;

      case "VelvetLocking":
        displayName = "VELVET LOCKING";
        if tier == 2 {
          body = "CRIPPLE MOVEMENT";
        } else if tier == 3 {
          body = "CRIPPLE MOVEMENT | MEMORY WIPE";
        } else if tier == 4 {
          body = "CRIPPLE MOVEMENT | MEMORY WIPE | CYBERWARE MALFUNCTION";
        } else {
          body = "CRIPPLE | MEMORY WIPE | CYBERWARE MALFUNCTION";
          if hasVelvet {
            body += " | VELVET TOUCH: BLIND & 8S STEALTH (0.35X VIS)";
            synergyActive = true;
          }
        }
        break;

      default:
        return result;
    }

    result.show = true;
    result.headerText = displayName + " // TIER " + IntToString(tier) + (synergyActive ? " | [SYNERGY ACTIVE]" : "");
    result.bodyText = body;
    result.accentKind = synergyActive ? 3 : 0;
    return result;
  }

  // ============================================================================
  // 3. VANILLA QUICKHACKS & DEVICE HACKS (Equipped Tier Description Only)
  // ============================================================================

  private static func BuildVanillaQuickhackOutline(data: ref<QuickhackData>) -> ref<MordeakScannerOutlineEntry> {
    let result = new MordeakScannerOutlineEntry();
    result.show = false;

    let title = MordeakScannerOutlineBuilder.ResolveText(data.m_title);
    let desc = MordeakScannerOutlineBuilder.CleanBriefText(MordeakScannerOutlineBuilder.ResolveText(data.m_description), 155);

    if StrLen(title) == 0 && StrLen(desc) == 0 {
      return result;
    }

    let tierTag = "";
    if Equals(data.m_type, gamedataObjectActionType.DeviceQuickHack) {
      tierTag = "DEVICE HACK";
    } else if data.m_quality >= 5 {
      tierTag = "TIER 5+";
    } else if data.m_quality > 0 {
      tierTag = "TIER " + IntToString(data.m_quality + 1);
    } else {
      tierTag = "QUICKHACK";
    }

    result.show = true;
    if StrLen(title) > 0 {
      result.headerText = title + " // " + tierTag;
    } else {
      result.headerText = tierTag;
    }
    result.bodyText = desc;
    return result;
  }

  // ============================================================================
  // HELPERS
  // ============================================================================

  private static func ResolveText(raw: String) -> String {
    if StrLen(raw) == 0 {
      return "";
    }
    let loc = GetLocalizedText(raw);
    if StrLen(loc) > 0 && NotEquals(loc, raw) {
      return loc;
    }
    if !StrBeginsWith(raw, "LocKey#") {
      return raw;
    }
    return "";
  }

  private static func StripMarkupTags(text: String) -> String {
    let current = text;
    let guardCount = 0;
    while guardCount < 32 {
      let openIdx = StrFindFirst(current, "<");
      if openIdx < 0 {
        break;
      }
      let afterOpen = StrMid(current, openIdx + 1);
      let relClose = StrFindFirst(afterOpen, ">");
      if relClose < 0 {
        break;
      }
      let before = StrLeft(current, openIdx);
      let after = StrMid(afterOpen, relClose + 1);
      current = before + after;
      guardCount += 1;
    }
    return current;
  }

  private static func CleanBriefText(text: String, maxChars: Int32) -> String {
    if StrLen(text) == 0 {
      return "";
    }
    let clean = MordeakScannerOutlineBuilder.StripMarkupTags(text);
    clean = StrReplaceAll(clean, "\r\n", " ");
    clean = StrReplaceAll(clean, "\n", " ");
    clean = StrReplaceAll(clean, "\r", " ");
    clean = StrReplaceAll(clean, "\t", " ");
    clean = StrReplaceAll(clean, "  ", " ");
    clean = StrReplaceAll(clean, "  ", " ");

    if StrLen(clean) > maxChars {
      let cut = StrLeft(clean, maxChars - 3);
      let lastSpace = StrFindLast(cut, " ");
      if lastSpace > (maxChars / 2) {
        cut = StrLeft(cut, lastSpace);
      }
      clean = cut + "...";
    }
    return clean;
  }

  private static func GetPlayerLevel(game: GameInstance, player: wref<PlayerPuppet>) -> Int32 {
    let stats = GameInstance.GetStatsSystem(game);
    if !IsDefined(stats) || !IsDefined(player) {
      return 1;
    }
    return Cast<Int32>(stats.GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.Level));
  }

  private static func GetPlayerStreetCred(player: wref<PlayerPuppet>) -> Int32 {
    if !IsDefined(player) {
      return 1;
    }
    let devData = PlayerDevelopmentSystem.GetData(player);
    if !IsDefined(devData) {
      return 1;
    }
    return devData.GetProficiencyLevel(gamedataProficiencyType.StreetCred);
  }
}

// ==============================================================================
// QUICKHACKS LIST HUD CONTROLLER INTEGRATION (Layout B Under Cyberdeck RAM Bar)
// ==============================================================================

@addField(QuickhacksListGameController)
private let m_mordeakOutlineRoot: ref<inkFlex>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBg: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBorderTop: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBorderBottom: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBorderLeft: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBorderRight: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineDivider: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineDividerWrap: ref<inkFlex>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineDividerShadow: ref<inkRectangle>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineHeader: ref<inkText>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineHeaderShadow: ref<inkText>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBodyWrap: ref<inkFlex>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBody: ref<inkText>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineBodyShadow: ref<inkText>;

@addField(QuickhacksListGameController)
private let m_mordeakOutlineAttached: Bool;

@addField(QuickhacksListGameController)
private let m_mordeakLastSelected: ref<QuickhackData>;

@addMethod(QuickhacksListGameController)
private func MordeakContainsWidget(container: wref<inkCompoundWidget>, target: wref<inkWidget>, depth: Int32) -> Bool {
  if !IsDefined(container) || !IsDefined(target) || depth > 8 {
    return false;
  }

  let count = container.GetNumChildren();
  let i = 0;
  while i < count {
    let child = container.GetWidgetByIndex(i);
    if IsDefined(child) {
      if Equals(child, target) {
        return true;
      }
      let childCompound = child as inkCompoundWidget;
      if IsDefined(childCompound) && this.MordeakContainsWidget(childCompound, target, depth + 1) {
        return true;
      }
    }
    i += 1;
  }

  return false;
}

@addMethod(QuickhacksListGameController)
private func MordeakFindReferenceText(container: wref<inkCompoundWidget>, depth: Int32) -> wref<inkText> {
  if !IsDefined(container) || depth > 8 {
    return null;
  }

  let listWidget = inkWidgetRef.Get(this.m_listWidget);
  let count = container.GetNumChildren();
  let i = 0;
  while i < count {
    let child = container.GetWidgetByIndex(i);
    if IsDefined(child) && NotEquals(child, listWidget) && NotEquals(child.GetName(), n"MordeakScannerOutlineRoot") {
      let childName = child.GetName();
      let asText = child as inkText;
      if IsDefined(asText) {
        if Equals(childName, n"avaliableMemory") || Equals(childName, n"availableMemory") || Equals(childName, n"memory") {
          return asText;
        }
        let upper = StrUpper(asText.GetText());
        if StrContains(upper, "RAM") || StrContains(upper, "CYBERDECK") {
          return asText;
        }
      }

      let childCompound = child as inkCompoundWidget;
      if IsDefined(childCompound) {
        let nested = this.MordeakFindReferenceText(childCompound, depth + 1);
        if IsDefined(nested) {
          return nested;
        }
      }
    }
    i += 1;
  }

  return null;
}

@addMethod(QuickhacksListGameController)
private func MordeakFindRamVerticalPanel(root: wref<inkCompoundWidget>) -> wref<inkVerticalPanel> {
  if !IsDefined(root) {
    return null;
  }

  let ramText = this.MordeakFindReferenceText(root, 0);
  if !IsDefined(ramText) {
    return null;
  }

  // Walk up to the OUTERMOST inkVerticalPanel that holds the full RAM block
  // (header + red divider + cyan RAM bar cells) without enclosing m_listWidget,
  // so appending our outline always places it BELOW the cyan RAM bar cells
  // instead of pushing the RAM bars down.
  let listWidget = inkWidgetRef.Get(this.m_listWidget);
  let rootWidget: wref<inkWidget> = root;
  let current: wref<inkWidget> = ramText.GetParentWidget();
  let bestVPanel: wref<inkVerticalPanel> = null;
  let hops = 0;
  while IsDefined(current) && NotEquals(current, rootWidget) && hops < 8 {
    if Equals(current, listWidget) {
      break;
    }
    let vPanel = current as inkVerticalPanel;
    if IsDefined(vPanel) {
      if !IsDefined(listWidget) || !this.MordeakContainsWidget(vPanel, listWidget, 0) {
        bestVPanel = vPanel;
      } else {
        break;
      }
    }
    current = current.GetParentWidget();
    hops += 1;
  }

  return bestVPanel;
}

@addMethod(QuickhacksListGameController)
private func MordeakSyncOutlineStyle(accentKind: Int32) -> Void {
  if !IsDefined(this.m_mordeakOutlineHeader) || !IsDefined(this.m_mordeakOutlineBody) || !IsDefined(this.m_mordeakOutlineDivider) {
    return;
  }

  // Native Cyberpunk 2077 RAM / Patrol Officer cyan + quickhack row dark glass backdrop (default)
  let accentTint = new HDRColor(0.3686, 0.9647, 1.0, 1.0);
  let bodyTint = new HDRColor(0.3686, 0.9647, 1.0, 1.0);
  let bgTint = new HDRColor(0.015, 0.032, 0.045, 1.0);
  let shadowTint = new HDRColor(0.0, 0.0, 0.0, 1.0);

  let settings = MordeakDeckSettings.Get(GetGameInstance());
  let useDeckAccents = !IsDefined(settings) || settings.scannerDeckAccentColors;
  let userOpacity = 1.0;
  if IsDefined(settings) {
    userOpacity = settings.hudOpacity;
    if userOpacity < 0.1 {
      userOpacity = 0.1;
    } else if userOpacity > 1.0 {
      userOpacity = 1.0;
    }
  }

  if useDeckAccents {
    if accentKind == 1 {
      // Joy Deck: Neon Magenta
      accentTint = new HDRColor(1.0, 0.30, 0.72, 1.0);
      bodyTint = new HDRColor(1.0, 0.74, 0.90, 1.0);
      bgTint = new HDRColor(0.045, 0.014, 0.035, 1.0);
    } else if accentKind == 2 {
      // Black Deck: Blackwall Crimson
      accentTint = new HDRColor(1.0, 0.22, 0.26, 1.0);
      bodyTint = new HDRColor(1.0, 0.70, 0.72, 1.0);
      bgTint = new HDRColor(0.050, 0.012, 0.015, 1.0);
    } else if accentKind == 3 {
      // Active Cyberware Synergy: Bright Gold accent + crisp high-contrast body
      accentTint = new HDRColor(1.0, 0.84, 0.24, 1.0);
      bodyTint = new HDRColor(0.95, 0.96, 1.0, 1.0);
      bgTint = new HDRColor(0.045, 0.036, 0.012, 1.0);
    }
  } else if IsDefined(settings) && Equals(settings.uiTheme, MordeakUiTheme.NeonMagenta) {
    accentTint = new HDRColor(1.0, 0.30, 0.72, 1.0);
    bodyTint = new HDRColor(1.0, 0.74, 0.90, 1.0);
    bgTint = new HDRColor(0.045, 0.014, 0.035, 1.0);
  }

  if IsDefined(this.m_mordeakOutlineBg) {
    this.m_mordeakOutlineBg.SetTintColor(bgTint);
    this.m_mordeakOutlineBg.SetOpacity(0.82 * userOpacity);
  }
  if IsDefined(this.m_mordeakOutlineBorderTop) {
    this.m_mordeakOutlineBorderTop.SetTintColor(accentTint);
    this.m_mordeakOutlineBorderTop.SetOpacity(0.75 * userOpacity);
  }
  if IsDefined(this.m_mordeakOutlineBorderBottom) {
    this.m_mordeakOutlineBorderBottom.SetTintColor(accentTint);
    this.m_mordeakOutlineBorderBottom.SetOpacity(0.60 * userOpacity);
  }
  if IsDefined(this.m_mordeakOutlineBorderLeft) {
    this.m_mordeakOutlineBorderLeft.SetTintColor(accentTint);
    this.m_mordeakOutlineBorderLeft.SetOpacity(0.75 * userOpacity);
  }
  if IsDefined(this.m_mordeakOutlineBorderRight) {
    this.m_mordeakOutlineBorderRight.SetTintColor(accentTint);
    this.m_mordeakOutlineBorderRight.SetOpacity(0.60 * userOpacity);
  }

  this.m_mordeakOutlineDivider.SetTintColor(accentTint);
  this.m_mordeakOutlineDivider.SetOpacity(0.50 * userOpacity);
  if IsDefined(this.m_mordeakOutlineDividerShadow) {
    this.m_mordeakOutlineDividerShadow.SetTintColor(shadowTint);
    this.m_mordeakOutlineDividerShadow.SetOpacity(0.50 * userOpacity);
  }

  this.m_mordeakOutlineHeader.SetTintColor(accentTint);
  this.m_mordeakOutlineHeader.SetOpacity(1.0 * userOpacity);
  if IsDefined(this.m_mordeakOutlineHeaderShadow) {
    this.m_mordeakOutlineHeaderShadow.SetTintColor(shadowTint);
    this.m_mordeakOutlineHeaderShadow.SetOpacity(0.85 * userOpacity);
  }

  this.m_mordeakOutlineBody.SetTintColor(bodyTint);
  this.m_mordeakOutlineBody.SetOpacity(0.96 * userOpacity);
  if IsDefined(this.m_mordeakOutlineBodyShadow) {
    this.m_mordeakOutlineBodyShadow.SetTintColor(shadowTint);
    this.m_mordeakOutlineBodyShadow.SetOpacity(0.82 * userOpacity);
  }
}

@addMethod(QuickhacksListGameController)
private func MordeakEnsureOutlineWidget() -> Void {
  if this.m_mordeakOutlineAttached && IsDefined(this.m_mordeakOutlineRoot) {
    return;
  }

  let root = this.GetRootCompoundWidget();
  if !IsDefined(root) {
    return;
  }

  // Outer card wrapper matching Cyberpunk's native quickhack row translucent dark card + cyan frame
  let card = new inkFlex();
  card.SetName(n"MordeakScannerOutlineRoot");
  card.SetHAlign(inkEHorizontalAlign.Center);
  card.SetVAlign(inkEVerticalAlign.Top);
  card.SetFitToContent(true);
  card.SetInteractive(false);
  card.SetVisible(false);

  // Dark translucent slate-teal backdrop
  let bg = new inkRectangle();
  bg.SetName(n"MordeakScannerOutlineBg");
  bg.SetHAlign(inkEHorizontalAlign.Fill);
  bg.SetVAlign(inkEVerticalAlign.Fill);
  bg.SetInteractive(false);
  bg.Reparent(card);

  // Crisp 2px cyan frame around the card (top, bottom, left, right)
  let borderTop = new inkRectangle();
  borderTop.SetName(n"MordeakScannerOutlineBorderTop");
  borderTop.SetHAlign(inkEHorizontalAlign.Fill);
  borderTop.SetVAlign(inkEVerticalAlign.Top);
  borderTop.SetSize(new Vector2(0.0, 2.0));
  borderTop.SetInteractive(false);
  borderTop.Reparent(card);

  let borderBottom = new inkRectangle();
  borderBottom.SetName(n"MordeakScannerOutlineBorderBottom");
  borderBottom.SetHAlign(inkEHorizontalAlign.Fill);
  borderBottom.SetVAlign(inkEVerticalAlign.Bottom);
  borderBottom.SetSize(new Vector2(0.0, 2.0));
  borderBottom.SetInteractive(false);
  borderBottom.Reparent(card);

  let borderLeft = new inkRectangle();
  borderLeft.SetName(n"MordeakScannerOutlineBorderLeft");
  borderLeft.SetHAlign(inkEHorizontalAlign.Left);
  borderLeft.SetVAlign(inkEVerticalAlign.Fill);
  borderLeft.SetSize(new Vector2(2.0, 0.0));
  borderLeft.SetInteractive(false);
  borderLeft.Reparent(card);

  let borderRight = new inkRectangle();
  borderRight.SetName(n"MordeakScannerOutlineBorderRight");
  borderRight.SetHAlign(inkEHorizontalAlign.Right);
  borderRight.SetVAlign(inkEVerticalAlign.Fill);
  borderRight.SetSize(new Vector2(2.0, 0.0));
  borderRight.SetInteractive(false);
  borderRight.Reparent(card);

  // Padded inner text column
  let panel = new inkVerticalPanel();
  panel.SetName(n"MordeakScannerOutlineContent");
  panel.SetHAlign(inkEHorizontalAlign.Center);
  panel.SetVAlign(inkEVerticalAlign.Top);
  panel.SetFitToContent(true);
  panel.SetMargin(new inkMargin(30.0, 14.0, 30.0, 16.0));
  panel.SetInteractive(false);
  panel.Reparent(card);

  // Line 1: Action Name // Tier or Deck Skill Tag (with crisp dark drop shadow)
  let headerWrap = new inkFlex();
  headerWrap.SetName(n"MordeakScannerOutlineHeaderWrap");
  headerWrap.SetHAlign(inkEHorizontalAlign.Center);
  headerWrap.SetVAlign(inkEVerticalAlign.Top);
  headerWrap.SetFitToContent(true);
  headerWrap.SetInteractive(false);
  headerWrap.Reparent(panel);

  let headerShadow = new inkText();
  headerShadow.SetName(n"MordeakScannerOutlineHeaderShadow");
  headerShadow.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
  headerShadow.SetFontStyle(n"Bold");
  headerShadow.SetFontSize(30);
  headerShadow.SetLetterCase(textLetterCase.UpperCase);
  headerShadow.SetHorizontalAlignment(textHorizontalAlignment.Center);
  headerShadow.SetHAlign(inkEHorizontalAlign.Center);
  headerShadow.SetVAlign(inkEVerticalAlign.Top);
  headerShadow.SetFitToContent(true);
  headerShadow.SetMargin(new inkMargin(2.0, 2.0, 0.0, 0.0));
  headerShadow.SetInteractive(false);
  headerShadow.Reparent(headerWrap);

  let header = new inkText();
  header.SetName(n"MordeakScannerOutlineHeader");
  header.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
  header.SetFontStyle(n"Bold");
  header.SetFontSize(30);
  header.SetLetterCase(textLetterCase.UpperCase);
  header.SetHorizontalAlignment(textHorizontalAlignment.Center);
  header.SetHAlign(inkEHorizontalAlign.Center);
  header.SetVAlign(inkEVerticalAlign.Top);
  header.SetFitToContent(true);
  header.SetInteractive(false);
  header.Reparent(headerWrap);

  // Subtle thin inner cyan rule separating header and outline body
  let dividerWrap = new inkFlex();
  dividerWrap.SetName(n"MordeakScannerOutlineDividerWrap");
  dividerWrap.SetHAlign(inkEHorizontalAlign.Center);
  dividerWrap.SetVAlign(inkEVerticalAlign.Top);
  dividerWrap.SetFitToContent(true);
  dividerWrap.SetMargin(new inkMargin(0.0, 6.0, 0.0, 8.0));
  dividerWrap.SetInteractive(false);
  dividerWrap.Reparent(panel);

  let dividerShadow = new inkRectangle();
  dividerShadow.SetName(n"MordeakScannerOutlineDividerShadow");
  dividerShadow.SetSize(new Vector2(360.0, 2.0));
  dividerShadow.SetHAlign(inkEHorizontalAlign.Center);
  dividerShadow.SetVAlign(inkEVerticalAlign.Top);
  dividerShadow.SetMargin(new inkMargin(2.0, 2.0, 0.0, 0.0));
  dividerShadow.SetInteractive(false);
  dividerShadow.Reparent(dividerWrap);

  let divider = new inkRectangle();
  divider.SetName(n"MordeakScannerOutlineDivider");
  divider.SetSize(new Vector2(360.0, 2.0));
  divider.SetHAlign(inkEHorizontalAlign.Center);
  divider.SetVAlign(inkEVerticalAlign.Top);
  divider.SetInteractive(false);
  divider.Reparent(dividerWrap);

  // Line 2: Brief unlocked-only effect outline (with crisp dark drop shadow)
  let bodyWrap = new inkFlex();
  bodyWrap.SetName(n"MordeakScannerOutlineBodyWrap");
  bodyWrap.SetHAlign(inkEHorizontalAlign.Center);
  bodyWrap.SetVAlign(inkEVerticalAlign.Top);
  bodyWrap.SetFitToContent(true);
  bodyWrap.SetInteractive(false);
  bodyWrap.Reparent(panel);

  let bodyShadow = new inkText();
  bodyShadow.SetName(n"MordeakScannerOutlineBodyShadow");
  bodyShadow.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
  bodyShadow.SetFontStyle(n"Semi-Bold");
  bodyShadow.SetFontSize(26);
  bodyShadow.SetLetterCase(textLetterCase.UpperCase);
  bodyShadow.SetHorizontalAlignment(textHorizontalAlignment.Center);
  bodyShadow.SetHAlign(inkEHorizontalAlign.Center);
  bodyShadow.SetVAlign(inkEVerticalAlign.Top);
  bodyShadow.SetWrapping(true, 900.0);
  bodyShadow.SetFitToContent(true);
  bodyShadow.SetMargin(new inkMargin(2.0, 2.0, 0.0, 0.0));
  bodyShadow.SetInteractive(false);
  bodyShadow.Reparent(bodyWrap);

  let body = new inkText();
  body.SetName(n"MordeakScannerOutlineBody");
  body.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
  body.SetFontStyle(n"Semi-Bold");
  body.SetFontSize(26);
  body.SetLetterCase(textLetterCase.UpperCase);
  body.SetHorizontalAlignment(textHorizontalAlignment.Center);
  body.SetHAlign(inkEHorizontalAlign.Center);
  body.SetVAlign(inkEVerticalAlign.Top);
  body.SetWrapping(true, 900.0);
  body.SetFitToContent(true);
  body.SetInteractive(false);
  body.Reparent(bodyWrap);

  // Dock below the outer RAM vertical panel (after the cyan RAM bar cells),
  // falling back to TopCenter below the RAM cells if restructured by another mod.
  let ramVPanel = this.MordeakFindRamVerticalPanel(root);
  if IsDefined(ramVPanel) {
    card.SetMargin(new inkMargin(0.0, 18.0, 0.0, 0.0));
    card.Reparent(ramVPanel);
  } else {
    card.SetAnchor(inkEAnchor.TopCenter);
    card.SetAnchorPoint(new Vector2(0.5, 0.0));
    card.SetMargin(new inkMargin(0.0, 300.0, 0.0, 0.0));
    card.Reparent(root);
  }

  this.m_mordeakOutlineRoot = card;
  this.m_mordeakOutlineBg = bg;
  this.m_mordeakOutlineBorderTop = borderTop;
  this.m_mordeakOutlineBorderBottom = borderBottom;
  this.m_mordeakOutlineBorderLeft = borderLeft;
  this.m_mordeakOutlineBorderRight = borderRight;
  this.m_mordeakOutlineDividerWrap = dividerWrap;
  this.m_mordeakOutlineDivider = divider;
  this.m_mordeakOutlineDividerShadow = dividerShadow;
  this.m_mordeakOutlineHeader = header;
  this.m_mordeakOutlineHeaderShadow = headerShadow;
  this.m_mordeakOutlineBodyWrap = bodyWrap;
  this.m_mordeakOutlineBody = body;
  this.m_mordeakOutlineBodyShadow = bodyShadow;
  this.m_mordeakOutlineAttached = true;

  this.MordeakSyncOutlineStyle(0);
}

@addMethod(QuickhacksListGameController)
private func MordeakHideOutline() -> Void {
  if IsDefined(this.m_mordeakOutlineRoot) {
    this.m_mordeakOutlineRoot.SetVisible(false);
  }
}

@addMethod(QuickhacksListGameController)
private func MordeakUpdateOutlineForData(data: ref<QuickhackData>) -> Void {
  this.MordeakEnsureOutlineWidget();
  if !IsDefined(this.m_mordeakOutlineRoot) {
    return;
  }

  if !IsDefined(data) {
    this.MordeakHideOutline();
    return;
  }

  let entry = MordeakScannerOutlineBuilder.Build(GetGameInstance(), data);
  if !IsDefined(entry) || !entry.show {
    this.MordeakHideOutline();
    return;
  }

  this.MordeakSyncOutlineStyle(entry.accentKind);
  this.m_mordeakOutlineHeader.SetText(entry.headerText);
  if IsDefined(this.m_mordeakOutlineHeaderShadow) {
    this.m_mordeakOutlineHeaderShadow.SetText(entry.headerText);
  }

  let hasBody = StrLen(entry.bodyText) > 0;
  this.m_mordeakOutlineBody.SetText(entry.bodyText);
  if IsDefined(this.m_mordeakOutlineBodyShadow) {
    this.m_mordeakOutlineBodyShadow.SetText(entry.bodyText);
  }
  if IsDefined(this.m_mordeakOutlineDividerWrap) {
    this.m_mordeakOutlineDividerWrap.SetVisible(hasBody);
  }
  if IsDefined(this.m_mordeakOutlineBodyWrap) {
    this.m_mordeakOutlineBodyWrap.SetVisible(hasBody);
  }

  this.m_mordeakOutlineRoot.SetVisible(true);
}

// ==============================================================================
// NATIVE SCANNER QUICKHACK LIST HOOKS
// ==============================================================================

@wrapMethod(QuickhacksListGameController)
private final func PopulateData(data: array<ref<QuickhackData>>) -> Void {
  this.m_mordeakLastSelected = null;
  wrappedMethod(data);

  this.MordeakEnsureOutlineWidget();
  if ArraySize(data) == 0 {
    this.m_mordeakLastSelected = null;
    this.MordeakHideOutline();
    return;
  }

  if IsDefined(this.m_mordeakLastSelected) {
    this.MordeakUpdateOutlineForData(this.m_mordeakLastSelected);
  } else {
    this.m_mordeakLastSelected = data[0];
    this.MordeakUpdateOutlineForData(data[0]);
  }
}

@wrapMethod(QuickhacksListGameController)
private final func SelectData(data: ref<QuickhackData>) -> Void {
  wrappedMethod(data);

  this.m_mordeakLastSelected = data;
  this.MordeakUpdateOutlineForData(data);
}

@wrapMethod(QuickhacksListGameController)
private final func SetVisibility(value: Bool) -> Void {
  wrappedMethod(value);

  if !value {
    this.MordeakHideOutline();
  } else if IsDefined(this.m_mordeakLastSelected) {
    this.MordeakUpdateOutlineForData(this.m_mordeakLastSelected);
  }
}

@wrapMethod(QuickhacksListGameController)
protected cb func OnUninitialize() -> Bool {
  if IsDefined(this.m_mordeakOutlineRoot) {
    let parent = this.m_mordeakOutlineRoot.GetParentWidget() as inkCompoundWidget;
    if IsDefined(parent) {
      parent.RemoveChild(this.m_mordeakOutlineRoot);
    }
    this.m_mordeakOutlineRoot = null;
    this.m_mordeakOutlineBg = null;
    this.m_mordeakOutlineBorderTop = null;
    this.m_mordeakOutlineBorderBottom = null;
    this.m_mordeakOutlineBorderLeft = null;
    this.m_mordeakOutlineBorderRight = null;
    this.m_mordeakOutlineDividerWrap = null;
    this.m_mordeakOutlineDivider = null;
    this.m_mordeakOutlineDividerShadow = null;
    this.m_mordeakOutlineHeader = null;
    this.m_mordeakOutlineHeaderShadow = null;
    this.m_mordeakOutlineBodyWrap = null;
    this.m_mordeakOutlineBody = null;
    this.m_mordeakOutlineBodyShadow = null;
  }
  this.m_mordeakOutlineAttached = false;
  this.m_mordeakLastSelected = null;

  return wrappedMethod();
}
