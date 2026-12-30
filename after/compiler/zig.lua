vim.api.nvim_buf_set_var(0, 'current_compiler', 'zig')

vim.opt_local.makeprg = 'zig build check'

vim.opt_local.errorformat = {
  [[%f:%l:%c: %trror: %m]],
  [[%-G%.%#]],
}
