return {
  "nvim-telescope/telescope.nvim",
  version = "*",
  dependencies = { "nvim-lua/plenary.nvim" },
  opts = {
    defaults = {
      layout_strategy = "vertical",
      layout_config = {
        width = 0.99,
        height = 0.99,
        preview_height = 0.4,
        preview_cutoff = 0
      },
    },
    pickers = {
      find_files = {
        hidden = true,
        file_ignore_patterns = {
          ".git/.*",
        },
        mappings = {
          n = {
            ["<leader>o"] = function()
              local entry = require("telescope.actions.state").get_selected_entry()
              if not entry then
                return
              end

              local folder = vim.fn.fnamemodify(entry.path or entry.filename, ":p:h")
              local _, err = vim.ui.open(folder)
              if err then
                vim.notify(err, vim.log.levels.ERROR)
              end
            end,
          },
        },
      },
      buffers = {
        sort_lastused = true,
        mappings = {
          n = {
            ["dd"] = "delete_buffer",
          },
        },
      },
      live_grep = {
        additional_args = function(opts)
          return { "--hidden", "--glob", "!*lock.json", "--glob", "!*.lock", "--glob", "!.git", "--glob", "!.yarn" }
        end,
      },
    },
  },
  keys = function()
    local builtin = require("telescope.builtin")
    vim.keymap.set("n", "<leader>ff", builtin.find_files)
    vim.keymap.set("n", "<leader>fg", builtin.live_grep)
    vim.keymap.set("n", "<leader>fb", builtin.buffers)
    vim.keymap.set("n", "<leader>fr", builtin.resume)
    vim.keymap.set("v", "<leader>fg", "\"zy<cmd>exec 'Telescope live_grep default_text=' . escape(@z, ' ')<cr>")
  end,
}
