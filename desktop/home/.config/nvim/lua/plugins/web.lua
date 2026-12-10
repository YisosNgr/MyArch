
return {
  -- Árbol de sintaxis
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    lazy = false,
  },

  -- Explorador de archivos
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    cmd = "Neotree",
  },

  -- Buscador de archivos
  {
    "nvim-telescope/telescope.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
    },
    cmd = "Telescope",
  },

  -- Autocompletado
  {
    "saghen/blink.cmp",
    version = "1.*",
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    opts = {},
  },

  -- Servidores de lenguaje (LSP)
  {
    "neovim/nvim-lspconfig",
    config = function()
      vim.lsp.config("html", {})
      vim.lsp.config("cssls", {})
      vim.lsp.config("ts_ls", {})
      vim.lsp.config("intelephense", {})

      vim.lsp.enable({
        "html",
        "cssls",
        "ts_ls",
        "intelephense",
      })
    end,
  },
}

