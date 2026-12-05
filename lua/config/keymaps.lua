-- define common options
local opts = {
  noremap = true,      -- non-recursive
  silent = true,       -- show message
}


local function switch_to_buffer()
  local char = vim.fn.getchar()
  local num = type(char) == "number" and tonumber(vim.fn.nr2char(char)) or tonumber(char)

  if not num or num < 1 or num > 9 then
    vim.notify('请输入数字 1 - 9', vim.log.levels.WARN)
    return
  end

  local loaded, bufferline = pcall(require, 'bufferline')
  if not loaded then
    vim.notify('bufferline 尚未加载，无法按可见顺序切换', vim.log.levels.WARN)
    return
  end

  -- exec 按可见位置取元素；不使用 bufnr 排序或越界回退。
  local target_buf
  bufferline.exec(num, function(element) target_buf = element.id end)
  if not target_buf then
    vim.notify('可见 Buffer ' .. num .. ' 不存在', vim.log.levels.WARN)
    return
  end
  local ok, err = pcall(vim.api.nvim_set_current_buf, target_buf)
  if not ok then
    vim.notify(tostring(err), vim.log.levels.WARN)
  end
end

local function load_dap()
  require("lazy").load({ plugins = { "nvim-dap" }, wait = true })
  return require("dap")
end

local function load_dapui()
  load_dap()
  return require("dapui")
end

local function load_telescope_dap()
  load_dap()
  require("lazy").load({ plugins = { "telescope-dap.nvim" }, wait = true })
  local telescope = require("telescope")
  telescope.load_extension("dap")
  return telescope.extensions.dap
end


-- 1. 基础设置：将空格设为主键（Leader 键）
-- 禁用空格键在正常模式下的默认功能（移动光标）
vim.keymap.set('n', '<space>', '<Nop>', { noremap = true, silent = true, desc = '主键前缀' })

-- 设置全局 Leader 键为空格（供插件和自定义快捷键使用）
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '  -- 局部 Leader 键（用于缓冲区相关操作）


-----------------
-- Normal mode --
-----------------

-- NvimTree 快捷键（结合之前的简化命令）
vim.keymap.set('n', '<leader>tr', '<cmd>NvimTreeToggle<CR>', { noremap = true, silent = true, desc = '切换文件树' })

-- 缓冲区操作
vim.keymap.set('n', '<leader>bn', '<cmd>bnext<CR>', { noremap = true, silent = true, desc = '下一个缓冲区' })
vim.keymap.set('n', '<leader>bp', '<cmd>bprevious<CR>', { noremap = true, silent = true, desc = '上一个缓冲区' })
vim.keymap.set('n', '<leader>bd', function()
  local current_buf = vim.api.nvim_get_current_buf()
  if vim.bo[current_buf].modified then
    vim.notify('当前缓冲区有未保存修改，请先保存后再关闭', vim.log.levels.WARN)
    return
  end
  -- 交给 Neovim 选择关闭后的缓冲区，不额外跳转。
  local ok, err = pcall(vim.api.nvim_buf_delete, current_buf, { force = false })
  if not ok then vim.notify(tostring(err), vim.log.levels.WARN) end
end, { noremap = true, silent = true, desc = '删除当前缓冲区' })
vim.keymap.set('n', '<leader>ba', switch_to_buffer, { noremap = true, silent = true, desc = '切换到指定缓冲区' })
-- 文件摆放与 Vim 方向键一致：h 左、j 下、k 上、l 右。
local buffer_directions = {
  h = { side = 'left', label = '左侧' },
  j = { side = 'down', label = '下方' },
  k = { side = 'up', label = '上方' },
  l = { side = 'right', label = '右侧' },
}
for key, placement in pairs(buffer_directions) do
  local side = placement.side
  vim.keymap.set('n', '<leader>b' .. key, function()
    require('config.buffer_placement').place(side)
  end, { desc = '当前文件放' .. placement.label .. '，与上一文件对照' })
end
vim.keymap.set('n', '<leader>boc', function ()
  local current_buf = vim.api.nvim_get_current_buf()
  local skipped = 0
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    -- 仅关闭普通、已列出的文件缓冲区，保留终端和插件面板。
    if buf ~= current_buf and vim.bo[buf].buflisted and vim.bo[buf].buftype == '' then
      if vim.bo[buf].modified then
        skipped = skipped + 1
      else
        local ok, err = pcall(vim.api.nvim_buf_delete, buf, { force = false })
        if not ok then vim.notify(tostring(err), vim.log.levels.WARN) end
      end
    end
  end
  if skipped > 0 then
    vim.notify('已保留 ' .. skipped .. ' 个有未保存修改的缓冲区', vim.log.levels.WARN)
  end
end, { noremap = true, silent = true, desc = '只保留当前缓冲区' })

