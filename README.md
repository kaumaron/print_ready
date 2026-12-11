# print-border

Turns JPG exports into print-ready files at 4x6, 5x7 or 8x10, with a white border, at 300 DPI.
It works out each photo's size and orientation from its aspect ratio, so you don't sort anything by hand.

```bash
./print-border.sh --crop "/path/to/exports" -o "/path/to/exports/print-ready"
```

Output goes into `print-ready/4x6`, `print-ready/5x7` and `print-ready/8x10`, named `<photo>_<size>.jpg`.

## Setup

Needs **zsh** (the default shell on macOS) and **ImageMagick 7**, which provides the `magick` command.

1. Install ImageMagick. On macOS, with [Homebrew](https://brew.sh):
   ```bash
   brew install imagemagick
   ```
   On Linux, use your package manager, and install zsh if you don't have it. ImageMagick must be version 7: check that `magick -version` works.
2. Get the script:
   ```bash
   git clone https://github.com/kaumaron/print_ready.git
   cd print_ready
   chmod +x print-border.sh
   ```
3. Optional: to run it from any folder, link it onto your PATH:
   ```bash
   ln -s "$PWD/print-border.sh" /opt/homebrew/bin/print-border
   ```
   Then run `print-border --crop .` in any export folder.

Check it works with `./print-border.sh --help`.

## Sizes

| Print | Border | Inside the border | Crop ratio (W×H) | Inside, in pixels | File size, in pixels |
|---|---|---|---|---|---|
| 4x6  | 0.25" | 3.5 × 5.5" | 3.5 × 5.5 (1.571) | 1050 × 1650 | 1200 × 1800 |
| 5x7  | 0.25" | 4.5 × 6.5" | 4.5 × 6.5 (1.444) | 1350 × 1950 | 1500 × 2100 |
| 8x10 | 0.5"  | 7 × 9"     | 7 × 9 (1.286)     | 2100 × 2700 | 2400 × 3000 |

Pixel sizes are portrait at 300 DPI; landscape files swap them.

## Modes

| | Fit (default) | `--crop` (recommended) |
|---|---|---|
| Border | At least the target. A bit wider on one pair of sides (4x6: 0.25" / 0.375") | Exactly even on all sides |
| Photo | Nothing trimmed | Paper-ratio crops lose about 3–5% of the long side, cut evenly from both ends. Inside-the-border crops lose nothing |

An even border is the usual choice for exchange and gallery prints, because uneven borders look like a printing mistake.

## Preparing crops in Capture One

The goal is to crop to the **inside-the-border** ratio, so the script adds the border without trimming anything.

1. **Make three crop ratio presets (one time only).** Open the Crop tool's Ratio dropdown and choose **Add…**. Create:
   - `4x6 bordered`: 3.5 × 5.5
   - `5x7 bordered`: 4.5 × 6.5
   - `8x10 bordered`: 7 × 9

   Capture One handles portrait or landscape by switching the crop's orientation, so one preset covers both.
2. **Crop each image** with the preset for the print size you want.
   To print one photo at more than one size, make a **variant** for each size and crop each one separately.
3. **Export** with a recipe set to: JPEG, quality 100, sRGB (or the lab's ICC profile if they give one), at full size or no smaller than the "Inside, in pixels" column.
   The script does the final resize.
4. **Run the script** on the export folder with `--crop`.
5. **Check `print-ready/`.** Then order at the matching size with **no crop / print as is / no auto-correct**, so the lab doesn't trim the border.

Ordinary paper-ratio crops (2:3, 5:7, 4:5) still work. With `--crop`, those lose a thin strip from each long end, so watch anything framed tight to the edge.

## How a size is chosen

For each photo the script takes the long side divided by the short side. It matches that to the closest paper ratio or inside-the-border ratio above.
Anything more than 3% off every size is skipped with a warning; a square crop, for example.

## Options

| Flag | Effect |
|---|---|
| `--crop` | Even borders (see Modes) |
| `--dpi N` | Output resolution (default 300) |
| `-o DIR` | Output folder (default `./print-ready`) |

Inputs can be a folder (not searched recursively) or individual files.
The script always writes new files and never changes the originals.
Re-running it overwrites the files in the output folder.

## License

MIT. See [LICENSE](LICENSE).
