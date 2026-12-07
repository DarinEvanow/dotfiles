-- LazyVim's git pickers run git in Neovim's cwd, which fails ("Command failed")
-- when nvim is started outside a repo (e.g. ~/workspace). Run them in the
-- current buffer's git root instead.
return {
  {
    "folke/snacks.nvim",
    keys = {
      {
        "<leader>gd",
        function()
          Snacks.picker.git_diff({ cwd = LazyVim.root.git() })
        end,
        desc = "Git Diff (hunks)",
      },
      {
        "<leader>gD",
        function()
          Snacks.picker.git_diff({ cwd = LazyVim.root.git(), base = "origin", group = true })
        end,
        desc = "Git Diff (origin)",
      },
      {
        "<leader>gs",
        function()
          Snacks.picker.git_status({ cwd = LazyVim.root.git() })
        end,
        desc = "Git Status",
      },
      {
        "<leader>gS",
        function()
          Snacks.picker.git_stash({ cwd = LazyVim.root.git() })
        end,
        desc = "Git Stash",
      },
    },
  },
}
