local function jump_to_char()
  require("flash").jump({ search = { max_length = 1, multi_window = false } })
end

local function in_right_split(action)
  return function()
    vim.cmd("rightbelow vsplit")
    action()
  end
end

local function references()
  vim.lsp.buf.references(nil, { loclist = true })
end

local function implementation()
  vim.lsp.buf.implementation({ loclist = true })
end

return {
  {
    "folke/flash.nvim",
    keys = { { "s", false, mode = "x" } },
    config = function(_, opts)
      require("flash").setup(opts)
      -- Flash also maps f during setup. Override only normal mode.
      vim.keymap.set("n", "f", jump_to_char, { desc = "Jump to character" })
      vim.keymap.set("n", "<leader><leader>s", jump_to_char, { desc = "Jump to character" })
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      -- Newer LazyVim stores shared mappings under the wildcard server.
      local defaults = opts.servers["*"]
      local keys = defaults and defaults.keys or require("lazyvim.plugins.lsp.keymaps").get()
      vim.list_extend(keys, {
        { "K", "gt", desc = "Next tab" },
        { "gD", in_right_split(vim.lsp.buf.declaration), has = "declaration", desc = "Declaration in right split" },
        { "gi", implementation, has = "implementation", desc = "Go to implementation" },
        { "gI", in_right_split(implementation), has = "implementation", desc = "Implementation in right split" },
        { "gr", references, has = "references", nowait = true, desc = "Find references" },
        { "gR", in_right_split(references), has = "references", desc = "References in right split" },
      })
    end,
  },
}
