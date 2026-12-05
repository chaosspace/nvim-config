return {
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "格式化当前代码",
      },
    },
    opts = {
      formatters_by_ft = {
        javascript = { "biome", "prettierd", "prettier", stop_after_first = true },
        javascriptreact = { "biome", "prettierd", "prettier", stop_after_first = true },
        typescript = { "biome", "prettierd", "prettier", stop_after_first = true },
        typescriptreact = { "biome", "prettierd", "prettier", stop_after_first = true },
        json = { "biome", "prettierd", "prettier", stop_after_first = true },
        jsonc = { "biome", "prettierd", "prettier", stop_after_first = true },
        css = { "biome", "prettierd", "prettier", stop_after_first = true },
        rust = { "rustfmt" },
      },
      formatters = {
        rustfmt = {
          -- 项目存在 rustfmt.toml / .rustfmt.toml 时尊重项目配置，否则默认 2 空格缩进
          prepend_args = function(_, ctx)
            local found = vim.fs.find({ "rustfmt.toml", ".rustfmt.toml" }, {
              path = ctx.dirname,
              upward = true,
            })
            if #found == 0 then
              return { "--config", "tab_spaces=2" }
            end
            return {}
          end,
        },
      },
      format_on_save = function(bufnr)
        -- Go 已由 go.nvim 的 goimports 在 BufWritePre 处理，避免重复格式化
        if vim.bo[bufnr].filetype == "go" then
          return nil
        end
        return {
          timeout_ms = 1500,
          lsp_format = "fallback",
        }
      end,
    },
  },
}
