-- Neovim's built-in directory browser (dir.lua, :h dir): `nvim .`, `:e some/dir` and `-`
-- show a read-only listing. File operations live in neo-tree (<C-b>, then a/r/m/c/d).
--
-- Keys inside a listing (:h dir-mappings):
--   <CR>  open file / enter dir      -   parent dir         R   reload
--   a     open in vsplit             o   open in split      1-  open the global cwd
-- Added here (carried over from oil):
--   _     open this tab's cwd        ~   :tcd to this dir (sets this tab's project root)
--   `     :cd to this dir

-- `-` from any file opens its directory, with the cursor on that file.
vim.keymap.set('n', '-', '<Plug>(nvim-dir-up)', { desc = 'Open parent directory' })

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('my.dir', { clear = true }),
  pattern = 'directory',
  callback = function(args)
    local buf = args.buf
    local function map(lhs, rhs, desc)
      vim.keymap.set('n', lhs, rhs, { buffer = buf, silent = true, desc = desc })
    end
    local function cd(cmd)
      return function()
        vim.cmd(cmd .. ' ' .. vim.fn.fnameescape(vim.api.nvim_buf_get_name(buf)))
      end
    end
    map('~', cd('tcd'), ':tcd to this directory')
    map('`', cd('cd'), ':cd to this directory')
    -- The listing's own cwd is buffer-local (:bcd), so ask for the tab's.
    map('_', function()
      vim.cmd('edit ' .. vim.fn.fnameescape(vim.fn.getcwd(-1, 0)))
    end, "Open this tab's cwd")
  end,
})
