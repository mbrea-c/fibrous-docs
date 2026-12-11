# Typeset Markdown

Use `ui.typeset_markdown` for a message or document that should flow through the surrounding scrolling canvas. Supply `text` and `base_dir` for relative images. For Editor colors, set `surface_hl` to the highlight group behind the image, for example the group filling a message bubble. Dynamic layout follows the allocated width. A4, A5 and Letter use physical pages. The host paints formatted text while waiting and shows an entry-local diagnostic on failure. A caller can supply a `fallback` element.

Create a handle with `require("fibrous.typeset").new()` and pass it as `preview`. Own one per view and entry above the virtualized list. Independent panels can request different widths. Use a stable string `seed` to keep the material pattern on that document. Select `style.colors = "Paper"` to enable the four controls under `style.paper_effects`. Editor is the default. In Editor appearance, fenced code uses the installed Neovim Tree-sitter parsers, highlight queries and colorscheme, including language-specific captures. A colorscheme change refreshes visible previews. Code without a matching parser or query stays plain. In Paper appearance, text, table rules, math and images print on the same stock. White areas reveal the paper. Raised fibres take up slightly less ink, and coloured edges wick along nearby fibres. A coffee ring strengthens bleed where it crosses a printed edge. Grain controls ink pickup and surface texture. Bleed controls the spread, including the coffee effect. Creases share an upper-left light source. Paper defaults to heading numbers and one crease and coffee mark per sheet. Set `heading_numbering = false` to override numbering. Tables are centered, and separators use the text foreground. A `leading_marker_hl` group adds a hanging prompt chevron at the first text baseline.

Missing Markdown image files show their alt text. Embedded data images render offline. Network images also show alt text by default, including in Weave transcripts. Set `remote_images = true` to fetch HTTP and HTTPS images using curl on the Neovim host. Each download has an 8 MiB limit and a six-second timeout. The editor caches images across renders. Docshow enables remote images by default.

Inline code in Editor appearance uses Neovim's Markdown inline code foreground.
Print and Paper use a separate ink color for code. Links are blue and underlined
in all three appearances. Click a link or press Enter on its rendered text.
Wrapped labels remain interactive across lines and page slices. A heading link
jumps within the document. Other links use `vim.ui.open`, with relative paths
resolved against `base_dir`. Supply `on_link(url)` to handle the original
destination yourself. The focused cursor exposes one terminal cell of the image.

Read `typeset.use_status(ctx, preview)` in a parent component or `preview:snapshot()` in a command. Phases are idle, queued, rendering, ready, failed and unavailable. The snapshot includes the requested revision, the last successful result's revision and page count, the last completed attempt's elapsed milliseconds, and the current error's stage and message. Dynamic counts transport images. Reading status never starts a job. Dispose the handle when its owner closes.

Two jobs can run at once across panels. Equal requests share immutable files. The cache retains up to 12 unused results within 64 MiB. Active views pin their result. Only visible images and one neighbour on each side are transmitted. The canvas tracks the component's measured rectangle as it scrolls, including inside a reply spanning multiple screens.

For Nix, include the `typeset-tools` runtimepath output alongside Fibrous. For a source install, install Pandoc with a Typst writer, Typst, Python 3 with NumPy and Pillow, Cairo and librsvg. Paper uses libdeflate for faster lossless PNG encoding when available. The Nix runtime includes native Rust kernels for ink and compositing. The source installation has a NumPy fallback. Large sheets, including a single physical page, can be painted in parallel at the same resolution. A Kitty-compatible terminal and true colour are required to display the images.
