-- nvim-tree's git icons, as a replacement for neo-tree's git_status component.
--
-- neo-tree draws a change-type icon (modified, added, ...) plus a staged/unstaged one, all
-- Nerd Font glyphs. nvim-tree maps each `git status` XY code straight to one or two plain
-- symbols. This uses nvim-tree's default glyphs and its XY table
-- (lua/nvim-tree/renderer/decorator/git.lua, at the commit pinned in init.lua):
--   ✓ staged   ✗ unstaged   ➜ renamed   (trash) deleted   (branch) conflict
--   ★ untracked   ◌ ignored
local M = {}

-- glyph, highlight (neo-tree's own groups)
local icons = {
  staged    = { '✓', 'NeoTreeGitStaged' },
  unstaged  = { '✗', 'NeoTreeGitUnstaged' },
  renamed   = { '➜', 'NeoTreeGitRenamed' },
  deleted   = { '\u{F458}', 'NeoTreeGitDeleted' },
  unmerged  = { '\u{E727}', 'NeoTreeGitConflict' },
  untracked = { '★', 'NeoTreeGitUntracked' },
  ignored   = { '◌', 'NeoTreeGitIgnored' },
}

-- XY ("X" = index, "Y" = work tree, " " = unchanged), straight from nvim-tree.
local by_xy = {
  ['M '] = { 'staged' },
  [' M'] = { 'unstaged' },
  ['C '] = { 'staged' },
  [' C'] = { 'unstaged' },
  ['CM'] = { 'unstaged' },
  [' T'] = { 'unstaged' },
  ['T '] = { 'staged' },
  ['TM'] = { 'staged', 'unstaged' },
  ['MM'] = { 'staged', 'unstaged' },
  ['MD'] = { 'staged' },
  ['A '] = { 'staged' },
  ['AD'] = { 'staged' },
  [' A'] = { 'untracked' },
  ['AA'] = { 'unmerged', 'untracked' },
  ['AU'] = { 'unmerged', 'untracked' },
  ['AM'] = { 'staged', 'unstaged' },
  ['??'] = { 'untracked' },
  ['R '] = { 'renamed' },
  [' R'] = { 'renamed' },
  ['RM'] = { 'unstaged', 'renamed' },
  ['UU'] = { 'unmerged' },
  ['UD'] = { 'unmerged' },
  ['UA'] = { 'unmerged' },
  [' D'] = { 'deleted' },
  ['D '] = { 'deleted' },
  ['DA'] = { 'unstaged' },
  ['RD'] = { 'deleted' },
  ['DD'] = { 'deleted' },
  ['DU'] = { 'deleted', 'unmerged' },
  ['!!'] = { 'ignored' },
}

-- neo-tree marks a folder with one letter, the most important status among its contents
-- (conflict, untracked, modified, added, deleted, ...), without saying whether it is staged.
-- nvim-tree shows its "dirty" icon (✗) for a changed folder; keep the rest distinct.
local by_letter = { U = { 'unmerged' }, ['?'] = { 'untracked' }, D = { 'deleted' }, R = { 'renamed' } }

---@param config table  the component's config (hide_when_expanded, ...)
function M.component(config, node, state)
  if node.type == 'message' then
    return {}
  end
  if node.type == 'directory' and config.hide_when_expanded and node:is_expanded() then
    return {}
  end
  local status = require('neo-tree.git').find_existing_status_code(node.path, state.git_base_by_worktree)
  if type(status) == 'table' then
    status = status[1]
  end
  if type(status) ~= 'string' or status == '' or status == '.' then
    return {}
  end

  local names
  if status == '?' then
    names = { 'untracked' }
  elseif status == '!' then
    names = { 'ignored' }
  elseif #status == 1 then -- a folder's summary letter, or a diff against a git base
    names = by_letter[status] or { 'unstaged' }
  else -- neo-tree writes an unchanged side as "."
    names = by_xy[(status:gsub('%.', ' '))]
  end
  if not names then
    return {}
  end

  local result = {} -- the tables above already list icons in nvim-tree's order
  for _, name in ipairs(names) do
    result[#result + 1] = { text = icons[name][1] .. ' ', highlight = icons[name][2] }
  end
  -- neo-tree's `name` component colours untracked and ignored names from this; keep that.
  if status == '?' or status == '!' then
    result.highlight = result[1].highlight
  end
  return result
end

return M
