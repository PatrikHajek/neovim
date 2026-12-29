local M = {}

-- TODO: Validate function args using `vim.validate`.

-- TODO: Prioritize local scope?
-- TODO: Add dependencies to all plugins. For example, this file relies on treesitter.
-- TODO: Add references and make them show the whole line?
-- TODO: Show an icon for the language the match appears in? So like if it's in a script tag it's
-- TS but in a template it would be Vue.
-- TODO: Move the treesitter logic into a separate function.
-- TODO: Create a workspace treesitter picker. Overkill?
-- TODO: Somehow get lua type definitions inside the picker as a capture other than comment. Use
-- `type` capture and filter it only for lua files.
-- TODO: Filter out identical lines.
-- TODO: Create a `lang` key for each capture that specifies (for now) a filter, which can be a
-- function or false, to filter this capture in that specific language.
-- TODO: Dynamically set the widths and positions of the columns.
-- TODO: Rename all col to cnum or all lnum to row.
-- TODO: A way to display languages in the current buffer. Lua and luadoc gets mixed up.
-- FIX: `elseif` branches can't be searched. There is some `alternative` textobject though.
-- TODO: Create custom query_files for the language for more difficult filters rather than using
-- filter function? Or maybe not even query files, rather just query them directly (`struct_item`).
-- Custom query_files are much cleaner I think, for code and config.
-- TODO: Create project-wide treesitter search using the treesitter CLI. Use `<leader>sT`.

-- [[ Types ]]

--- @class picker.treesitter.Opts
--- @field query_files string[]
--- The order matters. Values with lower index are prioritized if there is a conflict.
--- Multiple matches with the same text are compared and the value with the lower index wins.
--- @field captures picker.treesitter.Capture[]
--- The line length of the current file at which subtree parsing is skipped to save on performance.
---
--- To disable this, set it to a large number (like `1_000_000`).
---
--- Default: `5000`
--- @field skip_subtrees? integer

--- @class picker.treesitter.Capture
--- Treesitter capture.
--- @field kind string
--- Name to replace `kind` in the results.
--- @field name string
--- Highlight group to apply to the `kind`.
--- @field hl? string
--- Controls how many characters are inserted into the query. The more characters
--- there is, the worse the search priority of this item will be. Use this option
--- to prioritize some captures over others.
---
--- Default value for all captures is 0.
--- @field chars? integer
--- Specifies what text is going to show in the picker results and filter functions.
---
--- - `identifier` - show just the identifier
--- - `preceding` - show all preceding non-whitespace characters
--- - `full` - show the whole line without initial whitespace
---
--- Defaults to `identifier`.
--- @field text? "identifier" | "preceding" | "full"
--- List of Lua patterns describing the node types to use for the identifier node. First match wins.
---
--- Default is `{ 'identifier' }`.
--- @field identifier? string[]
--- Either `include` this capture in only the specified languages or `exclude` this capture from
--- only the specified languages.
--- @field filters ["include" | "exclude", table<string, true | filter_function>]?

--- @alias filter_function fun(text: string, col: integer, line: string): { text: string, col: integer } | false

--- @class picker.treesitter.Entry
--- @field text string
--- @field kind string
--- @field lnum integer
--- @field col integer
--- @field priority integer
--- @field capture picker.treesitter.Capture

-- [[ Implementation ]]

