-- 仅在独立终端实例运行：nvim -i NONE '+luafile tests/notification_style.lua'
local api = vim.api
local results, seen = {}, {}

local function check(level, msg, source)
  vim.notify(msg, vim.log.levels[level], { title = source })
  local cfg, found
  assert(vim.wait(5000, function()
    for _, win in ipairs(api.nvim_list_wins()) do
      local buf = api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype == 'notify' then
        local text = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
        if text:find(msg, 1, true) then
          cfg, found = api.nvim_win_get_config(win), win
          return true
        end
      end
    end
  end), level .. ' 浮窗未出现或正文不完整')
  assert(cfg.anchor == 'NE', '通知应位于右上角')
  assert(cfg.height == #vim.split(msg, '\n', { plain = true }), '高度与正文行数不符')
  if level == 'INFO' then
    assert((not cfg.border or cfg.border == 'none') and cfg.width < 24, '普通通知应紧凑无框')
  else
    local title, group = unpack(cfg.title[1])
    assert(cfg.border and title:find(source, 1, true), '卡片应显示来源和边框')
    assert(title:find(level == 'WARN' and '警告' or '错误', 1, true), '标题应标明级别')
    assert(cfg.width >= vim.fn.strdisplaywidth(title), '来源标题被截断')
    assert(group:find('Notify' .. level .. 'Title', 1, true), '标题未使用分级高亮')
    local fg = api.nvim_get_hl(0, { name = 'Notify' .. level .. 'Title', link = false }).fg
    assert(fg == (level == 'WARN' and 0xffc777 or 0xff757f), '标题颜色与预览不符')
  end
  table.insert(seen, found)
  table.insert(results, ('%s %dx%d OK'):format(level, cfg.width, cfg.height))
end

vim.defer_fn(function()
  local ok, err = xpcall(function()
    assert(require('noice.config').is_running(), 'Noice 未启动')
    local focus = api.nvim_get_current_win()
    check('INFO', '已复制', '编辑')
    check('WARN', '未找到项目配置，\n已使用默认规则。', '格式化')
    check('ERROR', '写入失败：权限不足。', '保存')
    check('INFO', '第一行\n\n第三行', '多行')
    assert(api.nvim_get_current_win() == focus, '通知抢走了编辑焦点')
    assert(vim.wait(7000, function()
      return not vim.iter(seen):any(api.nvim_win_is_valid)
    end), '通知未按时关闭')
    table.insert(results, 'focus and auto-dismiss OK')
  end, debug.traceback)
  if not ok then vim.list_extend(results, vim.split(tostring(err), '\n')) end
  if vim.env.NVIM_NOTIFY_TEST_LOG then vim.fn.writefile(results, vim.env.NVIM_NOTIFY_TEST_LOG) end
  if ok then vim.cmd('qa!') else io.stderr:write(tostring(err)); vim.cmd('cquit!') end
end, 1200)
