
-- Añadir lazy.nvim al runtimepath
vim.opt.rtp:prepend(
  vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
)

-- Opciones básicas
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.termguicolors = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.signcolumn = "yes"
vim.opt.cursorline = true

-- Gestor de plugins
require("lazy").setup({
  spec = {
    { import = "plugins" },
  },
})

