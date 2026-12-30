vim.api.nvim_buf_set_var(0, 'current_compiler', 'zig_build')

vim.opt_local.makeprg = 'zig build'

vim.opt_local.errorformat = {
  [[%f:%l:%c: %trror: %m]],
  [[%-G%.%#]],
}
