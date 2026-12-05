-- Neovim 0.12 移除了 all=false；仅在旧版查询适配器中恢复其单节点语义。
-- 不修改 Neovim 全局 Query 接口，也不改插件文件；0.11 无需此兼容层。
if vim.fn.has("nvim-0.12") == 1 then
  -- Markdown 嵌入语言使用随 Neovim 发布的规则，绕开 master 分支的旧代码围栏指令。
  local markdown_query = vim.env.VIMRUNTIME .. "/queries/markdown/injections.scm"
  vim.treesitter.query.set("markdown", "injections", table.concat(vim.fn.readfile(markdown_query), "\n"))

  local queries = require("nvim-treesitter.query")
  local iter_prepared_matches = queries.iter_prepared_matches
  queries.iter_prepared_matches = function(query, ...)
    local proxy = setmetatable({}, { __index = query })
    function proxy:iter_matches(...)
      local iterator = query:iter_matches(...)
      return function()
        local pattern, match, metadata = iterator()
        if match then
          local single_nodes = {}
          for id, nodes in pairs(match) do
            single_nodes[id] = nodes[#nodes]
          end
          return pattern, single_nodes, metadata
        end
      end
    end
    return iter_prepared_matches(proxy, ...)
  end
end

require("nvim-treesitter.configs").setup({
  -- 性能优化：不自动安装 parser，按需使用 :TSInstall 手动安装
  ensure_installed = {},
  sync_install = false,
  auto_install = false,
  ignore_install = {},
  highlight = { enable = true },
  indent = { enable = false },
  incremental_selection = { enable = true },
  textobjects = {
    move = {
      enable = true,
      set_jumps = true,
      -- 仅增加函数边界跳转，不映射类或模块导航。
      goto_next_start = { ["]m"] = "@function.outer" },
      goto_previous_start = { ["[m"] = "@function.outer" },
      goto_next_end = { ["]M"] = "@function.outer" },
      goto_previous_end = { ["[M"] = "@function.outer" },
    },
  },
})

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
