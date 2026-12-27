-- Colorscheme
vim.pack.add({
	"https://github.com/stevedylandev/darkmatter-nvim",
  'https://github.com/echasnovski/mini.nvim',
  'https://github.com/ledger/vim-ledger',
  'https://github.com/mattn/vim-gotmpl'
})

vim.filetype.add({ extension = { tmpl = "gohtmltmpl", gotmpl = "gohtmltmpl", gohtml = "gohtmltmpl", templ = "templ" } })

vim.cmd.colorscheme('darkmatter')

-- Edit gpg encrypted files
vim.g.gpg_recipient = "contact@stevedylan.dev"

local gpg = vim.api.nvim_create_augroup("gpg", { clear = true })

vim.api.nvim_create_autocmd("BufReadCmd", {
  group = gpg, pattern = { "*.gpg", "*.asc", "*.pgp" },
  callback = function(ev)
    local lines = {}
    if vim.fn.filereadable(ev.file) == 1 then
      local ok, out = false, nil
      for _ = 1, 3 do
        local passphrase = vim.fn.inputsecret("gpg passphrase: ")
        ok, out = pcall(vim.fn.systemlist, {
          "gpg", "--batch", "--quiet",
          "--pinentry-mode", "loopback", "--passphrase-fd", "0",
          "--decrypt", ev.file,
        }, passphrase .. "\n")
        if ok and vim.v.shell_error == 0 then break end
        if passphrase == "" then break end -- empty input = cancelled
        vim.notify("gpg: wrong passphrase", vim.log.levels.WARN)
      end
      if not ok or vim.v.shell_error ~= 0 then
        local msg = type(out) == "table" and table.concat(out, "\n") or (out or "")
        vim.notify("gpg: could not decrypt\n" .. msg, vim.log.levels.ERROR) return
      end
      lines = out
    end
    vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, lines)
    vim.bo[ev.buf].swapfile = false
    vim.bo[ev.buf].undofile = false
    vim.bo[ev.buf].modified = false
  end,
})

vim.api.nvim_create_autocmd("BufWriteCmd", {
  group = gpg, pattern = { "*.gpg", "*.asc", "*.pgp" },
  callback = function(ev)
    local text = table.concat(vim.api.nvim_buf_get_lines(ev.buf, 0, -1, false), "\n") .. "\n"
    local args = { "gpg", "--batch", "--quiet", "--yes", "--output", ev.file }
    if ev.file:match("%.asc$") then
      table.insert(args, "--armor") -- ascii-armored output for .asc files
    end
    if not vim.g.gpg_recipient then
      vim.notify("gpg: gpg_recipient is not set, refusing to write unencrypted", vim.log.levels.ERROR) return
    end
    vim.list_extend(args, { "--encrypt", "--recipient", vim.g.gpg_recipient, "--trust-model", "always" })
    local ok, out = pcall(vim.fn.system, args, text)
    if not ok or vim.v.shell_error ~= 0 then
      vim.notify("gpg: could not encrypt\n" .. (out or ""), vim.log.levels.ERROR) return
    end
    vim.bo[ev.buf].modified = false
  end,
})

-- Mini.nvim — startup modules
local win_config = function()
  local height = math.floor(0.618 * vim.o.lines)
  local width = math.floor(0.618 * vim.o.columns)
  return {
    anchor = 'NW',
    height = height,
    width = width,
    row = math.floor(0.5 * (vim.o.lines - height)),
    col = math.floor(0.5 * (vim.o.columns - width)),
  }
end

require("mini.pick").setup({
  mappings = {
    choose_marked = '<C-y>',
    move_down     = '<C-j>',
    move_up       = '<C-k>',
  },
  window = { config = win_config }
})

vim.api.nvim_set_hl(0, "MiniPickMatchCurrent",
  { bg = vim.g.terminal_color_8
  })

require('mini.icons').setup()
vim.api.nvim_set_hl(0, 'MiniIconsAzure', { fg = vim.g.terminal_color_12 })
vim.api.nvim_set_hl(0, 'MiniIconsBlue', { fg = vim.g.terminal_color_4 })
vim.api.nvim_set_hl(0, 'MiniIconsCyan', { fg = vim.g.terminal_color_6 })
vim.api.nvim_set_hl(0, 'MiniIconsGreen', { fg = vim.g.terminal_color_2 })
vim.api.nvim_set_hl(0, 'MiniIconsGrey', { fg = vim.g.terminal_color_8 })
vim.api.nvim_set_hl(0, 'MiniIconsOrange', { fg = vim.g.terminal_color_3 })
vim.api.nvim_set_hl(0, 'MiniIconsPurple', { fg = vim.g.terminal_color_5 })
vim.api.nvim_set_hl(0, 'MiniIconsRed', { fg = vim.g.terminal_color_1 })
vim.api.nvim_set_hl(0, 'MiniIconsYellow', { fg = vim.g.terminal_color_11 })

require('mini.diff').setup({
  view = {
    style = vim.go.number and 'sign' or 'number',
    signs = {
      add = "+",
      change = "~",
      delete = "-",
      topdelete = "",
      changedelete = "▎",
      untracked = "+"
    },
    priority = 199,
  },
})
require('mini.statusline').setup()
require('mini.extra').setup()

-- Deferred — loads right after startup via vim.schedule()
vim.schedule(function()
  vim.pack.add({
    "https://github.com/christoomey/vim-tmux-navigator",
    "https://github.com/rafamadriz/friendly-snippets",
  })

  require("mini.comment").setup({
    mappings = {
      comment = 'gb',
      comment_visual = 'gb',
      textobject = 'gb'
    }
  })

  require('mini.surround').setup({
    mappings = {
      replace = 'cs', -- Replace surrounding
    },
  })

  require('mini.files').setup({
    mappings = {
      close      = '<ESC>',
      go_in_plus = '<CR>'
    }
  })
end)

-- Lazy — loads on InsertEnter
vim.api.nvim_create_autocmd('InsertEnter', { once = true, callback = function()
  require("mini.completion").setup({
    mappings = {
      scroll_down = '',
      scroll_up = '',
    },
  })

  local gen_loader = require('mini.snippets').gen_loader
  require('mini.snippets').setup({
    snippets = {
      gen_loader.from_runtime("snippets"),
      gen_loader.from_lang(),
    },
    mappings = {
      expand = '',
    },
  })
  MiniSnippets.start_lsp_server()
end })
