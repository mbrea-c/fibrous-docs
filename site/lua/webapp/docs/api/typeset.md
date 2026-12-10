# Typeset Markdown

Use `ui.typeset_markdown` for a message or document that should flow through the surrounding scrolling canvas. Supply `text` and `base_dir` for relative images. For Editor colors, set `surface_hl` to the highlight group behind the image, for example the group filling a message bubble. Dynamic layout follows the allocated width. A4, A5 and Letter use physical pages. The host paints formatted text while waiting and shows an entry-local diagnostic on failure. A caller can supply a `fallback` element.

Create a handle with `require("fibrous.typeset").new()` and pass it as `preview`. Own one per view and entry above the virtualized list. Independent panels can request different widths. Use a stable string `seed` to keep the material pattern on that document. Select `style.colors = "Paper"` to enable the four controls under `style.paper_effects`. Editor is the default.

Read `typeset.use_status(ctx, preview)` in a parent component or `preview:snapshot()` in a command. Phases are idle, queued, rendering, ready, failed and unavailable. The snapshot includes the requested revision, the last successful result's revision and page count, the last completed attempt's elapsed milliseconds, and the current error's stage and message. Dynamic counts transport images. Reading status never starts a job. Dispose the handle when its owner closes.

Two jobs can run at once across panels. Equal requests share immutable files. The cache retains up to 12 unused results within 64 MiB. Active views pin their result. Only visible images and one neighbour on each side are transmitted. The canvas tracks the component's measured rectangle as it scrolls, including inside a reply spanning multiple screens.

For Nix, include the `typeset-tools` runtimepath output alongside Fibrous. For a source install, install Pandoc with a Typst writer, Typst, Python 3 with NumPy and Pillow, Cairo and librsvg. Paper uses libdeflate for faster lossless PNG encoding when available. Large sheets are painted in parallel at the same resolution. A Kitty-compatible terminal and true colour are required to display the images.
