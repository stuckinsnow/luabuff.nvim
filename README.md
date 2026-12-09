# luabuff.nvim

A plugin which must be used in conjunction with lualine. This displays buffers with visual separators, and allows pinning support, diagnostic indicators, git status, and smart scrolling.

https://github.com/user-attachments/assets/bd047d73-7b07-42e1-8728-9e5ac07d4235

## ✨ Features

- **Buffer Pinning**: Pin frequently used buffers to keep them at the front
- **Buffer Highlighting**: Toggle a purple highlight on any buffer without changing its position
- **Visual Separators**: Beautiful separators with dynamic highlighting
- **Diagnostic Integration**: Shows buffer diagnostics with color coding
- **Git Status**: Displays git changes (works with gitsigns.nvim)
- **Smart Scrolling**: Shows limited buffers with scroll indicators
- **Clickable Buffers**: Click to switch between buffers
- **Position-based Navigation**: Navigate buffers by visual position
- **Buffer Management**: Delete buffers to left/right with keymaps
- **Modified Indicators**: Visual indication of unsaved changes

## 📦 Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  name = "luabuff",
  dir = vim.fn.stdpath("config") .. "/lua/luabuff",
  lazy = false,
  priority = 1000,
  opts = {
      max_visible_buffers = 6,
      active_separators = "",
      inactive_separators = "╲",
      pin_icon = "📌",
      modified_icon = "●",
  }
}
```

## 🔧 Configuration

### Default Configuration

```lua
require("luabuff").setup({
  max_visible_buffers = 6,        -- Maximum number of buffers to show at once
  active_separators = "",       -- Separator for active buffer (powerline style)
  inactive_separators = "╲",      -- Separator for inactive buffers
  pinned_key = "LuaBuffPinnedBuffers", -- vim.g key for storing pinned buffers
  highlighted_key = "LuaBuffHighlightedBuffers", -- vim.g key for storing highlighted buffers
  pin_icon = "📌",                -- Icon shown for pinned buffers
  modified_icon = "●",            -- Icon shown for modified buffers
  show_error_count = false,       -- Show error count in buffer tabs
  show_warn_count = false,        -- Show warning count in buffer tabs
  error_icon = "",               -- Icon shown before error count
  warn_icon = "",                -- Icon shown before warning count
  updatetime = 1000,              -- Update frequency in milliseconds
  sort_by = "id",                 -- Sort order: "id" (buffer number) or "modified" (file modification time)
  sort_direction = "asc",         -- Sort direction: "asc" or "desc"
})
```

### Configuration Options

| Option                | Type    | Default                       | Description                                  |
| --------------------- | ------- | ----------------------------- | -------------------------------------------- |
| `max_visible_buffers` | number  | `6`                           | Maximum buffers shown before scrolling       |
| `active_separators`   | string  | `""`                          | Separator character(s) for active buffer     |
| `inactive_separators` | string  | `"╲"`                         | Separator character(s) for inactive buffers  |
| `pinned_key`          | string  | `"LuaBuffPinnedBuffers"`      | Key for storing pinned buffer state          |
| `highlighted_key`     | string  | `"LuaBuffHighlightedBuffers"` | Key for storing highlighted buffer state     |
| `pin_icon`            | string  | `"📌"`                        | Icon displayed next to pinned buffers        |
| `modified_icon`       | string  | `"●"`                         | Icon displayed next to modified buffers      |
| `show_error_count`    | boolean | `false`                       | Show diagnostic error count in buffer tabs   |
| `show_warn_count`     | boolean | `false`                       | Show diagnostic warning count in buffer tabs |
| `error_icon`          | string  | `""`                         | Icon displayed before error count            |
| `warn_icon`           | string  | `""`                         | Icon displayed before warning count          |
| `updatetime`          | number  | `1000`                        | Cache refresh interval in milliseconds       |
| `sort_by`             | string  | `"id"`                        | Sort order: `"id"` or `"modified"`           |
| `sort_direction`      | string  | `"asc"`                       | Sort direction: `"asc"` or `"desc"`          |

## 🎨 Lualine Integration

Add luabuff to your lualine configuration:

### Basic Setup

```lua
require('lualine').setup({
  sections = {
    lualine_a = {'mode'},
    lualine_b = {'branch', 'diff', 'diagnostics'},
    lualine_c = {
      {
        function()
          return require('luabuff').get_buffers()
        end,
      }
    },
    lualine_x = {'encoding', 'fileformat', 'filetype'},
    lualine_y = {'progress'},
    lualine_z = {'location'}
  },
})
```

### Error Component

`luabuff` also provides a standalone lualine component that lists buffers with errors and their first error line (`<bufnr>:<line>` or `<bufnr>:<line>+`). Because it is a separate component, you can place it in any lualine section:

```lua
local error_component = require('luabuff').error_component()

