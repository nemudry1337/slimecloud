local save={}
local function read(path)
if not fs.exists(path) then return end
local f=fs.open(path,"r")
if not f then return end
local text=f.readAll()
f.close()
local ok,d=pcall(textutils.unserialize,text or "")
if not ok then return end
if type(d)=="table" and type(d.t)=="table" and type(d.m)=="number" and type(d.d)=="number" then return d end
end
function save.load(path)
for _,p in ipairs({path..".tmp",path,path..".bak"}) do
local d=read(p)
if d then return d,p end
end
if fs.exists(path) then
pcall(fs.delete,path..".broken")
pcall(fs.move,path,path..".broken")
end
end
function save.write(path,state)
return pcall(function()
local text=textutils.serialize(state,{compact=true})
local tmp,bak=path..".tmp",path..".bak"
if read(tmp) then
if fs.exists(path) then fs.delete(path) end
fs.move(tmp,path)
end
if fs.exists(tmp) then fs.delete(tmp) end
local f=assert(fs.open(tmp,"w"),"cannot open save file")
f.write(text)
f.close()
assert(read(tmp),"save check failed")
if read(path) then
if fs.exists(bak) then fs.delete(bak) end
fs.move(path,bak)
elseif fs.exists(path) then fs.delete(path) end
fs.move(tmp,path)
end)
end
return save
