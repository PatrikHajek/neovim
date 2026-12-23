vim.api.nvim_buf_set_var(0, 'current_compiler', 'keyd')

vim.opt_local.makeprg = [[NO_COLOR=1 keyd check]]

vim.opt_local.errorformat = {
  [[%\s%#%tARNING: %f:%l: %m]],
  [[%\s%#%tARNING: %m]],
  [[%-G%.%#]],
}
