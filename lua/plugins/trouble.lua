return {
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
    keys = {
      -- 避开已有 <leader>x（保存并退出），统一归类到 <leader>c* 代码诊断前缀
      {
        "<leader>cx",
        "<cmd>Trouble diagnostics toggle<cr>",
        desc = "全项目诊断列表 (Trouble)",
      },
      {
        "<leader>cX",
        "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
        desc = "当前文件诊断列表 (Trouble)",
      },
      {
        "<leader>cs",
        "<cmd>Trouble symbols toggle focus=false<cr>",
        desc = "文件符号侧边栏 (Trouble)",
      },
      {
        "<leader>cl",
        "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
        desc = "LSP 定义与引用面板 (Trouble)",
      },
    },
  },
}
