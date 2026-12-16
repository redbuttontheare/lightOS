LARC-RAW
kernel:
 .var/kernel/krnl:
  local gelaxy_desktop = dofile("/lib/gelaxy/desktop.lua")
  
  _G.gelaxy_w = gelaxy_desktop
  _G.gelaxy = gelaxy_desktop
  
  gelaxy_desktop.createWindow("About", "/bin/about")
  gelaxy_desktop.createWindow("Shell", _G.lightos_shell)
  
  gelaxy_desktop.run()
 package.cfg:
  name=kernel
  ver=11.5
  author= The lightOS Team