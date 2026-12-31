local SOUNDS={
step_grass={"minecraft:block.grass.step",1.2,1.0},
step_dirt ={"minecraft:block.gravel.step",1.0,1.0},
step_snow ={"minecraft:block.snow.step",1.2,1.0},
step_wood ={"minecraft:block.wood.step",1.2,1.0},
water     ={"minecraft:item.bucket.empty",0.7,1.4},
fill      ={"minecraft:item.bucket.fill",1.0,1.0},
hoe       ={"minecraft:item.hoe.till",1.0,1.0},
plant     ={"minecraft:item.crop.plant",1.0,1.0},
harvest   ={"minecraft:block.crop.break",1.5,1.0},
egg       ={"minecraft:entity.chicken.egg",1.0,1.0},
milk      ={"minecraft:entity.cow.milk",1.0,1.0},
hen       ={"minecraft:entity.chicken.ambient",1.0,1.2},
cow       ={"minecraft:entity.cow.ambient",0.7,1.0},
feed      ={"minecraft:entity.horse.eat",0.8,1.2},
rain      ={"minecraft:weather.rain",0.5,1.0},
door      ={"minecraft:block.wooden_door.open",0.8,1.0},
coin      ={"minecraft:entity.experience_orb.pickup",0.6,1.0},
happy     ={"minecraft:entity.villager.yes",0.8,1.2},
sad       ={"minecraft:entity.villager.no",0.8,1.0},
}
local sound={muted=false}
local function speaker()
if sound.muted or not peripheral then return end
return peripheral.find("speaker")
end
function sound.available() return peripheral~=nil and peripheral.find("speaker")~=nil end
function sound.play(name)
local sp,s=speaker(),SOUNDS[name]
if not (sp and s) then return false,"нет динамика или звука" end
local ok,res=pcall(sp.playSound,s[1],s[2],s[3])
return ok and res,res
end
function sound.morning()
local sp=speaker()
if not sp then return end
for _,pitch in ipairs({6,10,13}) do pcall(sp.playNote,"bell",1,pitch) end
end
return sound