-- 黑洞删除（不影响寄存器）
vim.keymap.set({"n", "v"}, "<leader>dd", '"_d')

-- 在不同面板间快速移动焦点
vim.keymap.set('n', '<C-h>', '<C-w>h', opts)
vim.keymap.set('n', '<C-j>', '<C-w>j', opts)
vim.keymap.set('n', '<C-k>', '<C-w>k', opts)
vim.keymap.set('n', '<C-l>', '<C-w>l', opts)

-- 窗口
vim.keymap.set('n', '<leader>sv', '<C-w>v', opts) -- 垂直分割窗口
vim.keymap.set('n', '<leader>sh', '<C-w>s', opts) -- 水平分割窗口
vim.keymap.set('n', '<leader>se', '<C-w>=', opts) -- 使所有窗口等宽等高
vim.keymap.set('n', '<leader>sc', '<C-w>c', opts) -- 关闭当前窗口
vim.keymap.set('n', '<leader>so', '<C-w>o', opts) -- 关闭其他窗口

-- 调整窗口尺寸；视口保持由原生 splitkeep=topline 处理。
local resize_keys = {
  ['<Up>'] = { 'resize +2', '增加当前窗口高度' },
  ['<Down>'] = { 'resize -2', '减少当前窗口高度' },
  ['<Left>'] = { 'vertical resize -2', '减少当前窗口宽度' },
  ['<Right>'] = { 'vertical resize +2', '增加当前窗口宽度' },
}
for key, spec in pairs(resize_keys) do
  local command = spec[1]
  vim.keymap.set('n', key, function()
    vim.cmd(command)
  end, { silent = true, desc = spec[2] })
end

-- 标签页
vim.keymap.set('n', '<leader>to', ':tabnew<CR>', opts) -- 打开新的标签页
vim.keymap.set('n', '<leader>tc', ':tabclose<CR>', opts) -- 关闭当前标签页
vim.keymap.set('n', '<leader>tn', ':tabn<CR>', opts) -- 切换到下一个标签页
vim.keymap.set('n', '<leader>tp', ':tabp<CR>', opts) -- 切换到上一个标签页

-- 文件操作
vim.keymap.set('n', '<leader>w', ':w<CR>', opts) --保存
vim.keymap.set('n', '<leader>q', ':q<CR>', opts) --关闭
vim.keymap.set('n', '<leader>Q', ':q!<CR>', opts) --不保存退出
vim.keymap.set('n', '<leader>x', ':x<CR>', opts) --保存并退出

-- telescope
vim.keymap.set('n', '<leader>ff', ':Telescope find_files<CR>', { desc = 'Telescope find files' })
vim.keymap.set('n', '<leader>fb', ':Telescope buffers<CR>', { desc = 'Telescope buffers' })
vim.keymap.set('n', '<leader>fg', ':Telescope live_grep<CR>', { desc = 'Telescope live grep' })
vim.keymap.set('n', '<leader>fh', ':Telescope help_tags<CR>', { desc = 'Telescope help tags' })
vim.keymap.set('n', '<leader>fo', ':Telescope oldfiles<CR>', { desc = 'Telescope old files' })
vim.keymap.set('n', '<leader>fc', ':Telescope commands<CR>', { desc = 'Telescope commands' })
vim.keymap.set('n', '<leader>fw', ':Telescope grep_string<CR>', { desc = 'Telescope current word' })

-- 性能诊断
vim.keymap.set('n', '<leader>pl', '<cmd>Lazy profile<CR>', { noremap = true, silent = true, desc = '插件性能分析' })
vim.keymap.set('n', '<leader>pp', function()
  local plugins = require("lazy").plugins()
  local loaded, total = 0, 0
  for _, plugin in pairs(plugins) do
    total = total + 1
    if plugin._.loaded then
      loaded = loaded + 1
    end
  end
  print("已加载 " .. loaded .. " / " .. total .. " 个插件")
end, { noremap = true, silent = true, desc = '显示插件数量' })

-- overseer 任务运行
vim.keymap.set('n', '<leader>or', '<cmd>OverseerRun<CR>', { noremap = true, silent = true, desc = '运行任务' })
vim.keymap.set('n', '<leader>ot', '<cmd>OverseerToggle<CR>', { noremap = true, silent = true, desc = '切换任务面板' })
vim.keymap.set('n', '<leader>ok', '<cmd>OverseerQuickAction<CR>', { noremap = true, silent = true, desc = '任务快捷操作' })

