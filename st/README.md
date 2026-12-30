# st

Config for [st](https://st.suckless.org/), the suckless simple terminal.
Built from the **0.9.3** tarball; st is configured at compile time, so
`config.h` here is the source of truth — the build tree lives at `~/st-0.9.3`
and installs to `/usr/local/bin/st`.

## Patches applied

Downloaded from the URLs below. **Order matters** — the kitty graphics
patch is actually built on top of glyph-wide + anysize (it already
contains the anysize changes, so no separate anysize patch is needed):

1. kitty graphics protocol — applies cleanly to vanilla 0.9.3 with
   `git apply`:
   https://st.suckless.org/patches/kitty-graphics-protocol/st-kitty-graphics-20251230-0.9.3.diff
2. wide glyph support — `patch -p1 --fuzz=3`, then hand-merge the 2
   rejected hunks in `x.c` (wrap the border-clear/bg-fill block in
   `if (dmode & DRAW_BG)`, the glyph/underline/strikethrough block in
   `if (dmode & DRAW_FG)`, and make `xdrawline` a two-pass
   BG→FG loop keeping the kitty `ATTR_IMAGE` calls in the FG pass):
   https://st.suckless.org/patches/glyph_wide_support/st-glyph-wide-support-20220411-ef05519.diff
3. clipboard — `git apply`:
   https://st.suckless.org/patches/clipboard/st-clipboard-0.8.3.diff
4. scrollback — `patch -p1 --fuzz=3`, all hunks apply with fuzz/offsets, but
   the `config.def.h` hunk lands in the wrong places (graphics block /
   `#define MODKEY`); hand-move the two entries into `mshortcuts[]` and
   `shortcuts[]` (and mirror them in `config.h`):
   https://st.suckless.org/patches/scrollback/st-scrollback-0.9.2.diff
5. scrollback mouse — `patch -p1 --fuzz=3` (same config.def.h caveat):
   https://st.suckless.org/patches/scrollback/st-scrollback-mouse-0.9.2.diff
6. scrollback mouse altscreen (wheel scrolls scrollback only outside
   `less`/`vim`) — `patch -p1 --fuzz=3`, applies to `st.c`/`st.h`/`x.c` cleanly:
   https://st.suckless.org/patches/scrollback/st-scrollback-mouse-altscreen-20220127-2c5edf2.diff

Build deps (Alpine): `build-base libx11-dev libxft-dev libxrender-dev
fontconfig-dev imlib2-dev`.

The colorscheme is hand-edited in `config.h` rather than patched — the
`st-color_schemes` / `st-colorschemes` diffs were tried and discarded.

## Customizations

- Font: `Katagami Mono:size=13` (matches `../kitty/kitty.conf`), `borderpx = 2`
- "Darkmatter" colorscheme (bg `#121113`, accents `#e78a53` / `#fbcb97`,
  cursor `#ffffff`) — **keep in sync with `../wezterm/dot-wezterm.lua`**
- Beam cursor, thickness 2; bell silenced; `worddelimiters = L" "`
- anysize centering (`halign`/`valign` = 50)
- Shortcuts: `Ctrl+Shift+C`/`V` copy/paste, `Super+V` paste,
  `Ctrl+Shift+F1/F6/F7/F8` graphics debug/dump/unload/toggle,
  `Ctrl+Shift+Right-click` previews an image with `feh`
- Scrollback: mouse wheel + `Shift+PageUp/PageDown` (2000 lines, set by
  `HISTSIZE` in `st.c`; wheel falls through to the app in alt screen)
- Backup of the pre-scrollback tree: `~/st-0.9.3-backup-*.tar.gz`

## Rebuilding

```sh
cd ~/st-0.9.3
cp ~/dotfiles/st/config.h config.h   # config.def.h is kept identical
doas make clean install
```
