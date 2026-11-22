return {
  { -- Autocompletion
    'hrsh7th/nvim-cmp',
    event = 'InsertEnter',
    dependencies = {
      'L3MON4D3/LuaSnip',
      'saadparwaiz1/cmp_luasnip',

      -- Adds other completion capabilities.
      --  nvim-cmp does not ship with all sources by default. They are split
      --  into multiple repos for maintenance purposes.
      'hrsh7th/cmp-nvim-lsp',
      'hrsh7th/cmp-nvim-lsp-signature-help',
      'hrsh7th/cmp-path',
      'hrsh7th/cmp-buffer',
      'f3fora/cmp-spell',
      -- 'octaltree/cmp-look',
    },
    config = function()
      -- See `:help cmp`
      local cmp = require 'cmp'
      local luasnip = require 'luasnip'
      luasnip.config.setup {}

      cmp.register_source('buffer_subwords', require('cmp_buffer').new())
      cmp.register_source('buffer_lines', require('cmp_buffer').new())

      local function get_bufnrs_active()
        return vim
          .iter(vim.api.nvim_list_bufs())
          :filter(function(id)
            return vim.api.nvim_buf_is_loaded(id) and vim.api.nvim_get_option_value('buflisted', { buf = id })
          end)
          :totable()
      end

      cmp.setup {
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        completion = { completeopt = 'menu,menuone,noinsert' },

        -- For an understanding of why these mappings were
        -- chosen, you will need to read `:help ins-completion`
        --
        -- No, but seriously. Please read `:help ins-completion`, it is really good!
        mapping = cmp.mapping.preset.insert {
          -- Select the [n]ext item
          ['<C-n>'] = cmp.mapping.select_next_item(),
          -- Select the [p]revious item
          ['<C-p>'] = cmp.mapping.select_prev_item(),

          -- Scroll the documentation window [b]ack / [f]orward
          ['<C-b>'] = cmp.mapping.scroll_docs(-4),
          ['<C-f>'] = cmp.mapping.scroll_docs(4),

          -- Accept ([y]es) the completion.
          --  This will auto-import if your LSP supports it.
          --  This will expand snippets if the LSP sent a snippet.
          ['<C-y>'] = cmp.mapping.confirm { select = true },

          -- If you prefer more traditional completion keymaps,
          -- you can uncomment the following lines
          --['<CR>'] = cmp.mapping.confirm { select = true },
          --['<Tab>'] = cmp.mapping.select_next_item(),
          --['<S-Tab>'] = cmp.mapping.select_prev_item(),

          -- Manually trigger a completion from nvim-cmp.
          --  Generally you don't need this, because nvim-cmp will display
          --  completions whenever it has completion options available.
          ['<C-Space>'] = cmp.mapping.complete {},

          -- Think of <c-l> as moving to the right of your snippet expansion.
          --  So if you have a snippet that's like:
          --  function $name($args)
          --    $body
          --  end
          --
          -- <c-l> will move you to the right of each of the expansion locations.
          -- <c-h> is similar, except moving you backwards.
          ['<C-l>'] = cmp.mapping(function()
            if luasnip.expand_or_locally_jumpable() then
              luasnip.expand_or_jump()
            end
          end, { 'i', 's' }),
          ['<C-h>'] = cmp.mapping(function()
            if luasnip.locally_jumpable(-1) then
              luasnip.jump(-1)
            end
          end, { 'i', 's' }),

          -- For more advanced Luasnip keymaps (e.g. selecting choice nodes, expansion) see:
          --    https://github.com/L3MON4D3/LuaSnip?tab=readme-ov-file#keymaps
        },
        sources = {
          {
            name = 'lazydev',
            priority = 1000,
            -- set group index to 0 to skip loading LuaLS completions as lazydev recommends it
            group_index = 0,
          },
          { name = 'nvim_lsp', priority = 1000 },
          { name = 'nvim_lsp_signature_help', priority = 1000 },
          { name = 'luasnip', priority = 1000 },
          { name = 'path', priority = 1000 },
          -- FIX: Completion in arguments doesn't work.
          -- FIX: All completion apart from LSP is lost on dot access.
          -- TODO: Completion of commented code (comments without prefix/suffix).
          -- TODO: Completion of big words (only whitespace is a delimiter; `W` motion).
          -- TODO: Completion of assigned values (any value after assignment operator).
          -- TODO: Completion of calls.
          -- TODO: Completion of parameters/arguments.
          {
            name = 'buffer',
            priority = 500,
            keyword_length = 2,
            max_item_count = 5,
            option = {
              get_bufnrs = get_bufnrs_active,
            },
          },
          {
            name = 'buffer_subwords',
            priority = 500,
            keyword_length = 2,
            max_item_count = 5,
            option = {
              keyword_pattern = [[\([A-Z]\?[a-z]\+\|\d\+\)]],
              get_bufnrs = get_bufnrs_active,
            },
          },
          {
            -- TODO: Don't include current line.
            name = 'buffer_lines',
            priority = 400,
            keyword_length = 2,
            max_item_count = 5,
            option = {
              keyword_pattern = [[^\s*\zs\S.\+]],
              get_bufnrs = get_bufnrs_active,
            },
          },
          {
            name = 'spell',
            priority = 500,
            keyword_length = 2,
            max_item_count = 3,
            entry_filter = function(entry)
              return not string.find(entry:get_word(), ' ')
            end,
            option = { preselect_correct_word = false },
          },
          -- FIX: Lags when manually opening menu because it loads whole dictionary.
          -- {
          --   name = 'look',
          --   priority = 500,
          --   keyword_length = 2,
          --   max_item_count = 5,
          --   option = {
          --     -- INFO: To reflect newly added words to the spell file (`zg`) in the completion, the
          --     -- dictionary file has to be regenerated: run `:spelldump`, save it to that location
          --     -- and run `:sort`.
          --     dict = vim.fn.stdpath 'config' .. '/dictionaries/en.utf-8',
          --     convert_case = true,
          --     loud = true,
          --   },
          -- },
        },
      }
    end,
  },

  -- Snippet Engine & its associated nvim-cmp source
  {
    'L3MON4D3/LuaSnip',
    build = (function()
      -- Build Step is needed for regex support in snippets.
      -- This step is not supported in many windows environments.
      -- Remove the below condition to re-enable on windows.
      if vim.fn.has 'win32' == 1 or vim.fn.executable 'make' == 0 then
        return
      end
      return 'make install_jsregexp'
    end)(),
    dependencies = {
      -- `friendly-snippets` contains a variety of premade snippets.
      --    See the README about individual language/framework/plugin snippets:
      --    https://github.com/rafamadriz/friendly-snippets
      -- {
      --   'rafamadriz/friendly-snippets',
      --   config = function()
      --     require('luasnip.loaders.from_vscode').lazy_load()
      --   end,
      -- },
    },
    config = function()
      local ls = require 'luasnip'

      -- snippets
      local s = ls.snippet
      local t = ls.text_node
      local i = ls.insert_node
      local f = ls.function_node

      -- Todo comments

      local function get_comment()
        local utils = require 'Comment.utils'
        local row, col = unpack(vim.api.nvim_win_get_cursor(0))

        return require('Comment.ft').calculate {
          ctype = utils.ctype.linewise,
          cmode = utils.cmode.toggle,
          cmotion = utils.cmotion.line,
          range = { srow = row, scol = col, erow = row, ecol = col },
        } or vim.bo.commentstring
      end

      local function get_comment_prefix()
        local c = get_comment():match '^(.*)%%s' or ''
        return vim.trim(c) .. ' '
      end

      local function get_comment_suffix()
        local c = get_comment():match '%%s(.*)$' or ''
        c = vim.trim(c)
        if c ~= '' then
          return ' ' .. c
        else
          return ''
        end
      end

      local todo_labels = { 'TODO', 'FIX', 'TEST' }
      for _, label in ipairs(todo_labels) do
        ls.add_snippets('all', {
          s(vim.fn.tolower(label), {
            f(get_comment_prefix),
            i(2, label),
            t { ': ' },
            i(1),
            f(get_comment_suffix),
          }),
        })
        -- The prefix is necessary due to the comment already having a prefix, which causes
        -- buffer_lines to be prioritized since it matches `-- todo` while the snippet only `todo`.
        ls.add_snippets('all', {
          s('@' .. vim.fn.tolower(label), {
            i(2, label),
            t { ': ' },
            i(1),
          }),
        })
      end

      -- Web dev

      local snippets_eslint = {
        s('esd', { t { '/* eslint-disable ' }, i(1), t { ' */' } }),
        s('esl', { t { '// eslint-disable-next-line ' }, i(1) }),
      }
      ls.add_snippets('javascript', snippets_eslint)
      ls.add_snippets('typescript', snippets_eslint)
      ls.add_snippets('vue', snippets_eslint)

      ls.add_snippets('vue', {
        s('vscript', {
          t { '<script setup lang="ts">', '' },
          i(1),
          t { '', '</script>' },
        }),
        s('vtemplate', {
          t { '<template>', '\t' },
          i(1),
          t { '', '</template>' },
        }),
        s('vcomponent', {
          t { '<script setup lang="ts">', '' },
          i(1),
          t { '', '</script>', '', '<template>', '' },
          i(2),
          t { '', '</template>' },
        }),
        s('vstyle', {
          t { '<style scoped>', '' },
          i(1),
          t { '', '</style>' },
        }),
      })
    end,
  },
}
