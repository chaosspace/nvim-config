return {
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      -- your configuration comes here
      -- or leave it empty to use the default settings
      -- refer to the configuration section below
    },
    keys = {
      {
        "<leader>?",
        function()
          require("which-key").show({ global = false })
        end,
        desc = "Buffer Local Keymaps (which-key)",
      },
    },
  },
  {
    'nvim-mini/mini.starter',
    version = false,
    config = function()
      local starter = require('mini.starter')
      starter.setup({
        footer = "Be your own GOAT",
        silent = true, -- 禁用查询错误提示
      })
    end,
  },
}
