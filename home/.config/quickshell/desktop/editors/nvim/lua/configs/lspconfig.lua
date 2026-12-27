require("nvchad.configs.lspconfig").defaults()

vim.lsp.config("clangd", { cmd = { "clangd", "--clang-tidy", "--header-insertion=never" } })
for server, program in pairs { clangd = "clangd", rust_analyzer = "rust-analyzer", gopls = "gopls", pyright = "pyright-langserver" } do
  if vim.fn.executable(program) == 1 then vim.lsp.enable(server) end
end
