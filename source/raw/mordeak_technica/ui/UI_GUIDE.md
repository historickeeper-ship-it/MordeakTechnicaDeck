# Mordeak Technica Deck — WolvenKit UI Asset Guide

## Folder Layout

- **`source/raw/mordeak_technica/ui/`** — Working files (`.png`, `.tga`, `.psd`, `.inkatlas.json`). Ignored during `.archive` packing.
  - `icons/decks/` — Source images for Joy Deck, Net Deck, and Black Deck icons.
  - `icons/quickhacks/` — Source images for the 12 custom quickhacks + Complete Suite bundle.
  - `icons/items/` — Source images for the H10 Gift Package and Master Certificate.
  - `widgets/` — Working UI widget/style sources.
- **`source/archive/mordeak_technica/ui/`** — Cooked CR2W assets (`.xbm`, `.inkatlas`, `.inkwidget`, `.inkstyle`) packed into `MordeakTechnicaDeck.archive`.

## Recommended WolvenKit Icon Workflow

1. Place your source `.png` icons (typically `160x160` or `256x256` RGBA PNGs) in the matching `source/raw/mordeak_technica/ui/icons/...` folder.
2. In WolvenKit, open **Tools → Import Tool** (or right-click the PNGs → **Import** with TextureGroup `TEXG_Generic_UI` and `sRGB` enabled) so they compile as `.xbm` files into the mirrored `source/archive/mordeak_technica/ui/icons/...` folder.
3. Create an `.inkatlas` file (e.g., `source/archive/mordeak_technica/ui/icons/decks/mordeak_decks.inkatlas`) mapping your `.xbm` slots (`joy_deck`, `net_deck`, `black_deck`).
4. Link each icon in your TweakXL YAML (`r6/tweaks/MordeakTechnicaDeck/decks.yaml` or `quickhacks.yaml`):

```yaml
UIIcon.Mordeak_JoyDeck:
  $type: gamedataUIIcon_Record
  atlasResourcePath: mordeak_technica\ui\icons\decks\mordeak_decks.inkatlas
  atlasPartName: joy_deck

Items.Mordeak_JoyDeck_Base:
  icon: UIIcon.Mordeak_JoyDeck
```
