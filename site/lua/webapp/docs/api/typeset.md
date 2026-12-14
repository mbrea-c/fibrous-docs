# Typeset Markdown

Use `ui.typeset_markdown` for a message or document that should flow through the surrounding scrolling canvas. Supply `text` and `base_dir` for relative images. For Editor colors, set `surface_hl` to the highlight group behind the image, for example the group filling a message bubble. Dynamic layout follows the allocated width. A4, A5 and Letter use physical pages. The host paints formatted text while waiting and shows an entry-local diagnostic on failure. A caller can supply a `fallback` element.

Create a handle with `require("fibrous.typeset").new()` and pass it as `preview`. Own one per view and entry above the virtualized list. Independent panels can request different widths. Use a stable string `seed` to keep the material pattern on that document. Select `style.colors = "Paper"` to enable the print and material controls under `style.paper_effects`. Editor is the default. In Editor appearance, fenced code uses the installed Neovim Tree-sitter parsers, highlight queries and colorscheme, including language-specific captures. A colorscheme change refreshes visible previews. Code without a matching parser or query stays plain. In Paper appearance, text, table rules, math and images print on the same stock. White areas reveal the paper. A 240 DPI print head deposits overlapping round spots of ink. Set `style.paper_effects.printer_dpi` to 72, 96, 120, 180, 240 or 300 to change the physical dot spacing. Preview resolution follows the display. Fibre texture controls uneven contact inside strokes, and ink bleed lets pigment wick along fibres. Coffee moves a small amount of ink where the visible cup ring crosses a stroke. The center of the ring stays dry. Creases share an upper-left light source. Paper defaults to heading numbers and one crease and coffee mark per sheet. Set `heading_numbering = false` to override numbering. Tables are centered and use foreground-coloured horizontal and vertical rules. A `leading_marker_hl` group adds a hanging prompt chevron at the first text baseline.

Blockquotes have an inset rule at each nesting level. Note, Tip, Important, Warning and Caution alerts each have a coloured title and rule. The alert body can start on the marker line or the following line. Fenced `mermaid` blocks render as vector diagrams using the local `mmdr` executable. The Nix tools include it. Source installs can add `mermaid-rs-renderer` for this feature. If the renderer is unavailable or rejects a diagram, its source stays visible.

Missing Markdown image files show their alt text. Embedded data images render offline. Network images also show alt text by default, including in Weave transcripts. Set `remote_images = true` to fetch HTTP and HTTPS images using curl on the Neovim host. Each download has an 8 MiB limit and a six-second timeout. The editor caches images across renders. Docshow enables remote images by default.

In Editor appearance, headings use the same Neovim foregrounds as formatted
Markdown, from `@markup.heading.1` through `@markup.heading.6`. Print and Paper
keep their usual ink colors. In all three appearances, headings range from
150% of the body size at level 1 to 110% at level 6. Extra space above each
heading separates it from the preceding section.

Pass `highlights = { { start_byte = 0, end_byte = 5 } }` to mark the first
five bytes of Markdown. Offsets are zero-based UTF-8 byte positions in `text`
and the end is exclusive. Use character boundaries. Overlapping ranges merge.
Set `highlight_hl` to a Neovim group for the foreground and background.
It defaults to `Search`. Prose highlights wrap with the text. Inline code and
math are marked as a unit. Fences, display math and images get an outline.
A range covering only hidden syntax may have no visible mark. With a `source`
descriptor, `fibrous.sources.project` can locate the first rendered row of
each mark. The image itself has no selectable text.

Inline code in Editor appearance uses Neovim's Markdown inline code foreground.
Print and Paper use a separate ink color for code. Links are blue and underlined
in all three appearances. Click a link or press Enter on its rendered text.
Wrapped labels remain interactive across lines and page slices. A heading link
jumps within the document. Other links use `vim.ui.open`, with relative paths
resolved against `base_dir`. Supply `on_link(url)` to handle the original
destination yourself. The focused cursor exposes one terminal cell of the image.

Read `typeset.use_status(ctx, preview)` in a parent component or `preview:snapshot()` in a command. Phases are idle, queued, rendering, ready, failed and unavailable. The snapshot includes the requested revision, the last successful result's revision and page count, the last completed attempt's elapsed milliseconds, and the current error's stage and message. Dynamic counts transport images. Reading status never starts a job. Dispose the handle when its owner closes.

Two jobs can run at once across panels. Equal requests share immutable files. The cache retains up to 12 unused results within 64 MiB. Active views pin their result. Only visible images and one neighbour on each side are transmitted. The canvas tracks the component's measured rectangle as it scrolls, including inside a reply spanning multiple screens.

For Nix, include the `typeset-tools` runtimepath output alongside Fibrous. Source installations need Pandoc with a Typst writer, Typst, and `inkgrain` on the Neovim host's `PATH`. Inkgrain rasterizes the pages and applies the Paper effects. Large sheets can be painted in parallel at the same resolution. A Kitty-compatible terminal and true colour are required to display the images. [Inkgrain](https://github.com/mbrea-c/inkgrain)

## Document viewports

For a dedicated page area, pass a session as `viewport` to `ui.typeset_markdown`.
The session owns a raw `body` buffer, a `visible` table and a `result`. Call
`require("fibrous.typeset.buffer").draw(session)` after scrolling or publishing
a result, and `clear(session)` before disposal. Set `session.center = true` to
center narrow pages and `session.pan` to the horizontal offset in cells for
wide pages. Link activation follows these offsets.

The result contains `cols`, `total_rows`, zero-based row `offsets`, row
`heights` and a dense `pages` array of PNG paths. For on-demand rendering,
use `false` for pending paths and provide `result.request(first, last)`.
The inclusive, one-based range covers visible entries. Request neighbouring
pages here if desired. Replace each pending entry with its path and redraw
when ready. Give changed images fresh paths.

`require("fibrous.typeset.settings").open(style, callbacks)` accepts
`callbacks.colors` for the appearance choices and `callbacks.papers` for
page sizes in `style.paper`. Set `callbacks.typography = false` to omit font
and numbering controls for authored pages. A boolean `style.preserve_images`
adds a checkbox in Editor appearance. The `change(style)` callback receives
live Paper updates, cancellation restores the previous style, and `close()`
runs on dismissal.