require('lualine').setup({
  tabline = {
    lualine_b = { require('luabuff').get_buffers },
    lualine_c = {
      {
        error_component,
        colored = true,
        color = 'lualine_error',
        update_in_insert = false,
        always_visible = false,
      },
    },
  },
})
```

## ⌨️ Default Keymaps

The plugin automatically sets up the following keymaps:

| Keymap             | Action           | Description                             |
| ------------------ | ---------------- | --------------------------------------- |
| `<M-s>`            | Previous buffer  | Navigate to previous buffer by position |
| `<M-f>`            | Next buffer      | Navigate to next buffer by position     |
| `<A-1>` to `<A-6>` | Go to buffer 1-6 | Jump directly to buffer at position     |
| `<leader>bp`       | Toggle pin       | Pin/unpin current buffer                |
| `<leader>bh`       | Toggle highlight | Highlight/unhighlight current buffer    |
| `<leader>bl`       | Delete left      | Delete all buffers to the left          |
| `<leader>br`       | Delete right     | Delete all buffers to the right         |

### Custom Keymaps

You can disable automatic keymaps and set your own:

```lua
-- Access functions directly
vim.keymap.set('n', '<your-key>', function()
  require('luabuff').goto_next_buffer()
end, { desc = 'Next buffer' })

vim.keymap.set('n', '<your-key>', function()
  require('luabuff').toggle_pin_current()
end, { desc = 'Toggle pin buffer' })

-- Move buffer order (reorder buffers in the bufferline)
vim.keymap.set('n', '<C-h>', function()
  require('luabuff').move_buffer(-1)
end, { desc = 'Move buffer left' })

vim.keymap.set('n', '<C-l>', function()
  require('luabuff').move_buffer(1)
end, { desc = 'Move buffer right' })

-- Sort buffers
vim.keymap.set('n', '<leader>bs', '<cmd>LuaBuffSortBy id asc<CR>', { desc = 'Sort buffers by ID' })
vim.keymap.set('n', '<leader>bm', '<cmd>LuaBuffSortBy modified asc<CR>', { desc = 'Sort buffers by modified' })
vim.keymap.set('n', '<leader>bg', '<cmd>LuaBuffSortByGitDate<CR>', { desc = 'Sort buffers by git date' })
```

## 🎯 Functions

### Public API

| Function                            | Description                                                      |
| ----------------------------------- | ---------------------------------------------------------------- |
| `get_buffers()`                     | Returns formatted buffer string for lualine                      |
| `error_component()`                 | Returns a lualine component listing buffer errors (`bufnr:line`) |
| `goto_next_buffer()`                | Navigate to next buffer by position                              |
| `goto_previous_buffer()`            | Navigate to previous buffer by position                          |
| `toggle_pin_current()`              | Toggle pin status of current buffer                              |
| `toggle_highlight_current()`        | Toggle highlight status of current buffer without moving it      |
| `is_highlighted(bufnr)`             | Check whether a buffer is highlighted                            |
| `move_buffer(direction)`            | Move current buffer left (-1) or right (1)                       |
| `get_buffer_by_position(pos)`       | Get buffer number at specific position                           |
| `switch_to_buffer_by_position(pos)` | Switch to buffer at position (used for clicks)                   |

## 🎨 Highlight Groups

luabuff uses the following highlight groups that you can customize:

### Buffer States

- `lualine_buffer_normal` - Active buffer
- `lualine_buffer_inactive` - Inactive buffer
- `LualineBufferVisible` - Buffer visible in a window
- `LualineBufferPinned` - Pinned buffer
- `LualineBufferActivePinned` - Active pinned buffer
- `LualineBufferHighlighted` - Highlighted buffer (defaults to monomuted purple text on standard bg)
- `LualineBufferActiveHighlighted` - Active highlighted buffer (defaults to dark text on monomuted purple bg)

### Diagnostics

- `LualineBufferError` / `LualineBufferActiveError`
- `LualineBufferWarn` / `LualineBufferActiveWarn`
- `LualineBufferInfo` / `LualineBufferActiveInfo`
- `LualineBufferHint` / `LualineBufferActiveHint`

### Git Status

- `LualineBufferGitAdded` / `LualineBufferActiveGitAdded`
- `LualineBufferGitChanged` / `LualineBufferActiveGitChanged`
- `LualineBufferGitDeleted` / `LualineBufferActiveGitDeleted`

### UI Elements

- `LualineBufferSeparator` - Inactive buffer separators
- `LualineBufferScrollIndicator` - Scroll indicators

## 🔧 Advanced Usage

### Buffer Filtering

The plugin automatically filters buffers to show only listed and valid buffers. Pinned buffers always appear first in the order.

## 🙏 Credits

Inspired by [akinsho/bufferline.nvim](https://github.com/akinsho/bufferline.nvim) - Thanks for the excellent buffer management concepts and design patterns that helped shape this plugin.
