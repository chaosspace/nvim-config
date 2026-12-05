return {
  "stevearc/overseer.nvim",
  cmd = { "OverseerRun", "OverseerToggle", "OverseerQuickAction" },
  opts = {},
  config = function(_, opts)
    local overseer = require("overseer")
    overseer.setup(opts)

    local templates = {
      -- TypeScript/JavaScript (使用 bun)
      {
        name = "TypeScript: Run",
        condition = { filetype = { "typescript", "typescriptreact" } },
        builder = function()
          return {
            cmd = { "bun", "run", vim.fn.expand("%") },
            name = "bun " .. vim.fn.expand("%:t"),
            cwd = vim.fn.expand("%:p:h"),
          }
        end,
      },
      {
        name = "JavaScript: Run",
        condition = { filetype = { "javascript", "javascriptreact" } },
        builder = function()
          return {
            cmd = { "bun", "run", vim.fn.expand("%") },
            name = "bun " .. vim.fn.expand("%:t"),
            cwd = vim.fn.expand("%:p:h"),
          }
        end,
      },
      {
        name = "TypeScript: Build",
        condition = { filetype = { "typescript", "typescriptreact" } },
        builder = function()
          return {
            cmd = { "bun", "build", "--bun", vim.fn.expand("%"), "-o", vim.fn.expand("%:t:r") },
            name = "bun build",
            cwd = vim.fn.expand("%:p:h"),
          }
        end,
      },
      -- Go
      {
        name = "Go: Run",
        condition = { filetype = { "go" } },
        builder = function()
          return {
            cmd = { "go", "run", "." },
            name = "go run .",
            cwd = vim.fn.getcwd(),
          }
        end,
      },
      {
        name = "Go: Build",
        condition = { filetype = { "go" } },
        builder = function()
          return {
            cmd = { "go", "build", "-o", vim.fn.expand("%:t:r"), "." },
            name = "go build",
            cwd = vim.fn.getcwd(),
          }
        end,
      },
      {
        name = "Go: Test",
        condition = { filetype = { "go" } },
        builder = function()
          return {
            cmd = { "go", "test", "./..." },
            name = "go test",
            cwd = vim.fn.getcwd(),
          }
        end,
      },
      -- Rust
      {
        name = "Rust: Run",
        condition = { filetype = { "rust" } },
        builder = function()
          return {
            cmd = { "cargo", "run" },
            name = "cargo run",
            cwd = vim.fn.getcwd(),
          }
        end,
      },
      {
        name = "Rust: Build",
        condition = { filetype = { "rust" } },
        builder = function()
          return {
            cmd = { "cargo", "build" },
            name = "cargo build",
            cwd = vim.fn.getcwd(),
          }
        end,
      },
      {
        name = "Rust: Test",
        condition = { filetype = { "rust" } },
        builder = function()
          return {
            cmd = { "cargo", "test" },
            name = "cargo test",
            cwd = vim.fn.getcwd(),
          }
        end,
      },
      -- Lua
      {
        name = "Lua: Run",
        condition = { filetype = { "lua" } },
        builder = function()
          return {
            cmd = { "lua", vim.fn.expand("%") },
            name = "lua " .. vim.fn.expand("%:t"),
            cwd = vim.fn.expand("%:p:h"),
          }
        end,
      },
    }

    for _, template in ipairs(templates) do
      overseer.register_template(template)
    end
  end,
}
