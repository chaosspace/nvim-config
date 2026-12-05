-- 使用真实终端模拟器验证缩放后的视口，不运行或操作用户 shell。
local root=vim.fn.fnamemodify(debug.getinfo(1,'S').source:sub(2),':p:h:h')
vim.opt.rtp:prepend(root)
dofile(root..'/lua/config/options.lua')
dofile(root..'/lua/config/keymaps.lua')
local code=vim.api.nvim_get_current_win()
vim.cmd.split()
local win=vim.api.nvim_get_current_win()
vim.api.nvim_win_set_height(win,7)
local buf=vim.api.nvim_create_buf(false,true)
vim.api.nvim_set_current_buf(buf)
local channel=vim.api.nvim_open_term(buf,{})
vim.api.nvim_chan_send(channel,'HEADER\r\nPROMPT > ')
vim.wait(60)
vim.api.nvim_win_set_cursor(win,{4,0})
local mode=arg[1] or 'terminal'
if mode=='code' then vim.api.nvim_set_current_win(code) end
local active=vim.api.nvim_get_current_win()
local function view() return vim.api.nvim_win_call(win,function() return vim.fn.winsaveview() end) end
local function press(key)
  vim.v.errmsg=''
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key,true,false,true),'xt',false)
  vim.wait(60)
  assert(vim.v.errmsg=='',vim.v.errmsg)
end
for _=1,2 do press(mode=='code' and '<Up>' or '<Down>') end
assert(vim.api.nvim_win_get_height(win)==3,'高度应缩小到3行')
assert(view().topline==1,'缩小后不应隐藏仍能容纳的顶行，实际topline='..view().topline)
local lines=vim.api.nvim_buf_get_lines(buf,0,-1,false)
assert(lines[1]=='HEADER' and lines[2]=='PROMPT > ','终端输出不能被修改或清屏')
assert(vim.api.nvim_get_current_win()==active,'缩放不能切换焦点')
press(mode=='code' and '<Down>' or '<Up>')
assert(vim.api.nvim_win_get_height(win)==5)
assert(view().topline==1,'放大后保留原视口')
print('PASS '..mode..' resize：7→3→5，输出/视口/焦点保留')
vim.cmd('qa!')
