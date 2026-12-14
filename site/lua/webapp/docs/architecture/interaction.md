Interaction reads the laid-out tree (`host.tree`) in buffer-cell coordinates.
The cursor normally identifies the control under it. In widget mode, Fibrous
also remembers the selected target so two actions can share a cell.

## hover

The deepest role under the cursor normally takes its hover style. When a child
covers the selected widget, keyboard hover stays on the selection. An hl-only
override paints as overlay extmarks in a dedicated namespace, no relayout. A
structural override (one that changes layout) records hover on the host and
relayouts, baking the style into the canvas. Hover is re-evaluated on
`CursorMoved` and after every flush (rects may have moved).

## activation and tab

Use `<CR>` or `<Space>` to activate a button (`on_press`) or checkbox
(`on_toggle`). A click acts at the pointer. With widget mode off, `<Tab>`
and `<S-Tab>` cycle through roles and text inputs in the focused canvas.
Moving between targets always leaves focus in the current window.

## widget mode

Widget mode is on by default. Press `<leader>w` in Normal mode in a focused
Fibrous window to toggle it for every view in the session, including views
opened later. The shortcut works in the root, containers, prompts and
raw-buffer editors. Ordinary windows keep their bindings. An existing buffer-local
mapping for the same chord takes precedence. With Space as leader, Space
alone activates after the mapping timeout and Space followed by `w` toggles.

Use `:FibrousToggleWidgetMode` for the same action from a command or a dotfile
mapping. Set `vim.g.fibrous_widget_mode_key` to another chord to customize
the local binding, or to `false` to use just the command.

A green `WIDGET` label marks the focused canvas, even when it has no controls.
It sits at the right of the nearest available top border. A scrolling list
inside a bordered popup uses the popup's frame. If every enclosing frame is
borderless or already has a title, the label uses the canvas's upper-right
corner. A floating outline shows the extent of the selected widget. It shrinks
to side marks or corners where a full frame would cover nearby text. It can
trace existing box-drawing lines and uses the background of each surface it
crosses. Edges stop at the screen boundary. For example, a control in the
first row can show its sides and bottom edge. A full-width widget can show
the horizontal strokes above and below it. Focusing a child canvas moves
the outline to its selection. Leaving Fibrous clears it. Customize the label
and outline together with the `FibrousWidgetMode` highlight group.
For statuslines, `vim.w[winid].fibrous_widget_mode` is `true` on the
navigating window and `nil` elsewhere.

Set `widget_mode_target = true` on a component's rendered node to give a
message or heading a cursor stop. Set it to `false` to skip that node while
keeping its children and inline links reachable. Omit the prop to use the
usual targets, including buttons, checkboxes and inputs. This prop leaves
mouse and Flash targets unchanged.

`j` and `k` walk the controls in a layout column. `h` and `l` walk a row.
For example, in two side-by-side lists, `j` can scroll to the next entry in
your list even if the other list has a closer control. At the bottom, another
`j` can reach a footer below both lists. If there is no group below, it stays
put. Use `h` or `l` to switch lists. When entering a group with several
controls, navigation favors one aligned with your current line of travel.

### Nested targets

A target's parent is its nearest selectable ancestor. Rows and columns
without a target of their own still guide the direction of travel. They
add no level to the target hierarchy. If a column contains two buttons,
`l` from its left can go straight to a button. Give the column
`widget_mode_target = true` and the same move selects the column.

All four directions try siblings first. If none lies in that direction,
Fibrous tries the parent's siblings and continues outward as needed.
A move stops at the first eligible level. It never descends automatically.

- `]` selects the last visited child. It chooses the first child in
  document order if there is no previous child or it has disappeared.
- `[` selects the parent. Both keys accept counts and stay put at a
  boundary. They change selection without activating a control or
  transferring window focus.
- `<Tab>` and `<S-Tab>` cycle through every target in document order,
  including targets with identical bounds. A wrapped link counts once.

For example, imagine a grid of selectable cards. Each card contains
Edit and Delete buttons in a row. On the first card, `]` selects Edit
and `l` moves to Delete. Another `l` moves to the card on the right.
From Delete, `j` selects the card below. Return to the first card and
press `]` to select Delete again.

### Scrolling and activation

A move scrolls just enough to reveal the selected edge. For a message
taller than the viewport, `j` shows the bottom and `k` shows the top.
On a horizontally scrolling canvas, `l` reveals the right edge and `h`
the left. A fully visible widget stays put.

The cursor lands at the top left of the control's visible content, skipping
button borders and padding. If a child occupies that cell, the parent uses
its first free cell. Even when they share every cell, `<CR>` and `<Space>`
act on the selected target. A wrapped link uses its first visible fragment.
Vertical moves remember your column across wide controls. Horizontal
moves remember your row across tall ones. Counts repeat the move, and the cursor
holds at an edge. Other motions run first. For example, `<C-u>`
scrolls up, then snaps within the new viewport if it contains a control.

By default, navigation in a parent reaches controls visible inside a container.
Set `widget_mode_opaque = true` on `ui.container` to make the container a
single stop. Return focuses it. Once inside, use the normal widget keys to
navigate and activate its children. Escape returns to the container in its
parent. Nested opaque containers each take one Return to enter. Combine
opacity with `widget_mode_target = false` to skip that subtree from the
parent. Mouse clicks and Flash still reach child controls directly.

`<Space>` activates a control in place. `<CR>` runs the view's Return action
and can transfer focus. Inside a focused container, navigation uses its own
scroll position and rendered controls. Editable children keep their usual
editing keys. Normal-mode `<Esc>` returns to the parent. Switching modes or
working in another buffer pauses navigation until focus returns to a Fibrous
canvas in Normal mode.

## cursor anchor

A relayout (a width resize rewraps every line; an insert shifts the tail) would
otherwise leave the cursor on its old absolute row, now holding different content.
The anchor tracks the entry at a *reference row*, the cursor's entry when the
cursor is on-screen, else the top of the viewport, by key or fiber, and after the
flush restores it, holding its screen row so the view does not jump. A focused
surface also moves the cursor onto its entry; an unfocused one holds only the
view, leaving the cursor to the app's own logic.

## selection guard

Canvas lines fill the window width, and Visual-mode `$` puts the cursor on the
trailing newline, one cell past the last char, off-screen for a full-width line,
which forces a one-cell right scroll that a leftcol pin cannot win. So fibrous
sets `selection=old` (the cursor cannot go past end-of-line) while Visual mode is
active in a canvas buffer. Because `selection` is a *global* option, it is
maintained as an invariant by an idempotent reconciler keyed on the mode *and* the
current buffer, reconciled on both mode and focus / buffer transitions, so it can
never leak into the user's other buffers.
