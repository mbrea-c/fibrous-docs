-- Reference data for every builtin component. One entry per builtin, each with
-- a summary, a props table ({ name, type, desc } rows) and a live playground
-- `example` in the exact shape webapp.playground consumes (unique `name` per
-- entry so the playground registry + its <C-CR> keymaps never collide with the
-- Home page examples). components_page renders these as master/detail docs.
--
-- LAYOUT_PROPS below are the flex props every node accepts; each entry lists
-- only the props unique to it, then references the shared layout/style tables.
--
-- `group` sorts the entry in the side-nav: "primitive" (a host leaf the
-- reconciler/layout/flush machinery operate on directly) or "builtin" (an
-- ordinary function component that desugars to primitives by remapping props).
-- `stateful = true` flags a builtin that owns hook state / effects (animation)
-- rather than being a pure prop remap — surfaced as a callout on its doc.

-- The flex/layout props every node accepts (col, row, and every leaf).
local LAYOUT_PROPS = {
	{ "width/height", "integer", "fixed size on an axis (columns/rows)" },
	{ "min_width/max_width", "integer", "clamp the width (responsive shrink/grow)" },
	{ "min_height/max_height", "integer", "clamp the height" },
	{ "grow", "number", "weight for sharing leftover main-axis space (flex-grow; 0 = don't grow)" },
	{ "overflow", "string", "col/row: visible (default) | hidden; hidden clips descendants to the content box, including interaction" },
	{ "gap", "integer", "space between children (containers only: col/row/container)" },
	{ "align", "string", "cross-axis alignment of children: stretch (default) | start | center | end" },
	{ "justify", "string", "main-axis distribution: start (default) | center | end | space-between" },
	{ "align_self", "string", "override the parent's `align` for this node alone" },
}

-- The style vocabulary (props.style), shared by every node. The key set is
-- CLOSED — an unknown style key errors (as do the removed flat props hl/bg/etc.
-- at the node top level: styling all lives under props.style).
local STYLE_PROPS = {
	{ "text_hl", "string", "foreground highlight group for the text" },
	{ "hl", "string", "background fill of the whole (border-box) node rect" },
	{ "border_hl", "string", "recolour the border only (wins over a border spec's own hl; stays on the fast path)" },
	{ "border", "bool|string|table", "true|\"rounded\"|\"double\"|\"single\", or a table: { \"rounded\", per-side left/top/…, hl, title }" },
	{ "  border.title", "string|table", "embedded border label: a string, or { text, align = left|center|right, pos = top|bottom, hl }" },
	{ "padding", "table", "inner spacing: { x = n, y = n } or per-side { left, right, top, bottom }" },
	{ "margin", "table", "outer spacing, same shape as padding" },
	{ "_hover", "table", "style keys applied while the cursor hovers the node (merged key-wise)" },
	{ "_focus", "table", "style keys applied while the node (or its subwindow) is focused" },
}

-- The interaction vocabulary: node-level props (not under `style`) that make a
-- node respond to the cursor. Shared reference, surfaced on the API ▸ Interaction
-- tab. Buttons and checkboxes set their roles on the underlying node.
local INTERACTION_PROPS = {
	{ "role", "string", "Enables hover and automatic widget targeting. Button and checkbox roles also support activation." },
	{ "widget_mode_target", "boolean?", "true makes the node a stop and a parent for nested targets. false skips it and keeps its children reachable directly. Omit for automatic targeting." },
	{ "on_press", "fun(x)", "role=\"button\": fired by <CR>/<Space>/click (x = cursor column within the node)" },
	{ "on_toggle", "fun(v)", "role=\"checkbox\": fired with the NEW checked value" },
	{ "on_key", "table", "{ [key] = fun(x) } routes app keys to the selected node or its ancestors. List each key in the mount `keys` option. No role is required." },
}

