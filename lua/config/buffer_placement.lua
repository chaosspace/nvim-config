local M = {}

local directions = {
  left = { key = 'h', opposite = 'l', split = 'leftabove vsplit' },
  down = { key = 'j', opposite = 'k', split = 'rightbelow split' },
  up = { key = 'k', opposite = 'j', split = 'leftabove split' },
  right = { key = 'l', opposite = 'h', split = 'rightbelow vsplit' },
}

local function file_buffer(buf)
  return buf > 0 and vim.api.nvim_buf_is_valid(buf)
    and vim.bo[buf].buflisted and vim.bo[buf].buftype == ''
end

local function file_window(win)
  return vim.api.nvim_win_get_config(win).relative == ''
    and not vim.wo[win].previewwindow and not vim.wo[win].winfixbuf
    and file_buffer(vim.api.nvim_win_get_buf(win))
end

local function neighbor(direction)
  local win = vim.fn.win_getid(vim.fn.winnr(direction))
  if win == vim.api.nvim_get_current_win() then return nil end
  return file_window(win) and win or nil
end

local function show_buffer(win, buf)
  if vim.api.nvim_win_get_buf(win) == buf then return end
  -- :hide 保留被替换缓冲区及未保存内容，不更改全局 hidden 选项。
  vim.api.nvim_win_call(win, function() vim.cmd('hide buffer ' .. buf) end)
end

function M.place(side)
  local direction = assert(directions[side], '未知摆放方向：' .. tostring(side))
  local original = vim.api.nvim_get_current_win()
  local current = vim.api.nvim_get_current_buf()
  if not file_window(original) then
    vim.notify('请在普通文件窗口中使用此快捷键', vim.log.levels.WARN)
    return
  end
  local alternate = vim.fn.bufnr('#')
  local has_alternate = file_buffer(alternate) and alternate ~= current
  local target, source = neighbor(direction.key), original
  local created = false
  local view = vim.fn.winsaveview()

  if not target then
    local opposite = neighbor(direction.opposite)
    if opposite then
      -- 当前窗口已在指定侧，复用另一侧，不继续增加窗口。
      target, source = original, opposite
    elseif has_alternate then
      vim.cmd(direction.split)
      target, created = vim.api.nvim_get_current_win(), true
    else
      vim.notify('没有可用于对照的上一个文件，请先打开或切换另一个文件', vim.log.levels.WARN)
      return
    end
  end

  local displaced = vim.api.nvim_win_get_buf(target)
  local source_buf = vim.api.nvim_win_get_buf(source)
  local replacement
  if source_buf == current then
    replacement = has_alternate and alternate or (displaced ~= current and displaced or nil)
    if not replacement then
      vim.notify('没有可用于对照的上一个文件', vim.log.levels.WARN)
      return
    end
  end
  if displaced ~= current and vim.bo[displaced].bufhidden ~= '' and vim.bo[displaced].bufhidden ~= 'hide' then
    vim.notify('目标窗口的 bufhidden 会卸载或删除内容，已取消移动', vim.log.levels.WARN)
    return
  end

  local ok, err = pcall(function()
    show_buffer(target, current)
    if replacement then show_buffer(source, replacement) end
    vim.api.nvim_set_current_win(target)
    -- 保持这对对照文件的备用关系，反向摆放时不误换成被隐藏的第三个文件。
    local peer_name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(source))
    if peer_name ~= '' then vim.cmd('balt ' .. vim.fn.fnameescape(peer_name)) end
    vim.fn.winrestview(view)
  end)
  if not ok then
    -- 出错时尽量恢复布局；整个过程不删除任何缓冲区。
    pcall(show_buffer, source, source_buf)
    if created then
      pcall(vim.api.nvim_win_close, target, false)
    else
      pcall(show_buffer, target, displaced)
    end
    pcall(vim.api.nvim_set_current_win, original)
    vim.notify('文件分屏失败：' .. tostring(err), vim.log.levels.WARN)
  end
end

return M

