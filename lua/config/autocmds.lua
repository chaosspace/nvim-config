local function augroup(name)
  return vim.api.nvim_create_augroup("lazyvim_" .. name, { clear = true })
end

local rustfmt_running = {}

-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup("highlight_yank"),
  callback = function()
    (vim.hl or vim.highlight).on_yank()
  end,
})

-- 不在 VimResized 时强制均分，保留手动调整；需要均分时使用 <leader>se。

-- Shared indentation overrides
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("common_indent"),
  pattern = { "python", "javascript", "javascriptreact", "typescript", "typescriptreact", "lua", "json", "rust", "css", "scss", "html" },
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.softtabstop = 2
    vim.bo.tabstop = 2
    vim.bo.expandtab = true
  end,
})

-- Rust format after save with tab_spaces=2 without blocking the write.
vim.api.nvim_create_autocmd("BufWritePost", {
  group = augroup("rust_format"),
  pattern = "*.rs",
  callback = function(event)
    if vim.fn.executable("rustfmt") == 0 then return end
    local buf = event.buf
    if rustfmt_running[buf] then return end
    local file = vim.api.nvim_buf_get_name(buf)
    if file == "" then return end

    local changedtick = vim.api.nvim_buf_get_changedtick(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local content = table.concat(lines, "\n") .. "\n"

    rustfmt_running[buf] = true
    vim.system({ "rustfmt", "--config", "tab_spaces=2", "--emit", "stdout" }, {
      stdin = content,
      text = true,
    }, vim.schedule_wrap(function(result)
      rustfmt_running[buf] = nil
      if result.code ~= 0 or not result.stdout or result.stdout == content then return end
      if not vim.api.nvim_buf_is_valid(buf) then return end
      if vim.api.nvim_buf_get_changedtick(buf) ~= changedtick or vim.bo[buf].modified then return end

      local view
      if buf == vim.api.nvim_get_current_buf() then
        view = vim.fn.winsaveview()
      end

      local new_lines = vim.split(result.stdout:gsub("\n$", ""), "\n")
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, new_lines)
      vim.api.nvim_buf_call(buf, function()
        vim.cmd("silent noautocmd write")
      end)

      if view and buf == vim.api.nvim_get_current_buf() then
        vim.fn.winrestview(view)
      end
    end))
  end,
})

-- Auto create dir when saving a file, in case some intermediate directory does not exist
vim.api.nvim_create_autocmd({ "BufWritePre" }, {
  group = augroup("auto_create_dir"),
  callback = function(event)
    if event.match:match("^%w%w+:[\\/][\\/]") then
      return
    end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = augroup("lsp_attach"),
  callback = function(event)
    -- 默认关闭 inlay hints，用 <leader>th 切换
    vim.lsp.inlay_hint.enable(false, { bufnr = event.buf })

    local map = function(keys, func, desc, mode)
      mode = mode or "n"
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
    end

    local function telescope_or(picker, fallback)
      return function()
        local ok, builtin = pcall(require, "telescope.builtin")
        if ok and builtin[picker] then
          builtin[picker]()
        elseif fallback then
          fallback()
        end
      end
    end

    map('<leader>rn', vim.lsp.buf.rename, "Rename")
    map('<leader>ca', vim.lsp.buf.code_action, "Code Action", { "n", "v" })
    map('gd', vim.lsp.buf.definition, "Go to Definition")
    map('gri', vim.lsp.buf.implementation, "Go to Implementation")
    map('grt', vim.lsp.buf.type_definition, "Go to Type Definition")
    map('grr', telescope_or("lsp_references", vim.lsp.buf.references), "References")
    map('<leader>fs', telescope_or("lsp_document_symbols", vim.lsp.buf.document_symbol), "Document Symbols")
    map('<leader>fS', telescope_or("lsp_dynamic_workspace_symbols", vim.lsp.buf.workspace_symbol), "Workspace Symbols")
    map('<leader>th', function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }), { bufnr = event.buf })
    end, "Toggle Inlay Hints")

    -- 原生 LSP 同词高亮：光标停留时高亮当前文件内所有同名引用
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method("textDocument/documentHighlight", event.buf) then
      local highlight_group = vim.api.nvim_create_augroup("lsp_document_highlight_" .. event.buf, { clear = true })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buffer = event.buf,
        group = highlight_group,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        buffer = event.buf,
        group = highlight_group,
        callback = vim.lsp.buf.clear_references,
      })
      vim.api.nvim_create_autocmd("LspDetach", {
        buffer = event.buf,
        group = highlight_group,
        callback = function(detach_event)
          vim.lsp.buf.clear_references()
          pcall(vim.api.nvim_del_augroup_by_name, "lsp_document_highlight_" .. detach_event.buf)
        end,
      })
    end
  end,
})
