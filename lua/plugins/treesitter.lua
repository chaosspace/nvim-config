return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    dependencies = {
      -- 与旧版 configs.setup 接口配套，不能切换到 main 分支。
      { "nvim-treesitter/nvim-treesitter-textobjects", branch = "master" },
    },
    event = { "BufReadPost", "BufNewFile" },
    build = ":TSUpdate",
    config = function()
      require("config.treesitter")
    end,
    -- 性能优化：不自动安装，按需手动安装
    opts = {
      ensure_installed = {},
      sync_install = false,
      auto_install = false,
      ignore_install = {},
    },
  },
}
