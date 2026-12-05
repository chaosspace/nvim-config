vim.opt.clipboard = 'unnamedplus' -- use system clipboard
vim.opt.completeopt = { 'menu', 'menuone', 'noselect' }
vim.opt.mouse = 'a' -- allow the mouse to be used in Nvim
vim.opt.undofile = true -- 持久化撤销，重新打开文件仍可撤销
vim.opt.updatetime = 250 -- 加快 CursorHold 触发（同词高亮、gitsigns 等）

-- 禁用不需要的内置插件
vim.g.loaded_matchit = 1  -- 禁用 matchit.vim

-- UI Config
vim.opt.number = true -- show absolute number
vim.opt.relativenumber = true -- add numbers to each line on the left side

vim.opt.cursorline = true -- highlight cursor line underneath the cursor horizontally
vim.opt.splitbelow = true -- open new vertical split bottom
vim.opt.splitright = true -- open new horizontal splits right
vim.opt.splitkeep = 'topline' -- 缩放和分屏时保持原顶行，避免 Terminal 视口漂移


-- Searching
vim.opt.incsearch = true -- search as characters are entered
vim.opt.ignorecase = true -- ignore case in searches by default
vim.opt.smartcase = true -- but make it case sensitive if an uppercase is entered

-- Tab
vim.g.filetype_indent = "off"
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.autoindent = true -- 自动继承上一行缩进
vim.opt.smartindent = true -- 自动缩进

-- wrap
vim.opt.wrap = false -- disable line wrap
vim.opt.linebreak = true -- break lines at word boundaries