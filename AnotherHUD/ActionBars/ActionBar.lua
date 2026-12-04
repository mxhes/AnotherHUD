local ADDON, ns = ...

-- Action Bars 1-8 (ns.BarList), one module each (ActionBars/Common.lua).
for i = 1, 8 do
  ns.BarModules.Common.define("bar" .. i)
end