-- Terminal mode - 退出 terminal 并关闭 overseer 面板
vim.keymap.set('t', 'jk', '<C-\\><C-n>', opts) -- 在 terminal 模式下按 jk 退出到 normal 模式
vim.keymap.set('t', 'qq', '<C-\\><C-n>', opts) -- 在 terminal 模式下按 qq 退出到 normal 模式

-- 9. notice history
vim.keymap.set("n", "<leader>nl", function()
  require("noice").cmd("last")
end)
vim.keymap.set("n", "<leader>nh", function()
  require("noice").cmd("history")
end)

vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, opts)
vim.keymap.set("n", "]e", function() vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR }) end, opts)
vim.keymap.set("n", "[e", function() vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR }) end, opts)

vim.keymap.set("n", "x", "\"_x", opts) -- 在 normal 模式下按 x 删除字符但不复制到剪贴板

-----------------
-- Visual mode --
-----------------

-- v mode 控制缩进（执行后保持选中状态）
vim.keymap.set("v", "<Tab>", ">gv", opts)
vim.keymap.set("v", "<S-Tab>", "<gv", opts) -- Shift+Tab 减少缩进

-------------
-- Command --
-------------

-- 搜索计数（先 /搜索内容，再按 <leader>sn 统计匹配数量）
vim.keymap.set('n', '<leader>sn', '<Cmd>%s///gn<CR>', { noremap = true, silent = true, desc = '统计搜索匹配数量' })
vim.keymap.set('n', '<leader>/', '<cmd>nohlsearch<CR>', { desc = '清除搜索高亮' })

-----------------
-- DAP 调试 ----
-----------------

-- 断点操作
vim.keymap.set('n', '<leader>db', '<cmd>DapToggleBreakpoint<CR>', { noremap = true, silent = true, desc = '切换断点' })
vim.keymap.set('n', '<leader>dB', function()
  load_dap().set_breakpoint(vim.fn.input('Breakpoint condition: '))
end, { noremap = true, silent = true, desc = '条件断点' })
vim.keymap.set('n', '<leader>dl', function()
  load_dap().set_breakpoint(nil, nil, vim.fn.input('Log point message: '))
end, { noremap = true, silent = true, desc = '日志断点' })
vim.keymap.set('n', '<leader>dC', function()
  load_dap().clear_breakpoints()
end, { noremap = true, silent = true, desc = '清除所有断点' })
vim.keymap.set('n', '<leader>dL', '<cmd>DapShowLog<CR>', { noremap = true, silent = true, desc = '显示调试日志' })

-- 调试控制
vim.keymap.set('n', '<leader>dc', '<cmd>DapContinue<CR>', { noremap = true, silent = true, desc = '继续/启动调试' })
vim.keymap.set('n', '<leader>dt', '<cmd>DapTerminate<CR>', { noremap = true, silent = true, desc = '终止调试' })
vim.keymap.set('n', '<leader>dn', '<cmd>DapStepOver<CR>', { noremap = true, silent = true, desc = '单步跳过 (next)' })
vim.keymap.set('n', '<leader>di', '<cmd>DapStepInto<CR>', { noremap = true, silent = true, desc = '单步进入 (into)' })
vim.keymap.set('n', '<leader>do', '<cmd>DapStepOut<CR>', { noremap = true, silent = true, desc = '单步跳出 (out)' })
vim.keymap.set('n', '<leader>dp', '<cmd>DapPause<CR>', { noremap = true, silent = true, desc = '暂停' })
vim.keymap.set('n', '<leader>dr', '<cmd>DapRestartFrame<CR>', { noremap = true, silent = true, desc = '重启帧' })

-- UI 操作
vim.keymap.set('n', '<leader>du', function() load_dapui().toggle() end, { noremap = true, silent = true, desc = '切换调试 UI' })
vim.keymap.set('n', '<leader>de', function() load_dapui().eval() end, { noremap = true, silent = true, desc = '求值表达式' })
vim.keymap.set('v', '<leader>de', function() load_dapui().eval() end, { noremap = true, silent = true, desc = '求值选中表达式' })

-- REPL
vim.keymap.set('n', '<leader>dR', '<cmd>DapToggleRepl<CR>', { noremap = true, silent = true, desc = '切换 REPL' })

-- Telescope 集成（查看断点列表）
vim.keymap.set('n', '<leader>dF', function()
  load_telescope_dap().frames()
end, { noremap = true, silent = true, desc = '查看调用栈帧' })
vim.keymap.set('n', '<leader>dP', function()
  load_telescope_dap().list_breakpoints()
end, { noremap = true, silent = true, desc = '查看断点列表' })