return {
	{
		id = "col",
		name = "col",
		group = "primitive",
		summary = "A vertical flex container: stacks its children top-to-bottom. The layout "
			.. "primitive everything nests in — gap spaces the children, align positions them "
			.. "across the axis, justify distributes them along it, grow shares leftover space.",
		props = {
			{ "children", "node[]", "the stacked child nodes" },
			{ "content_visibility", "string", "experimental auto for the root of a scroll target; see API > Styling for the visibility model and sequences contract" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_col",
			title = "col",
			intro = "A column with a gap, a border, and a child that grows to fill.",
			details = "col is the vertical axis of the flex model; row is the horizontal one. "
				.. "Both take gap/align/justify/grow — this is the same box model the Home page's "
				.. "\"CSS-like box model\" example demonstrates.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.col,
    props = { gap = 1, style = { border = "rounded", padding = { x = 2, y = 1 } } },
    children = {
      { comp = ui.label, props = { text = "top", style = { text_hl = "Title" } } },
      { comp = ui.label, props = { text = "middle" } },
      { comp = ui.label, props = { text = "bottom", style = { text_hl = "Comment" } } },
    },
  }
end
]==],
		},
	},

	{
		id = "row",
		name = "row",
		group = "primitive",
		summary = "A horizontal flex container: lays its children left-to-right. Same props as "
			.. "col, different axis — use grow to let one child absorb the leftover width.",
		props = {
			{ "children", "node[]", "the child nodes, laid left-to-right" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_row",
			title = "row",
			intro = "Three chips in a row; the middle one grows to push the third to the edge.",
			details = "justify and align control distribution and cross-axis placement; grow on a "
				.. "single child is the quick way to shove siblings apart.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.row,
    props = { gap = 1 },
    children = {
      { comp = ui.label, props = { text = "[left]" } },
      { comp = ui.col, props = { grow = 1 } },
      { comp = ui.label, props = { text = "[right]" } },
    },
  }
end
]==],
		},
	},

	{
		id = "text",
		name = "text",
		group = "primitive",
		summary = "The ONE host leaf every visible component ultimately renders to. Its `text` "
			.. "may be a plain string OR a rich-text span list — bare strings and { \"chunk\", "
			.. "hl = \"Group\" } tables mixed together. label and paragraph are thin wrappers "
			.. "over it (wrap = false / true).",
		props = {
			{ "text", "string|Span[]", "the content; a span list mixes plain strings and { text, hl } chunks" },
			{ "wrap", "boolean|string", "true: word wrap; char: character wrap; false: clip to one line" },
			{ "source", "table", "{ id, text, data?, offset?, map? }; logical byte provenance, see API / Source mapping" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_text",
			title = "text",
			intro = "A single leaf with a mixed span list — each chunk carries its own highlight.",
			details = "Spans are how one line carries multiple colours without splitting into "
				.. "separate nodes. text_hl on the style is the default for un-highlighted chunks.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.text,
    props = {
      wrap = false,
      text = {
        "status: ",
        { "ok", hl = "DiagnosticOk" },
        "  latency: ",
        { "12ms", hl = "Title" },
      },
    },
  }
end
]==],
		},
	},

	{
		id = "label",
		name = "label",
		group = "builtin",
		summary = "A single, non-wrapping line of text (wrap = false over the text leaf). Use it "
			.. "for headings, keys, chips — anything that should stay on one line and clip rather "
			.. "than reflow.",
		props = {
			{ "text", "string|Span[]", "the line content (plain or spans)" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_label",
			title = "label",
			intro = "Labels as a heading and a bordered chip.",
			details = "Same leaf as text with wrap forced off; reach for paragraph when you want "
				.. "the text to reflow to the available width.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.col,
    props = { gap = 1 },
    children = {
      { comp = ui.label, props = { text = "Heading", style = { text_hl = "Title" } } },
      { comp = ui.label, props = { text = " chip ", style = { border = "rounded" } } },
    },
  }
end
]==],
		},
	},

	{
		id = "paragraph",
		name = "paragraph",
		group = "builtin",
		summary = "Wrapping body text (wrap = true over the text leaf). Give it a width (or let a "
			.. "flex parent size it) and it reflows to fit — the workhorse for prose.",
		props = {
			{ "text", "string|Span[]", "the body text (plain or spans)" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_paragraph",
			title = "paragraph",
			intro = "A paragraph clamped to 40 columns so the wrapping is visible.",
			details = "Wrapping happens at the node's content width, so max_width / a flex parent "
				.. "decides where it breaks. This very docs page is built from paragraphs.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.paragraph,
    props = {
      max_width = 40,
      text = "This is a wrapping paragraph. It reflows to the content width of the "
        .. "node, so shrinking the box rewraps the text rather than clipping it.",
    },
  }
end
]==],
		},
	},

	{
		id = "button",
		name = "button",
		group = "builtin",
		summary = "A pressable chip: label text framed by bracket borders from its theme, fired "
			.. "by <CR> or a click on the cursor's hit-map. Shrink-wraps by default (align_self = "
			.. "\"start\"); pass a width or align_self = \"stretch\" for a full-width button.",
		props = {
			{ "label", "string", "the button text" },
			{ "on_press", "fun()", "called on <CR>/click while the cursor is on the button" },
			{ "theme", "string|false", "restyle key, or false for a bare label with no brackets" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_button",
			title = "button",
			intro = "Press it (mouse or <CR>) — on_press bumps the counter beside it.",
			details = "The brackets are a transparent left/right border from theme.styles.button, "
				.. "not part of the label; theme = false drops them. Hover and activation share the "
				.. "same hit-map as every other interactive node.",
			code = [==[
local ui = require("fibrous.inline.components")

return function(ctx)
  local n = ctx.use_state(0)
  return {
    comp = ui.row,
    props = { gap = 2 },
    children = {
      { comp = ui.button, props = { label = "Bump", on_press = function() n.set(n.get() + 1) end } },
      { comp = ui.label, props = { text = "pressed " .. n.get() .. "x" } },
    },
  }
end
]==],
		},
	},

	{
		id = "checkbox",
		name = "checkbox",
		group = "builtin",
		summary = "A toggle row: a mark glyph + label, flipped by <Space>/<CR>/click. The checked "
			.. "and unchecked marks come from the theme and override per instance via the `marks` "
			.. "prop (bare strings or spans).",
		props = {
			{ "label", "string", "text after the mark" },
			{ "checked", "boolean", "current state (controlled — you own it in state)" },
			{ "on_toggle", "fun(checked)", "called with the NEW value on toggle" },
			{ "marks", "table", "glyph overrides: { checked = ..., unchecked = ... }" },
			{ "theme", "string|false", "restyle key, or false to opt out of theme styling" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_checkbox",
			title = "checkbox",
			intro = "A controlled checkbox — its state lives in use_state; on_toggle updates it.",
			details = "checkbox is controlled: it renders whatever `checked` says, and on_toggle "
				.. "hands you the next value to store. The Home page's todo example wires several "
				.. "of these to a list.",
			code = [==[
local ui = require("fibrous.inline.components")

return function(ctx)
  local on = ctx.use_state(false)
  return {
    comp = ui.checkbox,
    props = {
      label = "enable the thing",
      checked = on.get(),
      on_toggle = function(v) on.set(v) end,
    },
  }
end
]==],
		},
	},

	{
		id = "animation",
		name = "animation",
		group = "builtin",
		stateful = true,
		summary = "Time-driven text: give it a duration and a value(progress) function and it runs "
			.. "the timer, diffs the frames and tears the timer down on unmount. progress loops in "
			.. "[0, 1) — elapsed time modulo duration. A frame only writes when the rendered value "
			.. "actually changes, so it costs almost nothing while nothing moves.",
		props = {
			{ "duration", "number", "loop length in seconds (required, > 0)" },
			{ "value", "fun(p)->text", "maps progress in [0,1) to text/spans (required)" },
			{ "fps", "number", "timer rate; default 30" },
			{ "play", "boolean", "false freezes at the current frame" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_animation",
			title = "animation",
			intro = "A progress readout driven purely by value(progress).",
			details = "value receives progress in [0, 1) and returns what to show; the timer, the "
				.. "frame diffing and the cleanup are handled for you. Each commit re-renders only "
				.. "this leaf — the memoized fast path.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.animation,
    props = {
      duration = 4,
      value = function(p)
        local filled = math.floor(p * 20)
        return {
          "[",
          { string.rep("#", filled), hl = "Title" },
          string.rep("-", 20 - filled),
          ("] %3d%%"):format(math.floor(p * 100)),
        }
      end,
    },
  }
end
]==],
		},
	},

	{
		id = "markdown",
		name = "markdown",
		group = "builtin",
		stateful = true,
		summary = "Render markdown source as rich, interactive blocks: headings, paragraphs with "
			.. "inline emphasis/strong/code, links, lists (including GFM task lists), blockquotes, "
			.. "fenced code, thematic breaks, GFM tables, and LaTeX math ($ inline, $$ display, "
			.. "rendered as stacked Unicode, variables italicised via FibrousMathVariable). A pure-Lua "
			.. "parser (no treesitter) feeds a format-neutral "
			.. "document AST, which the shared renderer turns into fibrous vnodes; inline marks map onto "
			.. "the standard @markup.* groups and LINKS become interactive spans (hover, click, and "
			.. "flash-jump, firing on_link). Fenced code is treesitter-highlighted where a parser is "
			.. "available (plain in WASM). Stateful: it caches the parsed AST per source on a ref, so "
			.. "re-renders and resizes never re-parse.",
		props = {
			{ "text", "string", "the markdown source" },
			{ "source", "table", "optional logical document descriptor; tracks original Markdown bytes through reflow" },
			{ "source_entry", "table", "optional whole-entry fallback for generated or unmapped content" },
			{ "on_link", "fun(url)", "called when a link is activated (<CR>/click); defaults to vim.ui.open" },
			{ "live", "boolean", "while true (still streaming) render the raw text plain and defer the parse" },
			{ "highlight", "fun(text, lang)", "override the default treesitter fenced-code highlighter" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_markdown",
			title = "markdown",
			intro = "A markdown document rendered as rich blocks; the link is a real interactive span.",
			details = "The parser is pure Lua (it runs here in WASM, where treesitter cannot), producing "
				.. "a neutral document AST that the renderer lowers to the same primitives every other "
				.. "component uses. Links ride the interactive-span machinery, so they hover, click, and "
				.. "flash-jump like any widget.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  local src = table.concat({
    "# Markdown widget",
    "",
    "Render **markdown** *source* as rich blocks, with `inline code`,",
    "a [clickable link](https://example.com), and lists:",
    "",
    "- a bullet point",
    "- [x] a finished task",
    "- [ ] a pending task",
    "",
    "> Blockquotes, tables and fenced code all render too.",
    "",
    "| lang | speed |",
    "| :--- | ----: |",
    "| lua  | fast  |",
    "",
    "```lua",
    "local x = 41",
    "return x + 1",
    "```",
    "",
    "Inline math $E = mc^2$, fonts $\\mathbf{v} \\cdot \\hat{n}$, and",
    "display math with sized fences that nests:",
    "",
    "$$",
    "x = \\frac{-b \\pm \\sqrt{b^2 - 4ac}}{2a}",
    "$$",
    "",
    "$$",
    "\\left| \\frac{1}{1 + \\frac{1}{1 + \\frac{1}{x}}} \\right|",
    "$$",
  }, "\n")
  return { comp = ui.markdown, props = { text = src } }
end
]==],
		},
	},

	{
		id = "code",
		name = "code",
		group = "builtin",
		stateful = true,
		summary = "A code snippet: treesitter-highlighted source (the detached string parser — no "
			.. "scratch buffer), an optional file-reference header, and a line-number gutter whose "
			.. "numbers MATCH the referenced code (`ref.start_line` seeds it), so a quoted region "
			.. "reads like the file it came from. The header is a real interactive span (hover, "
			.. "click, flash-jump) that jumps to the ref by default — in the previous window, since "
			.. "the click lands with the mount's own window current. The language defaults from "
			.. "ref.path via vim.filetype.match; without a resolvable parser the body degrades to "
			.. "plain @markup.raw (fenced-code rule — plain here in WASM). Stateful: the per-line "
			.. "highlight reshape is memoized per (code, lang) on a ref.",
		props = {
			{ "code", "string", "the source text" },
			{ "lang", "string", "treesitter language; defaults from ref.path, degrades to plain" },
			{ "ref", "{path, start_line?}", "what the snippet quotes: header text, gutter seed, jump target" },
			{ "start_line", "integer", "gutter start without (or overriding) a ref (default 1)" },
			{ "line_numbers", "boolean", "the gutter (default true)" },
			{ "header", "boolean", "the reference row (default: shown when ref is present)" },
			{ "on_open", "fun(ref)", "header activation; defaults to edit + jump in the previous window" },
			{ "max_lines", "integer", "cap rendered lines; a dim \"… N more lines\" marker follows" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_code",
			title = "code",
			intro = "A snippet quoting a file: clickable reference header, gutter numbers matching it.",
			details = "The gutter starts at ref.start_line, so the numbers are the FILE's, not the "
				.. "snippet's. Highlighting uses the treesitter string parser where one exists and "
				.. "degrades to plain text here in WASM — nothing else changes.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  return {
    comp = ui.code,
    props = {
      code = table.concat({
        "local function greet(name)",
        "  -- a warm welcome",
        '  return ("hello, %s!"):format(name)',
        "end",
      }, "\n"),
      lang = "lua",
      ref = { path = "lua/app/greet.lua", start_line = 12 },
    },
  }
end
]==],
		},
	},

	{
		id = "diff",
		name = "diff",
		group = "builtin",
		stateful = true,
		summary = "A unified diff: line-level add/delete rows whose DiffAdd/DiffDelete fills sit "
			.. "UNDER the syntax spans (hlmix composes fg-syntax over bg-diff — no combined groups "
			.. "to define), a dual old│new line-number gutter with a sign column, and unchanged "
			.. "runs folded to `context` lines around the hunks. Feed it either the two sides' "
			.. "CONTENT (`before`/`after` — vim.diff finds the hunks, and each side highlights "
			.. "once as a whole so the parser sees real surrounding code) or an already-formatted "
			.. "`unified` diff text, whose hunk headers carry the absolute numbering. Same "
			.. "clickable reference header as ui.code; `start_line` shifts both sides' numbers so "
			.. "a region diff matches its file. Stateful: rows + per-line highlights are memoized "
			.. "on a ref.",
		props = {
			{ "before/after", "string", "the two sides' content; vim.diff finds the hunks" },
			{ "unified", "string", "an already-formatted unified diff (alternative to before/after)" },
			{ "lang", "string", "treesitter language; defaults from ref.path, degrades to plain" },
			{ "ref", "{path, start_line?}", "the diffed file: header text, numbering seed, jump target" },
			{ "start_line", "integer", "shift both sides' numbers (leave unset with `unified`)" },
			{ "context", "integer", "unchanged lines kept around each hunk (default 3); the rest folds to ⋯" },
			{ "line_numbers", "boolean", "the dual gutter (default true; false keeps the sign column)" },
			{ "header", "boolean", "the reference row (default: shown when ref is present)" },
			{ "on_open", "fun(ref)", "header activation; defaults to edit + jump in the previous window" },
			{ "max_lines", "integer", "cap rendered rows; a dim \"… diff truncated\" marker follows" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_diff",
			title = "diff",
			intro = "A before/after pair as a unified diff: dual gutter, sign column, folded context.",
			details = "The changed rows are painted with the Diff* background fills; where a "
				.. "treesitter parser exists the syntax colours compose over them (plain here in "
				.. "WASM). Context beyond three lines folds to a ⋯ row.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  local before = table.concat({
    "local M = {}",
    "",
    "function M.greet(name)",
    "  return 'hello ' .. name",
    "end",
    "",
    "function M.part(name)",
    "  return 'bye ' .. name",
    "end",
    "",
    "return M",
  }, "\n")
  local after = before
    :gsub("'hello ' %.%. name", '("hello, %%s!"):format(name)')
    :gsub("'bye ' %.%. name", '("bye, %%s."):format(name)')
  return {
    comp = ui.diff,
    props = {
      before = before,
      after = after,
      lang = "lua",
      ref = { path = "lua/app/greet.lua", start_line = 1 },
      context = 1,
    },
  }
end
]==],
		},
	},

	{
		id = "typeset_markdown",
		name = "typeset_markdown",
		group = "builtin",
		stateful = true,
		summary = "Typeset a Markdown document at the width of its scrolling canvas. The parent owns scrolling across entry boundaries.",
		props = {
			{ "text", "string", "Markdown source" },
			{ "base_dir", "string", "directory for relative document assets and links" },
			{ "remote_images", "boolean", "fetch HTTP and HTTPS images on the Neovim host (default false)" },
			{ "on_link", "fun(url)?", "handle the original Markdown destination on click or Enter" },
			{ "highlights", "table[]?", "Markdown ranges with zero-based start_byte and exclusive end_byte" },
			{ "highlight_hl", "string?", "highlight group for marked passages (default Search)" },
			{ "source", "table?", "source descriptor for locating marked passages" },
			{ "preview", "handle", "optional view-owned status and revision handle" },
			{ "seed", "string", "stable paper texture identity" },
			{ "paper / style", "options", "Dynamic, A4, A5 or Letter, fonts and appearance" },
			{ "fallback", "element", "formatted content during rendering or after an error" },
		},
		example = {
			name = "ref_typeset", title = "Typeset Markdown",
			intro = "Native Neovim can typeset this message with Pandoc and Typst.",
			details = "The browser playground displays the formatted fallback.",
			code = [==[
local ui = require("fibrous.inline.components")
return function()
  return { comp = ui.typeset_markdown, props = { text = "**Hello** from Fibrous" } }
end
]==],
		},
	},

	{
		id = "image",
		name = "image",
		group = "builtin",
		stateful = true,
		summary = "Inline images via kitty Unicode placeholders: the PNG is transmitted to the "
			.. "terminal once and each grid cell is ordinary buffer text (U+10EEEE plus row/column "
			.. "diacritics, the image id encoded in the cell's foreground color), so images scroll, "
			.. "clip and layer exactly like characters — in buffers, floats, and under tmux "
			.. "(with `allow-passthrough on`). Works on kitty and ghostty — and in this site's "
			.. "in-browser Neovim, whose canvas renderer speaks the same protocol; anywhere else it degrades "
			.. "to the `alt` text. Stateful: retain on mount / release on unmount, refcounted, so the "
			.. "same content shown N times transmits once. Ids are content-derived, stable across "
			.. "remounts. With the cursor on an image, `yy` copies the PNG to the system clipboard: "
			.. "the kitty clipboard protocol (OSC 5522, works over ssh+tmux; the first copy doubles "
			.. "as a capability probe) or wl-copy/xclip/osascript elsewhere — "
			.. "`require(\"fibrous.image\").config.clipboard` forces a backend. Provider detection "
			.. "also confirms itself against the terminal (graphics + identity query bracketed by "
			.. "DA1), promoting or demoting the env-based answer; "
			.. "attaching a terminal UI automatically repeats the check and replays retained images.",
		props = {
			{ "b64", "string", "base64 PNG content (ipynb-style embedded newlines tolerated)" },
			{ "data", "string", "raw PNG bytes (alternative to b64)" },
			{ "cols/rows", "integer", "explicit size in cells; give one and the other derives from the aspect ratio" },
			{ "max_cols/max_rows", "integer", "cap the natural size (pixel dims / cell size), aspect-preserving" },
			{ "alt", "string", "text shown when the terminal cannot display images or the content is not a PNG" },
			{ "regions", "list?", "interactive image rectangles with zero-based x, y, cell dimensions w, h, id, role and on_click" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_image",
			title = "image",
			intro = "An inline image with an alt fallback. This browser renders it through the kitty "
				.. "placeholder protocol, same as a real kitty/ghostty terminal would; on a terminal "
				.. "without image support the alt text stands in.",
			details = "The provider auto-detects (TERM/tmux passthrough/termguicolors, then confirmed "
				.. "by querying the terminal itself); `require(\"fibrous.image\").config` can force it. "
				.. "Sizing: explicit cols/rows win, "
				.. "otherwise the PNG's pixel size divided by the terminal cell size, capped by "
				.. "max_cols/max_rows with the aspect ratio preserved.",
			code = [==[
local ui = require("fibrous.inline.components")

-- a real 120x80 PNG (a gradient); embedded newlines are fine, exactly as
-- ipynb stores base64
local png = [[
iVBORw0KGgoAAAANSUhEUgAAAHgAAABQEAIAAAANafqdAAAAIGNIUk0AAHomAACAhAAA+gAAAIDo
AAB1MAAA6mAAADqYAAAXcJy6UTwAAAAGYktHRP///////wlY99wAAAAHdElNRQfqBxEVMjmJFsNM
AAAAJXRFWHRkYXRlOmNyZWF0ZQAyMDI2LTA3LTE3VDIxOjUwOjU3KzAwOjAwjuQFjwAAACV0RVh0
ZGF0ZTptb2RpZnkAMjAyNi0wNy0xN1QyMTo1MDo1NyswMDowMP+5vTMAAAAodEVYdGRhdGU6dGlt
ZXN0YW1wADIwMjYtMDctMTdUMjE6NTA6NTcrMDA6MDCorJzsAAABbElEQVR42u3d0Q3CMAxFUQeY
BCZJJ+t+6U4wAx+prKdzRkCWdV2KGFVV51kQ4fW4an4/PghCBvq5DDRJA33V/L59EMQM9JhlQxPT
0JKDuOQw0Gho6NnQhw1NzkBraKKOQg2NoxDaJseY5SjEhgYDDZuPQk85yNrQw0ATlhyOQjQ0dBzo
VV4fJego1NBoaGicHDY0jkLoOdDehybpKJQcpCWHt+3Q0NByoJfn0NjQ0PQoNNDEbWhHIRoaNDTs
H2ivj5JzFC4NTdSG1tBoaGg60F5OwoaGrkfhNQ5HIVEb2mM7NDRoaNg+0J5Dk3QU+qYQyQEGGm4Y
6OW/vklqaL9YQXKAgYZ7GtpAY0ODoxC2J4cNTVRyjMNzaDQ0SA5wFMJfDW1DIznAUQh3JIc/DSLr
KLSh0dCgoWF/QxtospLDUYijEJo2tLftCEoODU3Whj4MNFHJ4SjEUQgaGu5IDgONhoaWyeE5NFFH
oYYmxw9ziaSWkA3WJwAAAABJRU5ErkJggg==
]]

return function()
  return {
    comp = ui.col,
    props = { gap = 1 },
    children = {
      { comp = ui.label, props = { text = "A notebook figure, inline:" } },
      {
        comp = ui.image,
        props = {
          b64 = png,
          max_cols = 40,
          max_rows = 12,
          alt = "<a 120x80 gradient> (no image support here)",
        },
      },
    },
  }
end
]==],
		},
	},

	{
		id = "text_input",
		name = "text_input",
		group = "primitive",
		summary = "An editable single-line (or multi-line) field: a real Neovim buffer spliced "
			.. "into the layout as a float. The cursor glides over it until you enter it (<CR>/i/"
			.. "click); then it edits like any buffer. Edits report through on_change; NORMAL-mode "
			.. "<CR> submits (insert-mode <CR> is a newline, so it composes multi-line).",
		props = {
			{ "value", "string", "initial seed text (the buffer is the source of truth after)" },
			{ "singleline", "boolean", "pin to one line: insert-mode <CR> submits too, pasted newlines flatten to spaces" },
			{ "on_change", "fun(value)", "fired on every edit (TextChanged/TextChangedI)" },
			{ "on_submit", "fun(value)", "fired on NORMAL-mode <CR>; insert <CR> is a plain newline (unless singleline)" },
			{ "clear_on_submit", "boolean", "empty the field after on_submit" },
			{ "on_focus", "fun(value)", "fired when the float gains the cursor" },
			{ "on_blur", "fun(value)", "fired when the float loses the cursor" },
			{ "on_create", "fun(bufnr)", "creation-time escape hatch: wire buffer-local maps/options onto the input's buffer" },
			{ "render", "string", "\"focus\" (default) | \"always\" — float visibility policy" },
			{ "insert_on_click", "boolean", "click enters insert mode (vs. normal-mode focus)" },
			{ "capture_cursor", "boolean", "hold the cursor: edge h/j/k/l and <C-d>/<C-u> stay native; <Esc> exits" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_text_input",
			title = "text_input",
			intro = "Type into it, press <Esc> for normal mode, then <CR> — on_submit echoes the value above and clears.",
			details = "Move the cursor into the field to focus it (its border brightens), edit "
				.. "like any buffer, leave by stepping out at an edge or <Esc>. NORMAL-mode <CR> "
				.. "submits; insert-mode <CR> is a plain newline. It is a genuine editable buffer, "
				.. "so all of vim works inside it.",
			code = [==[
local ui = require("fibrous.inline.components")

return function(ctx)
  local last = ctx.use_state("(nothing yet)")
  return {
    comp = ui.col,
    props = { gap = 1 },
    children = {
      { comp = ui.label, props = { text = "submitted: " .. last.get() } },
      {
        comp = ui.text_input,
        props = {
          style = { border = true },
          clear_on_submit = true,
          on_submit = function(v) last.set(v) end,
        },
      },
    },
  }
end
]==],
		},
	},

	{
		id = "raw_buffer",
		name = "raw_buffer",
		group = "primitive",
		summary = "Embed an EXISTING, caller-owned buffer as a widget (an editor, a terminal, a "
			.. "preview). Unlike text_input, fibrous does not own the buffer — you create and free "
			.. "it. render = \"focus\" transcribes the buffer's highlights onto the page and only "
			.. "floats a live editor when entered; render = \"always\" keeps the float on top.",
		props = {
			{ "bufnr", "integer", "the buffer to embed (you own its lifecycle)" },
			{ "height", "integer", "viewport height in rows" },
			{ "render", "string", "\"focus\" (default) | \"always\" — see the Home focus-policies example" },
			{ "wrap", "boolean", "wrap long lines in the mirror; default true" },
			{ "insert_on_click", "boolean", "click enters insert mode" },
			{ "capture_cursor", "boolean", "hold the cursor: edge h/j/k/l and <C-d>/<C-u> stay native; <Esc> exits" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_raw_buffer",
			title = "raw_buffer",
			intro = "A real lua scratch buffer embedded as a widget — glide over it, <CR> to edit.",
			details = "The buffer is created in a ref and freed in the effect cleanup — raw_buffer "
				.. "never owns it. This is the machinery behind the Home page's live code editors.",
			code = [==[
local ui = require("fibrous.inline.components")

return function(ctx)
  local buf = ctx.use_ref(nil)
  if not buf.current then
    buf.current = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf.current, 0, -1, false, {
      "-- a real, editable buffer",
      "local x = 41",
      "return x + 1",
    })
    vim.bo[buf.current].syntax = "lua"
  end
  ctx.use_effect(function()
    local b = buf.current
    return function() pcall(vim.api.nvim_buf_delete, b, { force = true }) end
  end, {})
  return {
    comp = ui.raw_buffer,
    props = { bufnr = buf.current, height = 5, style = { border = true } },
  }
end
]==],
		},
	},

	{
		id = "container",
		name = "container",
		group = "primitive",
		summary = "A container boundary: its children render into the container's OWN buffer, "
			.. "shown in a float over the boundary box — one fiber tree, N buffers. With a height "
			.. "(or grow) it is a viewport: mode = \"scroll\" (default) lets the content grow and "
			.. "the float scroll natively; mode = \"fixed\" lays out at exactly the viewport height. "
			.. "Without either it auto-sizes to its content.",
		props = {
			{ "children", "node[]", "laid out as a col (gap/align/justify apply)" },
			{ "height", "integer", "viewport height — makes it a scrolling region" },
			{ "mode", "string", "\"scroll\" (default) native scroll | \"fixed\" clip to height" },
			{ "scroll_x", "boolean", "false pins horizontal scroll (leftcol 0) — e.g. a vertical-only transcript" },
			{ "scroll_y", "boolean", "false pins vertical scroll (topline 1)" },
			{ "widget_mode_opaque", "boolean", "true makes the container one stop in its parent. Return enters it. Defaults to false so visible children are reachable from the parent." },
			{ "keys", "string[]", "normal-mode keys routed to descendants' on_key handlers" },
			{ "anchor", "boolean", "keep your place across relayout (cursor when focused, view when not); default true (false opts out)" },
		},
		layout = true,
		style = true,
		example = {
			name = "ref_container",
			title = "container",
			intro = "A fixed-height scroll viewport over a tall list — scroll it with j/k once inside.",
			details = "The children live in the container's own buffer; a height turns it into a "
				.. "natively-scrolling viewport, so long content stays boxed instead of stretching "
				.. "the page. This is how panels keep a transcript scrollable.",
			code = [==[
local ui = require("fibrous.inline.components")

return function()
  local rows = {}
  for i = 1, 30 do
    rows[i] = { comp = ui.label, props = { text = ("line %02d"):format(i) } }
  end
  return {
    comp = ui.container,
    props = { height = 6, mode = "scroll", style = { border = true } },
    children = rows,
  }
end
]==],
		},
	},

	{
		id = "popup",
		name = "popup",
		group = "primitive",
		summary = "A zero-footprint overlay: children render into the popup's own buffer, shown "
			.. "in a float AT the node's anchor point (directly below the preceding sibling, same "
			.. "left edge) — occupying NO cells in the parent layout. The float escapes the mount's "
			.. "box: it clips against the editor, flips above the anchor when there is no room "
			.. "below, sits above any nesting depth, and is never focusable. Drive it through state "
			.. "from the widget that keeps focus (the dropdown is its first consumer). Style props "
			.. "apply to the popup's INNER tree, so borders and backgrounds paint inside the float.",
		props = {
			{ "children", "node[]", "laid out as a col at their natural width (gap/align/justify apply)" },
			{ "min_width", "integer", "floor the overlay's natural width (e.g. to its anchoring field)" },
			{ "max_width", "integer", "cap the overlay's natural width" },
			{ "max_height", "integer", "cap the inner layout's height" },
			{ "flip_offset", "integer", "rows cleared above the anchor when flipping (the anchoring widget's height); default 1" },
		},
		style = true,
		example = {
			name = "ref_popup",
			title = "popup",
			intro = "Toggle the overlay — the row under the button never moves: the popup reserves no space.",
			details = "The popup renders when the component includes it and vanishes when it "
				.. "doesn't — visibility IS conditional rendering, no open prop. Its float overlays "
				.. "whatever is below the anchor, escaping the mount's own box if it has to.",
			code = [==[
local ui = require("fibrous.inline.components")

return function(ctx)
  local open = ctx.use_state(false)
  local children = {
    {
      comp = ui.button,
      props = {
        label = open.get() and "hide overlay" or "show overlay",
        on_press = function() open.set(not open.get()) end,
      },
    },
  }
  if open.get() then
    children[#children + 1] = {
      comp = ui.popup,
      props = { min_width = 24 },
      children = {
        { comp = ui.label, props = { text = " an overlay float", width = 24, style = { hl = "FibrousPopup" } } },
        { comp = ui.label, props = { text = " zero rows reserved", width = 24, style = { hl = "FibrousPopup" } } },
      },
    }
  end
  children[#children + 1] =
    { comp = ui.label, props = { text = "this row sits directly under the button" } }
  return { comp = ui.col, props = {}, children = children }
end
]==],
		},
	},

	{
		id = "dropdown",
		name = "dropdown",
		group = "builtin",
		summary = "A select field: a singleline text_input plus a popup listing the filtered "
			.. "options. Focus opens the popup (any mode) showing every option with the selection "
			.. "on the current value; typing fuzzy-filters and resets the selection to the best "
			.. "match; <C-n>/<C-p> move it (wrapping), <CR>/<C-y> commit it into the field, <C-e> "
			.. "closes the popup keeping the typed text. Unfocus commits the selection; typed text "
			.. "matching no option survives only with free_text = true (default is strict: it "
			.. "reverts to the last committed value).",
		props = {
			{ "options", "string[]", "the selectable values" },
			{ "value", "string", "initial value (also the revert target until a commit)" },
			{ "width", "integer", "field width in cells; default 20 (the popup is at least this wide)" },
			{ "max_height", "integer", "popup rows shown at once, windowed around the selection; default 8" },
			{ "free_text", "boolean", "let typed text matching no option survive unfocus; default false (strict)" },
			{ "filter", "fun(options, text): string[]", "replace the fuzzy filter (prefix, custom ranking, ...)" },
			{ "on_select", "fun(value)", "fired on every committed CHANGE (reverts and re-commits stay silent)" },
			{ "on_change", "fun(text)", "mirrors the raw typed text" },
			{ "flip_offset", "integer", "passed to the popup; default 1 (the field's own height)" },
		},
		style = true,
		example = {
			name = "ref_dropdown",
			title = "dropdown",
			intro = "Focus the field (<CR> or i on it) — the options overlay opens; type to filter, <C-n>/<C-p> + <CR> to pick.",
			details = "Strict by default: unfocusing with text that names no option reverts the "
				.. "field. The popup is a ui.popup overlay, so it drops over whatever is below "
				.. "the field without reserving rows in the page.",
			code = [==[
local ui = require("fibrous.inline.components")

return function(ctx)
  local picked = ctx.use_state("(none)")
  return {
    comp = ui.col,
    props = { gap = 1 },
    children = {
      { comp = ui.label, props = { text = "picked: " .. picked.get() } },
      {
        comp = ui.dropdown,
        props = {
          options = { "apple", "apricot", "banana", "cherry", "grape", "mango" },
          value = "",
          width = 22,
          on_select = function(v) picked.set(v) end,
        },
      },
    },
  }
end
]==],
		},
	},

	LAYOUT_PROPS = LAYOUT_PROPS,
	STYLE_PROPS = STYLE_PROPS,
	INTERACTION_PROPS = INTERACTION_PROPS,
}
