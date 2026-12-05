-- 阅读历史输出时保持顶行；异步补偿不得抢走用户后来移动的查看光标。
local root=vim.fn.fnamemodify(debug.getinfo(1,'S').source:sub(2),':p:h:h')
vim.opt.rtp:prepend(root)
dofile(root..'/lua/config/options.lua')
dofile(root..'/lua/config/keymaps.lua')
vim.cmd.split()
vim.api.nvim_win_set_height(0,7)
local buf=vim.api.nvim_create_buf(false,true)
vim.api.nvim_set_current_buf(buf)
local channel=vim.api.nvim_open_term(buf,{})
local output={};for n=1,30 do output[#output+1]='LINE '..n end
vim.api.nvim_chan_send(channel,table.concat(output,'\r\n'))
vim.wait(60)
vim.fn.winrestview({topline=10,lnum=14,col=0})
vim.cmd.redraw()
local before=vim.fn.winsaveview()
local content=vim.api.nvim_buf_get_lines(buf,before.topline-1,before.topline,false)[1]
local callback=vim.fn.maparg('<Down>','n',false,true).callback
assert(type(callback)=='function')
callback()
if arg[1]=='user_move' then
  vim.api.nvim_win_set_cursor(0,{3,0})
  vim.wait(60)
  assert(vim.api.nvim_win_get_cursor(0)[1]==3,'延后补偿不能覆盖用户移动')
  print('PASS 用户移动后不抢查看光标')
else
  vim.wait(60)
  local after=vim.fn.winsaveview()
  assert(after.topline==before.topline,'历史阅读顶行不能漂移')
  assert(vim.api.nvim_buf_get_lines(buf,after.topline-1,after.topline,false)[1]==content,'原顶行文本仍应可见')
  print('PASS 缩小终端保持历史阅读位置')
end
vim.cmd('qa!')
