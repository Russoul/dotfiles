-- neo-tree: a sidebar tree for project overview, and where file operations happen.
-- Directory buffers (`nvim .`, `:e dir`, `-`) are Neovim's read-only dir.lua (lua/dir-setup.lua).
--
-- Keys inside the tree (? lists them all):
--   <CR>  open / expand            <BS>  go up a directory      .   make this the root
--   s     open in vsplit           S     open in split          t   open in new tab
--   a     add file (end with / for a dir)    r rename    m move    c copy    p paste
--   d     move to the macOS Trash (as oil did)   u undo it   U restore from trash
--   H     toggle hidden files      /     fuzzy-filter the tree  P   toggle preview
--   <     previous source          >     next source (filesystem, buffers, git status, symbols)
--   I     file details (moved from `i`, which stays your "up")
--   <C-b> or q   close the sidebar

require('neo-tree').setup({
  -- document_symbols: the current buffer's outline, from its language server
  -- (for .nspec, sections and rules; `:Neotree document_symbols`).
  sources = { 'filesystem', 'buffers', 'git_status', 'document_symbols' },
  -- Close Neovim's last window cleanly instead of leaving only the tree open.
  close_if_last_window = true,
  window = {
    mappings = {
      -- `i` is "up" in your movement layout; neo-tree uses it for file details by default.
      ['i'] = 'none',
      ['I'] = 'show_file_details',
      -- `e` toggles auto_expand_width per pane, which then pins the pane at its
      -- longest line and undoes every drag narrower than that.
      ['e'] = 'none',
      -- <C-b> toggles the sidebar everywhere, including from inside it
      -- (neo-tree's default here is "scroll preview up").
      ['<C-b>'] = 'close_window',
      -- Toggle at once: the global <Space>… maps (Spider motions, join, jumps,
      -- haskell-tools) mean nothing in the tree, so <Space> need not wait for them.
      ['<space>'] = { 'toggle_node', nowait = true },
      -- Deleting goes to the Trash, as it did in oil (delete_to_trash); `u` undoes it.
      -- Nothing in the tree deletes for good; empty the Trash for that.
      ['d'] = 'trash',
    },
  },
  filesystem = {
    -- Neovim's dir.lua owns directory buffers (`:e dir`, `-`); neo-tree stays a sidebar.
    -- `nvim <dir>` is the exception, handled below.
    hijack_netrw_behavior = 'disabled',
    -- Highlight and reveal the current file as you move between buffers.
    follow_current_file = { enabled = true },
    -- Refresh on filesystem changes (e.g. edits made from a shell).
    use_libuv_file_watcher = true,
    filtered_items = {
      hide_dotfiles = false,
      hide_gitignored = true,
    },
  },
  document_symbols = {
    -- Highlight the symbol under the cursor in the source buffer.
    follow_cursor = true,
  },
})

-- Same key nvim-tree used.
vim.keymap.set('n', '<C-b>', function()
  -- Reveal only real files. For a shpool:// buffer, a dir.lua listing etc. neo-tree asks to change cwd,
  -- opens the split from that prompt's float without waiting for an answer, and the split
  -- dies with the float ("Invalid window id", then E95 on every later toggle in the tab).
  require('neo-tree.command').execute({ toggle = true, reveal = vim.bo.buftype == '' })
end, { silent = true, desc = 'Neo-tree: toggle sidebar' })

-- `nvim <dir>` opens neo-tree on that directory beside an empty window, as neo-tree's
-- own netrw hijack would. Only at startup: that hijack would also take every later
-- directory buffer (`:e dir`, `-`) from dir.lua, so it stays disabled above.
local startup_arg = vim.fn.argc() == 1 and vim.fn.argv(0) or nil
if vim.v.vim_did_enter == 0 and startup_arg and vim.fn.isdirectory(startup_arg) == 1 then
  local startup_dir = vim.fn.fnamemodify(startup_arg, ':p')
  vim.api.nvim_create_autocmd('VimEnter', {
    once = true,
    desc = 'Open neo-tree for a directory argument',
    callback = function()
      -- After dir.lua's own VimEnter handler has turned the argument into a listing.
      vim.schedule(function()
        local dir_buf = vim.api.nvim_get_current_buf()
        if vim.fn.isdirectory(vim.api.nvim_buf_get_name(dir_buf)) == 1 then
          vim.cmd('enew')
          pcall(vim.api.nvim_buf_delete, dir_buf, { force = true })
        end
        require('neo-tree.command').execute({ action = 'focus', source = 'filesystem', dir = startup_dir })
      end)
    end,
  })
end