--- @param bufnr integer
--- @param displayer fun(items: (string | [string, string])[])
--- @param padding_length integer
local function make_entry(bufnr, displayer, padding_length)
  --- @param entry picker.treesitter.Entry
  return function(entry)
    local icon = entry.capture.name:sub(1, 1):upper()

    local PADDING_CHAR = '\1'
    local padding = PADDING_CHAR:rep(padding_length - #entry.capture.name - #tostring(entry.lnum) - #tostring(entry.col))
    if entry.capture.chars then
      padding = padding .. PADDING_CHAR:rep(entry.capture.chars)
    end

    local cord = entry.lnum .. ':' .. entry.col

    local hl = '@' .. entry.kind
    if entry.capture.hl then
      hl = entry.capture.hl
    end

    return {
      -- FIX: Prioritize text over capture name. Writing "parameter" should first display results
      -- with the name "parameter" and only then captures that are "@parameter". Add @ to prioritize
      -- searching by the capture name over text.
      ordinal = ('%s %s %s %s'):format(entry.capture.name, entry.text, cord, padding),
      lnum = entry.lnum,
      col = entry.col,
      filename = vim.api.nvim_buf_get_name(bufnr),

      icon = icon,
      text = entry.text,
      cord = cord,
      kind = entry.capture.name,
      hl = hl,
      display = function(ent)
        return displayer {
          { ent.icon, ent.hl },
          ent.text,
          ent.cord,
          { ent.kind, ent.hl },
        }
      end,
    }
  end
end

local utils = require 'custom.utils'
local telescope_pickers = require 'telescope.pickers'
local telescope_finders = require 'telescope.finders'
local telescope_extensions = require('telescope').extensions
local telescope_config = require('telescope.config').values
local telescope_entry_display = require 'telescope.pickers.entry_display'

--- @param opts picker.treesitter.Opts
M.treesitter = function(opts)
  local show_everything = #opts.captures == 0
  local skip_subtrees = (opts.skip_subtrees or 5000) <= vim.api.nvim_buf_line_count(0)

  --- @type { [string]: picker.treesitter.Capture[] }
  local captures_by_kind = {}
  for _, capture in ipairs(opts.captures) do
    if captures_by_kind[capture.kind] then
      table.insert(captures_by_kind[capture.kind], capture)
    else
      captures_by_kind[capture.kind] = { capture }
    end
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local parser = vim.treesitter.get_parser(bufnr)
  if not parser then
    return
  end
  -- Force a full parse of the whole buffer.
  parser:parse(not skip_subtrees)

  --- @type picker.treesitter.Entry[]
  local results = {}
  parser:for_each_tree(function(tstree, lang_tree)
    local tree_lang = lang_tree:lang()
    if skip_subtrees and lang_tree ~= parser then
      return
    end

    local root = tstree:root()

    for _, query_file in ipairs(opts.query_files) do
      local query = vim.treesitter.query.get(tree_lang, query_file)
      if query then
        for id, node, _ in query:iter_captures(root, bufnr, 0, -1) do
          local name = query.captures[id]

          if captures_by_kind[name] ~= nil then
            for _, capture in ipairs(captures_by_kind[name]) do
              local filters = capture.filters or {}
              local filter_type = filters[1]
              local filter_list = filters[2]
              local is_kept = #filters == 0
                or filter_type == 'include' and filter_list[tree_lang] ~= nil
                or filter_type == 'exclude' and filter_list[tree_lang] ~= true

              if is_kept then
                local row, col = node:range()
                local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ''
                local text = ''

                capture.text = capture.text or 'identifier'
                if capture.text == 'identifier' or capture.text == 'preceding' then
                  capture.identifier = capture.identifier or { 'identifier' }
                  local identifier_node = node
                  for child in node:iter_children() do
                    local is_identifier = vim.iter(capture.identifier):any(function(v)
                      return child:type():find(v) ~= nil
                    end)
                    if is_identifier then
                      identifier_node = child
                      break
                    end
                  end

                  row, col = identifier_node:start()
                  text = vim.treesitter.get_node_text(identifier_node, bufnr)

                  if capture.text == 'preceding' then
                    local prefix = line:sub(1, col):match '%S+$' or ''
                    text = prefix .. text
                  end
                elseif capture.text == 'full' then
                  text = vim.trim(line)
                else
                  if capture.text ~= nil then
                    error('Unknown value: ' .. tostring(capture.text))
                  end
                end

                text = text:match '([^\n]*)'

                if filter_list and type(filter_list[tree_lang]) == 'function' then
                  local filter = filter_list[tree_lang]
                  local out = filter(text, col, line)
                  if out then
                    text = out.text
                    col = out.col
                  else
                    goto next_capture
                  end
                end

                --- @type picker.treesitter.Entry
                local result = {
                  text = text,
                  kind = name,
                  lnum = row + 1,
                  col = col + 1,
                  priority = utils.tbl_index_of(opts.captures, function(item)
                    return capture == item
                  end),
                  capture = capture,
                }
                table.insert(results, result)
              end

              ::next_capture::
            end
          elseif show_everything then
            local row, col = node:start()
            local text = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ''
            text = text:match '([^\n]*)'
            --- @type picker.treesitter.Entry
            local result = {
              text = text,
              kind = name,
              lnum = row + 1,
              col = col + 1,
              priority = -1,
              capture = { kind = name, name = name },
            }
            table.insert(results, result)
          end
        end
      end
    end
  end)

  if not show_everything then
    --- @type { [string]: picker.treesitter.Entry }
    local winners = {}
    for _, result in ipairs(results) do
      local key = result.lnum .. ':' .. result.col
      if not winners[key] or result.priority < winners[key].priority then
        winners[key] = result
      end
    end
    --- @type picker.treesitter.Entry[]
    results = vim.tbl_values(winners)
  end

  table.sort(results, function(a, b)
    if a.lnum == b.lnum then
      return a.col < b.col
    else
      return a.lnum < b.lnum
    end
  end)

  local max_cord_width = 0
  for _, result in ipairs(results) do
    local cord_width = #(result.lnum .. ':' .. result.col)
    if cord_width > max_cord_width then
      max_cord_width = cord_width
    end
  end

  local max_kind_width = 0
  for _, result in ipairs(results) do
    local kind_width = #result.kind
    if kind_width > max_kind_width then
      max_kind_width = kind_width
    end
  end

  local icon_width = 1
  local text_width = 60
  local cord_width = max_cord_width
  local kind_width = math.min(max_kind_width, 1000)

  local displayer = telescope_entry_display.create {
    separator = '  ',
    items = {
      { width = icon_width },
      { width = text_width },
      { width = cord_width },
      { width = kind_width },
    },
  }

  local telescope_opts = {}
  local padding = cord_width + kind_width

  telescope_pickers
    .new(telescope_opts, {
      prompt_title = 'Treesitter',
      finder = telescope_finders.new_table {
        results = results,
        entry_maker = make_entry(bufnr, displayer, padding),
      },
      sorter = telescope_extensions.fzf.native_fzf_sorter(),
      previewer = telescope_config.qflist_previewer(telescope_opts),
    })
    :find()
end

--- @param groups string[]
local function dump_ts_captures(groups)
  local lang = vim.treesitter.language.get_lang(vim.bo.filetype) or vim.bo.filetype

  local grouped_captures = {}
  for _, group in ipairs(groups) do
    table.insert(grouped_captures, '\n[[' .. group .. ']]')
    local query = vim.treesitter.query.get(lang, group)
    if query then
      vim.list_extend(grouped_captures, query.captures)
    end
  end

  local caps = {}
  for _, name in ipairs(grouped_captures) do
    if not vim.list_contains(caps, name) then
      table.insert(caps, name)
    end
  end

  print(vim.fn.join(caps, '\n'))
end
vim.keymap.set('n', '<leader>td', function()
  dump_ts_captures { 'highlights', 'locals', 'folds', 'textobjects', 'injections', 'indents' }
end)

return M
