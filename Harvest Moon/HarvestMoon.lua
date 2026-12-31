local pixelbox=require("pixelbox_lite")
local SPR=require("sprites")
local NPC=require("npc")
local snd=require("sound")
local music=require("music")
local save=require("save")
local menu=require("menu")
local STEP_DELAY,ACT_DELAY=0.05,0.12 -- скорость анимаций (секунды на кадр)
local anim -- текущий кадр анимации или nil
local play,walk -- задаются после отрисовки
local F,W,H="/hm.dat",32,14
local TW,TH=4,3 -- размер тайла в символах (8x9 пикселей)
local S={"Spring","Summer","Fall","Winter"}
local U,O={250,500},{"turnip","potato","tomato"}
local C={turnip={"Turnip",20,60,3,"T","0",{Spring=1,Fall=1}},potato={"Potato",35,110,4,"P","4",{Spring=1}},tomato={"Tomato",50,150,5,"O","e",{Summer=1}}}
local st={d=1,s=1,w="Sun",m=120,e=20,lv=1,sd={4,1,0},hv={0,0,0},eg=0,ce=1,fc=0,sv=0,wt=10,mw=10,tl=1,si=1,x=6,y=5,dx=1,dy=0,msg="WASD/Click Space I C Q. Village: east",t={}}
local loaded,from=save.load(F)
local choice
local quiet=loaded and (loaded.mute or loaded.nomusic) -- настройки из сохранения
parallel.waitForAny(function() choice=menu.title(loaded~=nil) end,
function() music.run(function() return 5,false,quiet end) end)
if choice=="quit" then term.setCursorPos(1,1) return end
if choice=="new" and loaded then
save.write(F..".old",loaded) -- прошлую игру можно вернуть
for _,p in ipairs({F,F..".tmp",F..".bak"}) do if fs.exists(p) then fs.delete(p) end end
loaded=nil
end
if loaded then st=loaded if from~=F then st.msg="Save restored from "..from end end
local function int(v,lo,hi,def) -- целое число в пределах, иначе значение по умолчанию
if type(v)~="number" or v~=v then return def end
return math.max(lo,math.min(hi,math.floor(v)))
end
local function list(v,def) -- три неотрицательных числа
local t=type(v)=="table" and v or {}
return {int(t[1],0,1e9,def[1]),int(t[2],0,1e9,def[2]),int(t[3],0,1e9,def[3])}
end
for k,r in pairs({d={1,10,1},s={1,4,1},m={0,1e9,120},e={0,20,20},lv={1,3,1},eg={0,1e9,0},ce={0,1e9,0},
sv={0,1e9,0},wt={0,28,10},tl={1,5,1},si={1,3,1},x={1,32,6},y={1,14,5},dx={-1,1,1},dy={-1,1,0}}) do
st[k]=int(st[k],r[1],r[2],r[3])
end
st.mw=({10,18,28})[st.lv] st.wt=math.min(st.wt,st.mw)
st.sd,st.hv=list(st.sd,{4,1,0}),list(st.hv,{0,0,0})
if st.w~="Rain" and st.w~="Snow" then st.w="Sun" end
if type(st.msg)~="string" then st.msg="Welcome back" end
for _,k in ipairs({"tm","n","feed","ml","hi","fc"}) do
if st[k]~=nil then st[k]=int(st[k],0,1e9,nil) end
end
for _,k in ipairs({"fr","an","t"}) do if type(st[k])~="table" then st[k]={} end end
if st.home then st.rx,st.ry,st.ex=int(st.rx,2,8,4),int(st.ry,2,4,4),int(st.ex,3,4,3) end
if st.place=="village" then st.vx,st.vy=int(st.vx,2,27,2),int(st.vy,2,11,6) else st.place=nil end
st.tm,st.n,st.fr=st.tm or 360,st.n or 0,st.fr or {} -- время в минутах, номер дня, дружба
st.an=st.an or {}
st.feed=st.feed or (3+(st.fc or 0))
st.dog=st.dog or {fed=false,pet=false,love=0} -- домашняя собака
st.ml=st.ml or 0
st.hi=st.hi or 1
st.place=st.place or nil
for i=1,#NPC do
local f=type(st.fr[i])=="table" and st.fr[i] or {}
st.fr[i]={p=int(f.p,0,100,0),talk=int(f.talk,-1,1e9,-1),gift=int(f.gift,-1,1e9,-1),got=f.got==true,ev=int(f.ev,0,2,0)}
end
local function tick() st.tm=math.min(22*60,st.tm+3) end
local KIND={
hen={name="Hen",price=300,max=4,spr="hen",slots={{6,11},{7,12},{6,13},{8,11}}},
cow={name="Cow",price=1000,max=3,spr="cow",slots={{27,12},{28,12},{29,12}}},
}
local FEED_PRICE,MILK_PRICE=10,150
local BARN={x=27,y=10} -- 4x3 тайла
local function inBarn(x,y) return x>=BARN.x and x<=BARN.x+3 and y>=BARN.y and y<=BARN.y+2 end
local function animalCount(kind) local n=0 for _,a in ipairs(st.an) do if a.kind==kind then n=n+1 end end return n end
local function addAnimal(kind)
local slot=animalCount(kind)+1
st.an[#st.an+1]={kind=kind,slot=slot,love=20,fed=false,pet=false,ready=false}
end
do -- отбрасываем записи без вида, места в загонах раздаём заново
local old=st.an
st.an={}
for _,a in pairs(old) do
local kind=type(a)=="table" and KIND[a.kind] and a.kind
if kind and animalCount(kind)<KIND[kind].max then
addAnimal(kind)
local new=st.an[#st.an]
new.love,new.fed,new.pet,new.ready=int(a.love,0,100,20),a.fed==true,a.pet==true,a.ready==true
end
end
end
local function animalAt(x,y)
for _,a in ipairs(st.an) do
local p=KIND[a.kind].slots[a.slot]
if p[1]==x and p[2]==y then return a end
end
end
if #st.an==0 then -- новая игра или старое сохранение без животных
addAnimal("hen")
local waiting=st.ce or 1
st.an[1].ready=waiting>0
st.eg=st.eg+math.max(0,waiting-1)
end
snd.muted=st.mute or false
if inBarn(st.x,st.y) or animalAt(st.x,st.y) then st.x,st.y=6,5 end
local function care(a)
local k=KIND[a.kind]
if a.ready then
local n=a.love>=60 and 2 or 1
a.ready=false
play("get",a.kind=="hen" and "egg" or "i_milk")
if a.kind=="hen" then st.eg=st.eg+n st.msg="Got "..n.." egg(s)" else st.ml=st.ml+n st.msg="Got "..n.." milk" end
elseif not a.fed then
if st.feed<1 then st.msg="No feed! Buy at the ranch" return end
play("feed") st.feed,a.fed=st.feed-1,true st.msg=k.name.." fed. Feed left: "..st.feed
elseif not a.pet then
play("pet") a.pet,a.love=true,math.min(100,a.love+5) st.msg="You pet the "..k.name:lower()..". <3 "..a.love
else st.msg=k.name.." is happy. Love "..a.love end
end
local function animalsDay()
local hungry=0
for _,a in ipairs(st.an) do
if a.fed then a.ready,a.love=true,math.min(100,a.love+3) else a.love,hungry=math.max(0,a.love-10),hungry+1 end
a.fed,a.pet=false,false
end
return hungry
end
local function kindAt(x,y)
return x<=5 and x>=2 and y<=4 and y>=2 and "H" or x==6 and y==3 and "S" or x<=5 and x>=2 and y>=11 and y<=13 and "K" or x>=25 and x<=29 and y>=3 and y<=6 and "~" or nil
end
local fresh=next(st.t)==nil -- новая игра: разбрасываем камни и сорняки
for y=1,H do
if type(st.t[y])~="table" then st.t[y]={} end
for x=1,W do
local p,k=st.t[y][x],kindAt(x,y)
if type(p)~="table" then
local r=fresh and not k and x>=9 and x<=23 and y>=3 and y<=12 and math.random(100) or 99
p={db=r<=8 and "o" or r<=18 and ","}
end
local c=int(p.c,0,3,0)
st.t[y][x]={k=k,db=(p.db=="o" or p.db==",") and p.db or false,tl=p.tl==true,wt=p.wt==true,c=c,st=c>0 and int(p.st,0,5,0) or 0}
end
end
local dirty,saved=false,0 -- есть ли несохранённые изменения и когда писали
local function sv()
saved=os.clock()
if save.write(F,st) then dirty=false else st.msg="SAVE FAILED! Check disk space" end
end
local function ok(x,y) return x>=1 and x<=W and y>=1 and y<=H end
local function bg() return st.hv[1]+st.hv[2]+st.hv[3]+st.eg+st.ml end
local function at(x,y,c,s) term.setCursorPos(x,y) term.setTextColor(c) term.write(s) end
local ROOM={
"#WKCFTW#",
"B.......",
"b....d.P",
"P...tt..",
"...M....",
}
local RW,RH=#ROOM[1],#ROOM
local VW_,VH_=28,12
local ROAD_Y=8 -- дорога с фермы в деревню
local function farmRoad(x,y) return y==ROAD_Y and x>=24 end
local village,doors={},{}
for y=1,VH_ do village[y]={} for x=1,VW_ do
village[y][x]=(y==1 or y==VH_ or x==1 or x==VW_) and "#" or "."
end end
local function put(c,x1,y1,x2,y2) for y=y1,y2 or y1 do for x=x1,x2 or x1 do village[y][x]=c end end end
put("~",19,1,20,VH_)
put("=",1,6,27,6) put("=",5,11,27,11) put("=",13,7,13,10)
put("H",19,6,20,6) put("H",19,11,20,11)
put("*",2,8,4,9) put("*",15,8,17,8) put("*",26,3,27,4)
put("f",2,10,4,10) put("f",26,8,27,8)
put("L",8,7) put("L",18,7) put("L",21,5)
put("O",15,9) put("b",17,9) put("s",2,5)
put("#",2,2) put("#",7,2) put("#",18,2) put("#",26,9)
local function seedShop() end -- задаются ниже, вместе с экраном магазина
local function toolShop() end
local function ranchShop() end
local talk -- окно диалога задаётся ниже
local FEST={{5,"Flower Festival"},{7,"Animal Contest"},{9,"Harvest Festival"},{8,"Star Night"}}
local function festival() local f=FEST[st.s] if f[1]==st.d then return f[2] end end
local function npcSpot(i)
if i==1 and st.married then return end -- Анна живёт у нас
local k=st.tm<660 and 1 or st.tm<960 and 2 or st.tm<1200 and 3
if festival() and st.tm<1200 then k=2 end
if not k or st.w=="Rain" then return end -- дома
local sp=NPC[i].spots[k]
local x,y=sp[1],sp[2]
for _,dx in ipairs({0,1,-1}) do -- не вставать на игрока
local c=village[y][x+dx]
if (c=="." or c=="=" or c=="*" or c=="H") and not (st.vx==x+dx and st.vy==y) then return x+dx,y end
end
end
local function npcAt(x,y)
for i=1,#NPC do local nx,ny=npcSpot(i) if nx==x and ny==y then return i end end
end
local BUILDINGS={
{x=22,y=8,spr="shop",sign="hen",open=function() ranchShop() end},
{x=3,y=3,spr="shop",sign="i_seed_turnip",open=function() seedShop() end},
{x=9,y=3,spr="shop",sign="i_hoe",open=function() toolShop() end},
{x=14,y=3,spr="home1",npc=1},
{x=22,y=3,spr="home2",npc=2},
{x=8,y=8,spr="home1",npc=3},
}
for _,b in ipairs(BUILDINGS) do
put("X",b.x,b.y,b.x+3,b.y+2)
doors[(b.x+1)..":"..(b.y+2)]=b
doors[(b.x+2)..":"..(b.y+2)]=b
end
local function buildingAt(x,y)
for _,b in ipairs(BUILDINGS) do if x>=b.x and x<=b.x+3 and y>=b.y and y<=b.y+2 then return b end end
end
local function visit(b)
if b.open then b.open()
elseif b.npc==1 and st.married then st.msg="Anna lives with you now"
elseif npcSpot(b.npc) then st.msg="Nobody home. "..NPC[b.npc].name.." is out."
else talk(b.npc) end
end
local function vill(x,y) return village[y] and village[y][x] end
local function room(x,y) if x>=1 and x<=RW and y>=1 and y<=RH then if st.married and x==2 and y==3 then return "A" end return ROOM[y]:sub(x,x) end end
local function pos_of()
if st.home then return st.rx,st.ry end
if st.place=="village" then return st.vx,st.vy end
return st.x,st.y
end
local function enter() snd.play("door") st.home,st.rx,st.ry,st.dx,st.dy,st.msg=true,4,4,0,-1,"Home sweet home" end
local function leave() snd.play("door") st.home,st.dx,st.dy,st.msg=false,0,1,"Outside" st.x,st.y=st.ex or 3,5 end
local ORCH={{"Apple tree",400,3,120,{Summer=1,Fall=1}},{"Cherry tree",600,3,170,{Spring=1,Summer=1}},{"Beehive",800,2,150,{Spring=1,Summer=1,Fall=1}}}
local SLOTS={{9,2},{11,2},{13,2},{15,2},{17,2},{19,2}}
st.orch=st.orch or {}
local function treeAt(x,y)
for i,o in ipairs(st.orch) do local p=SLOTS[i] if p[1]==x and p[2]==y then return o end end
end
local function walkable(x,y)
if st.home then local c=room(x,y) return c=="." or c=="M" end
if st.place=="village" then local c=vill(x,y) return (c=="." or c=="=" or c=="H" or c=="*") and not npcAt(x,y) end
return ok(x,y) and not st.t[y][x].k and not st.t[y][x].db and not inBarn(x,y) and not animalAt(x,y) and not treeAt(x,y)
end
local function move(dx,dy)
local ox,oy=pos_of()
local home,place=st.home,st.place
st.dx,st.dy=dx,dy
local px,py=pos_of()
local x,y=px+dx,py+dy
if not st.home and dy==-1 and y==4 and (x==3 or x==4) then st.ex=x enter() return end
if st.place=="village" and not st.home and dy==-1 and doors[x..":"..y] then visit(doors[x..":"..y]) return end
if not walkable(x,y) then return end
tick()
if st.home then st.rx,st.ry=x,y if room(x,y)=="M" then leave() end
elseif st.place=="village" then
st.vx,st.vy=x,y
if x==1 and dx==-1 then st.place,st.x,st.y,st.msg=nil,W-1,ROAD_Y,"Back to the farm" end
else
st.x,st.y=x,y
if x==W and y==ROAD_Y and dx==1 then st.place,st.vx,st.vy,st.msg="village",2,6,"Village" end
end
if st.home==home and st.place==place then walk(ox,oy,pos_of()) end
end
local function day()
st.tm,st.n=360,st.n+1
st.d=st.d+1 if st.d>10 then st.d,st.s=1,st.s%4+1 end
local sn,en=S[st.s],st.sv
st.m,st.sv,st.e=st.m+en,0,20
local hungry=animalsDay()
for _,o in ipairs(st.orch) do if ORCH[o.k][5][sn] then o.t=math.min(ORCH[o.k][3],o.t+1) else o.t=0 end end
if festival() then st.w="Sun" end
if st.married then st.feed,st.wt=st.feed+1,st.mw end
st.dog.fed,st.dog.pet=false,false
snd.morning()
if sn=="Winter" then st.w=math.random(100)<=60 and "Snow" or "Sun"
else st.w=math.random(100)<=30 and "Rain" or "Sun" end
for y=1,H do for x=1,W do local p=st.t[y][x]
if p.c>0 then local ci=C[O[p.c]]
if not ci[7][sn] then p.c,p.st,p.db=0,0,"," elseif p.wt and p.st<ci[4] then p.st=p.st+1 end
end
p.wt=st.w=="Rain" and p.tl
end end
st.msg=sn.." D"..st.d.." "..st.w.." +"..en.."G"..(hungry>0 and " Hungry animals: "..hungry or "")
for _,m in ipairs(NPC) do if m.bday[1]==st.s and m.bday[2]==st.d then st.msg=m.name.."'s birthday today!" end end
if festival() then st.msg="Today: "..festival().."! Visit the village" end
sv()
end
local FISH={{"Carp",30,60,30},{"Perch",60,27,30},{"Trout",120,6,30},{"Catfish",250,5,8},{"Golden Carp",1000,2,2}}
st.fish=st.fish or {0,0,0,0,0}
local function fishCount() local n=0 for i=1,#FISH do n=n+st.fish[i] end return n end
local function hooked(t)
local id,kept,hit=os.startTimer(t),{},false
while true do
local e={os.pullEvent()}
if e[1]=="timer" and e[2]==id then break end
if (e[1]=="key" and not e[3]) or e[1]=="mouse_click" or e[1]=="monitor_touch" then hit=true os.cancelTimer(id) break end
if e[1]=="timer" then kept[#kept+1]=e end
end
for _,e in ipairs(kept) do os.queueEvent(table.unpack(e)) end
return hit
end
local function say(text) local w=term.getSize() term.setBackgroundColor(colors.white) at(1,1,colors.black,(text..string.rep(" ",w)):sub(1,w)) end
local function fishing(place)
if st.e<1 then st.msg="Too tired. Go to bed" return end
st.e=st.e-1
say("Casting... wait for !")
if hooked(1+math.random()*3) then st.msg="Too early! The fish fled" return end
say("!!! PRESS NOW !!!") snd.play("coin")
if not hooked(1) then st.msg="It got away..." return end
local col=place=="pond" and 3 or 4
local r,sum=math.random(100),0
for i,f in ipairs(FISH) do
sum=sum+f[col]
if r<=sum then
st.fish[i]=st.fish[i]+1
st.msg=(i>=4 and "RARE! " or "Caught ")..f[1].." ("..f[2].."G)"
return
end
end
end
local function use()
local tx,ty,sn=st.x+st.dx,st.y+st.dy,S[st.s]
tick()
if st.home then
local c=room(st.rx+st.dx,st.ry+st.dy)
if c=="B" or c=="b" then return day()
elseif c=="C" then
local t={sn.." "..st.d.."/10 Fest:"..FEST[st.s][1].." Bdays:"}
for _,m in ipairs(NPC) do t[#t+1]=m.name.." "..S[m.bday[1]]:sub(1,3)..m.bday[2] end
st.msg=table.concat(t," ")
elseif c=="A" then talk(1)
elseif c=="T" then st.msg="TV: today is "..st.w
elseif c=="W" then st.msg=st.w=="Sun" and "Nice weather" or st.w.." outside"
elseif c=="P" then st.msg="A nice plant"
elseif c=="K" then st.msg="Farming books"
elseif c=="F" then st.msg="The fire is warm"
elseif c=="d" then
local p=st.dog
if not p.fed and st.feed>0 then
play("feed") st.feed,p.fed,p.love=st.feed-1,true,math.min(100,p.love+2)
st.msg="Dog fed. Feed left: "..st.feed
elseif not p.pet then
play("pet") p.pet,p.love=true,math.min(100,p.love+5) st.msg="Woof! <3 "..p.love
elseif not p.fed then st.msg="Dog is hungry. Buy feed"
else st.msg="Dog is happy. Love "..p.love end
end
return
end
if st.place=="village" then
local x,y=st.vx+st.dx,st.vy+st.dy
local c=vill(x,y)
local who=npcAt(x,y)
if who then talk(who)
elseif c=="X" then visit(buildingAt(x,y))
elseif c=="~" and st.rod and sn~="Winter" and (st.tl~=2 or st.wt>=st.mw) then fishing("river")
elseif c=="O" or c=="~" then
if c=="~" and sn=="Winter" then st.msg="Frozen" else play("fill") st.wt,st.msg=st.mw,"Refilled" end
elseif c=="s" then st.msg="< Farm | Seeds, Tools, Homes >"
elseif c=="b" then st.msg="A quiet bench" end
return
end
if not ok(tx,ty) then return end
local p=st.t[ty][tx]
local o=treeAt(tx,ty)
if o then
local q=ORCH[o.k]
if o.t>=q[3] then o.t=0 st.sv=st.sv+q[4] play("ship") st.msg=q[1]..": shipped +"..q[4].."G"
elseif q[5][sn] then st.msg=q[1]..": ready in "..(q[3]-o.t).." day(s)"
else st.msg=q[1].." rests this season" end
return
end
local beast=animalAt(tx,ty)
if beast then return care(beast) end
if inBarn(tx,ty) then st.msg="Barn: "..animalCount("cow").."/3 cows" return end
if p.k=="H" then st.ex=(tx==4) and 4 or 3 return enter()
elseif p.k=="~" and st.rod and sn~="Winter" and (st.tl~=2 or st.wt>=st.mw) then return fishing("pond")
elseif p.k=="~" then if sn~="Winter" then play("fill") end st.wt=sn=="Winter" and st.wt or st.mw st.msg=sn=="Winter" and "Frozen" or "Refilled" return
elseif p.k=="K" then st.msg="Coop: "..animalCount("hen").."/4 hens. Care for them outside" return
elseif p.k=="S" then
local only=st.tl==5 and st.hi -- в руках урожай: сдаём только его
local n,v=0,0
if st.tl==5 then play("ship") elseif bg()+fishCount()>0 then snd.play("coin") end
for i=1,3 do if not only or only==i then n,v,st.hv[i]=n+st.hv[i],v+st.hv[i]*C[O[i]][3],0 end end
if not only or only==4 then n,v,st.eg=n+st.eg,v+st.eg*80,0 end
if not only or only==5 then n,v,st.ml=n+st.ml,v+st.ml*MILK_PRICE,0 end
if not only then for i,f in ipairs(FISH) do n,v,st.fish[i]=n+st.fish[i],v+st.fish[i]*f[2],0 end end
if only then st.tl=4 end
st.sv=st.sv+v st.msg="Ship "..n.." (+"..v.."G)" return end
if st.tl<=2 then
local hit,e,w,note={},st.e,st.wt,nil
for i=1,st.lv do
local x,y=st.x+st.dx*i,st.y+st.dy*i
local q=ok(x,y) and st.t[y][x]
if not q or q.k or inBarn(x,y) or animalAt(x,y) then break end
if e<1 then note="Tired -> H" break end
if st.tl==1 and not treeAt(x,y) and (q.db or (sn~="Winter" and q.c==0 and not q.tl and not farmRoad(x,y))) then
e=e-1 hit[#hit+1]={x=x,y=y,q=q}
elseif st.tl==2 and q.tl and not q.wt then
if w<1 then note="No water -> ~" break end
e,w=e-1,w-1 hit[#hit+1]={x=x,y=y,q=q}
end
end
if #hit>0 then play(st.tl==1 and "hoe" or "water",hit) end
for _,h in ipairs(hit) do
local q=h.q
if st.tl==2 then q.wt=true elseif q.db then q.db=nil else q.tl,q.wt=true,st.w=="Rain" end
end
st.e,st.wt=e,w
if note then st.msg=note end
elseif st.tl==3 then
local ci=C[O[st.si]]
if not p.db and p.tl and p.c==0 and ci[7][sn] and st.sd[st.si]>0 then play("seed") p.c,p.st,st.sd[st.si],st.msg=st.si,0,st.sd[st.si]-1,"Planted "..ci[1] else st.msg="Cant plant" end
elseif st.tl==4 and p.c>0 and p.st>=C[O[p.c]][4] then play("get",O[p.c]) st.hv[p.c],p.c,p.st,st.msg=st.hv[p.c]+1,0,0,"Picked" end
end
local function cmd(k)
local ci=C[O[st.si]]
if k=="m" then
st.mute=not st.mute snd.muted=st.mute
st.msg=st.mute and "Sound off" or snd.available() and "Sound on" or "No speaker attached"
elseif k=="n" then
st.nomusic=not st.nomusic st.msg=st.nomusic and "Music off" or "Music on"
elseif k=="c" then st.si=st.si%3+1 st.msg="Seed:"..C[O[st.si]][1]
end
end
math.randomseed(os.epoch("utc"))
local D={[keys.w]={0,-1},[keys.up]={0,-1},[keys.s]={0,1},[keys.down]={0,1},[keys.a]={-1,0},[keys.left]={-1,0},[keys.d]={1,0},[keys.right]={1,0}}
local SHADE={["."]=colors.white,[","]=colors.lightGray,["+"]=colors.gray,["#"]=colors.black,["*"]=colors.yellow}
local PAL={[colors.white]=0xE0F8D0,[colors.lightGray]=0x88C070,[colors.gray]=0x346856,[colors.black]=0x081820,[colors.yellow]=0xF8E070,[colors.lightBlue]=0x3878C0,[colors.cyan]=0x98C0F0,[colors.brown]=0x7A4A24,[colors.orange]=0xD89048}
local native=term.current()
local nw,nh=native.getSize()
local screen=window.create(native,1,1,nw,nh)
term.redirect(screen)
local old={}
for c,hex in pairs(PAL) do old[c]={term.getPaletteColor(c)} term.setPaletteColor(c,hex) end
local tw,th=term.getSize()
local VW,VH=math.min(W,math.floor(tw/TW)),math.min(H,math.max(1,math.floor((th-1-(tw>=45 and 3 or tw>=36 and 4 or 6))/TH)))
local OX,OY=math.floor((tw-VW*TW)/2)+1,2
local win=window.create(term.current(),OX,OY,VW*TW,VH*TH)
local box=pixelbox.new(win,colors.white)
local camx,camy=1,1
local function draw(spr,px,py,flip)
for j,row in ipairs(spr) do
local y=py+j
if y>=1 and y<=box.height then
local n=#row
for i=1,n do
local k=flip and n-i+1 or i
local col=SHADE[row:sub(k,k)]
local x=px+i
if col and x>=1 and x<=box.width then box.canvas[y][x]=col end
end
end
end
end
local function ground(p,winter,x,y)
if p.tl then return p.wt and SPR.wet or SPR.soil end
if winter then return SPR.snow end
return (x*7+y*3)%5<2 and SPR.grass or SPR.grass2
end
local steps=0
local function focus() -- где сейчас рисовать героя (дробные клетки во время шага)
if anim and anim.x then return anim.x,anim.y end
return pos_of()
end
local function toPixels(x,y)
return 2*math.floor((x-camx)*TW+0.5),3*math.floor((y-camy)*TH+0.5)
end
local function drawHero()
local side=st.dy==0
local step=anim and anim.step
local spr=st.dy==1 and (step and SPR.down2 or SPR.down) or st.dy==-1 and (step and SPR.up2 or SPR.up)
or (step and SPR.left2 or SPR.left)
local flip=st.dx==1
if not side then flip=step and steps%2==1 or false end -- чередуем ноги
local px,py=toPixels(focus())
if anim and anim.lunge then px,py=px+st.dx*2,py+st.dy*3 end
draw(spr,px,py-3,flip) -- герой выше клетки на один символ
for _,f in ipairs(anim and anim.fx or {}) do
local x,y=toPixels(f.x,f.y)
draw(SPR[f.spr],x+(f.ox or 0),y+(f.oy or 0),f.flip)
end
end
local weather,lampOn -- определяются ниже, но нужны уже при отрисовке деревни
local function renderRoom()
local function cam(p,size,view)
if size<=view then return 1-math.floor((view-size)/2) end
return math.max(1,math.min(size-view+1,p-math.floor(view/2)))
end
local fx,fy=focus()
camx,camy=cam(fx,RW,VW),cam(fy,RH,VH)
local pos=toPixels
box:clear(colors.black)
local WALL={["#"]=SPR.wall,W=SPR.window,C=SPR.calendar,K=SPR.shelf,F=SPR.fire}
for y=1,RH do for x=1,RW do
draw(WALL[room(x,y)] or SPR.floor,pos(x,y))
end end
local OBJ={B=SPR.bed,T=SPR.tv,P=SPR.plant,M=SPR.mat,d=SPR.dog}
draw(SPR.rug,pos(3,3))
local tableDone=false
for y=1,RH do for x=1,RW do
local c=room(x,y)
if OBJ[c] then draw(OBJ[c],pos(x,y))
elseif c=="t" and not tableDone then tableDone=true draw(SPR.table,pos(x,y)) end
end end
if st.married then local ax,ay=pos(2,3) draw(SPR.anna_big,ax,ay-3) end
if st.dog.pet then draw(SPR.heart,pos(6,2)) end
drawHero()
box:render()
end
local talking=false -- в диалоге камера выше, чтобы окно не закрывало собеседника
local function renderVillage()
local winter=S[st.s]=="Winter"
local fx,fy=focus()
camx=math.max(1,math.min(VW_-VW+1,fx-math.floor(VW/2)))
camy=math.max(1,math.min(VH_-VH+1,fy-(talking and 1 or 3))) -- видно крыши и вывески
local pos=toPixels
local OBJ={["#"]="tree",f="fence",["*"]="flower",L="lamp",O="well",b="bench",s="sign"}
box:clear(colors.white)
local x0,y0=math.floor(camx),math.floor(camy)
for y=y0,math.min(VH_,y0+VH) do for x=x0,math.min(VW_,x0+VW) do
local c=village[y][x]
local px,py=pos(x,y)
if c=="~" then draw(winter and SPR.ice or SPR.water,px,py)
elseif c=="H" then draw(SPR.bridge,px,py)
elseif c=="=" then draw(SPR.road,px,py)
else
draw(winter and SPR.snow or (x*7+y*3)%5<2 and SPR.grass or SPR.grass2,px,py)
if OBJ[c] then draw(c=="L" and st.tm>=1080 and lampOn or SPR[OBJ[c]],px,py) end
end
end end
for _,b in ipairs(BUILDINGS) do
local px,py=pos(b.x,b.y)
draw(SPR[b.spr],px,py)
if b.sign then draw(SPR.board,px+10,py+3) draw(SPR[b.sign],px+12,py+3) end
end
if festival() then -- флажки над дорогой
for x=2,27,3 do local px,py=pos(x,ROAD_Y-1) if vill(x,ROAD_Y-1)=="." then draw(SPR.flags,px,py) end end
end
for i=1,#NPC do
local x,y=npcSpot(i)
if x then
local nx,ny=pos(x,y)
local big=SPR[NPC[i].sprite.."_big"]
if big then draw(big,nx,ny-3) else draw(SPR[NPC[i].sprite],nx,ny) end
end
end
drawHero()
weather()
box:render()
end
local LIGHT={{360,1,.82,.78},{540,1,1,1},{960,1,1,1},{1110,1,.76,.55},{1200,.7,.62,.82},{1260,.55,.6,.85}}
local function period()
return st.tm<540 and "Morning" or st.tm<1020 and "Day" or st.tm<1200 and "Evening" or "Night"
end
local function daylight()
local a=LIGHT[1]
for _,b in ipairs(LIGHT) do
if st.tm<=b[1] then
local k=b[1]>a[1] and (st.tm-a[1])/(b[1]-a[1]) or 0
return a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k,a[4]+(b[4]-a[4])*k
end
a=b
end
return a[2],a[3],a[4]
end
local lit
local function light()
local r,g,b=daylight()
if st.w=="Rain" then r,g,b=r*.75,g*.8,b*.92 end -- пасмурно
if st.home and st.tm>=1020 then r,g,b=1,.86,.66 end -- вечером дома горит лампа
local key=r..":"..g..":"..b
if key==lit then return end
lit=key
for c,hex in pairs(PAL) do
local cr,cg,cb=math.floor(hex/65536),math.floor(hex/256)%256,hex%256
if c~=colors.yellow then cr,cg,cb=cr*r,cg*g,cb*b end -- фонари не темнеют
term.setPaletteColor(c,cr/255,cg/255,cb/255)
end
end
lampOn={}
for j,row in ipairs(SPR.lamp) do lampOn[j]=row:gsub("%.","*") end
local function dot(x,y,col)
if x>=1 and x<=box.width and y>=1 and y<=box.height then box.canvas[y][x]=col end
end
weather=function()
local w,h=box.width,box.height
local t=math.floor(os.clock()*7) -- кадр анимации
local count=math.floor(w*h/160)
if st.w=="Rain" then -- косые капли
for i=1,count do
local x,y=(i*37-t*2)%w+1,(i*53+t*7)%h+1
dot(x+1,y,colors.lightBlue) dot(x+1,y+1,colors.lightBlue) dot(x,y+2,colors.lightBlue)
end
elseif st.w=="Snow" then -- медленные снежинки, покачиваются
for i=1,count do
local x,y=(i*41+math.floor(math.sin((t+i*3)/4)*3))%w+1,(i*59+t*(1+i%2))%h+1
dot(x,y,colors.cyan) dot(x+1,y,colors.cyan)
end
elseif st.tm<1080 then -- солнечно: бабочки весной и летом, листья осенью
local fall=st.s==3
for i=1,(st.s==4 and 0 or fall and 8 or 3) do
local x=(i*67+(fall and t or math.floor(t/2))+math.floor(math.sin((t+i*5)/3)*4))%w+1
local y=(i*31+(fall and t*2 or math.floor(math.sin((t+i*9)/5)*6)))%h+1
local col=fall and colors.gray or colors.yellow
dot(x,y,col) dot(x+1,y+((not fall and t%2==0) and -1 or 0),col)
end
end
end
local function render()
light()
if st.home then return renderRoom() end
if st.place=="village" then return renderVillage() end
local winter=S[st.s]=="Winter"
local fx,fy=focus()
camx=math.max(1,math.min(W-VW+1,fx-math.floor(VW/2)))
camy=math.max(1,math.min(H-VH+1,fy-math.floor(VH/2)))
local pos=toPixels
local x0,y0=math.floor(camx),math.floor(camy)
for y=y0,math.min(H,y0+VH) do for x=x0,math.min(W,x0+VW) do
local p=st.t[y][x]
local px,py=pos(x,y)
if p.k=="~" then draw(winter and SPR.ice or SPR.water,px,py)
else
draw(ground(p,winter,x,y),px,py)
if farmRoad(x,y) and not p.tl then draw(SPR.road,px,py) end
if p.k=="S" then draw(SPR.bin,px,py)
elseif p.db then draw(p.db=="o" and SPR.stone or SPR.weed,px,py)
elseif p.c>0 then
local q=C[O[p.c]]
draw(p.st>=q[4] and SPR[O[p.c]] or p.st>=math.ceil(q[4]/2) and SPR.bush or p.st>0 and SPR.sprout or SPR.seed,px,py)
end
end
end end
draw(SPR.house,pos(2,2))
draw(SPR.coop,pos(2,11))
draw(SPR.barn,pos(BARN.x,BARN.y))
for _,a in ipairs(st.an) do
local slot=KIND[a.kind].slots[a.slot]
local px,py=pos(slot[1],slot[2])
if a.ready then -- зелёная подложка: есть яйцо или молоко
local mat={} for j=1,9 do mat[j]=",,,,,,,," end draw(mat,px,py)
end
if a.kind=="cow" then draw(SPR.cow_farm,px,py-3)
else draw(SPR[KIND[a.kind].spr],px,py) end
end
for i,o in ipairs(st.orch) do
local px,py=pos(SLOTS[i][1],SLOTS[i][2])
local ripe=o.t>=ORCH[o.k][3]
if o.k==3 then draw(SPR.hive,px,py) if ripe then draw(SPR.heart,px,py-9) end
else draw(ripe and SPR.fruit or SPR.tree,px,py) end
end
local r=st.tl<=2 and st.lv or 1
for i=1,anim and 0 or r do
local x,y=st.x+st.dx*i,st.y+st.dy*i
if ok(x,y) then
local px,py=pos(x,y)
local c=(st.t[y][x].wt or st.t[y][x].k=="~") and "." or "#"
local corner,side={c..c},{c}
for _,dx in ipairs({0,6}) do for _,dy in ipairs({0,8}) do draw(corner,px+dx,py+dy) end end
for _,dx in ipairs({0,7}) do for _,dy in ipairs({1,7}) do draw(side,px+dx,py+dy) end end
end
end
drawHero()
weather()
box:render()
end
local function wait(t)
local id,kept=os.startTimer(t),{}
while true do
local e={os.pullEventRaw()}
if e[1]=="timer" and e[2]==id then break
elseif e[1]=="terminate" then error("Terminated",0)
elseif e[1]~="timer" and not (e[1]=="key" and e[3]) then kept[#kept+1]=e end -- автоповтор не копим
end
for _,e in ipairs(kept) do os.queueEvent(table.unpack(e)) end
end
local function frame(f,delay) anim=f screen.setVisible(false) render() screen.setVisible(true) wait(delay) anim=nil end
local function surface(x,y)
if st.home then return "step_wood" end
local winter=S[st.s]=="Winter"
if st.place=="village" then
local c=vill(x,y)
if c=="H" then return "step_wood" elseif c=="=" then return "step_dirt" end
else
local p=st.t[y][x]
if p.tl or farmRoad(x,y) then return "step_dirt" end
end
return winter and "step_snow" or "step_grass"
end
walk=function(ox,oy,nx,ny)
steps=steps+1
snd.play(surface(nx,ny))
for i=1,2 do
frame({x=ox+(nx-ox)*i/3,y=oy+(ny-oy)*i/3,step=true},STEP_DELAY)
end
end
play=function(kind,data)
local hx,hy=pos_of()
local tx,ty=hx+st.dx,hy+st.dy
local right=st.dx==1
local function on(spr,ox,oy,x,y) return {spr=spr,x=x or tx,y=y or ty,ox=ox,oy=oy} end
local function above(spr,oy) return on(spr,0,oy or -9,hx,hy) end
local function show(fx,lunge) frame({fx=fx,lunge=lunge},ACT_DELAY) end
local function each(spr,oy)
local t={} for _,h in ipairs(data) do t[#t+1]=on(spr,0,oy or 0,h.x,h.y) end
return t
end
if kind=="hoe" then
local raised=on("i_hoe",right and -4 or 4,-9,hx,hy) raised.flip=right
show({raised})
local down=on("i_hoe",0,-3) down.flip=right
snd.play("hoe")
show({down},true)
show(each("dirt"),true)
elseif kind=="water" then
local function can() -- сбоку от героя, чтобы не закрывать его
local c=st.dx==0 and on("i_can",8,0,hx,hy) or on("i_can",-st.dx*2,-6)
c.flip=st.dx==-1 return c
end
show({can()})
snd.play("water")
for _,spr in ipairs({"drops","drops2"}) do
local fx=each(spr) table.insert(fx,1,can()) show(fx,true)
end
elseif kind=="seed" then
snd.play("plant")
show({above("i_seed_"..O[st.si])})
show({on("seed",0,-6)},true)
show({on("seed",0,0)},true)
elseif kind=="get" then
snd.play(data=="egg" and "egg" or data=="i_milk" and "milk" or "harvest")
show({},true)
show({above(data,-6)})
show({above(data,-9)}) wait(ACT_DELAY)
elseif kind=="feed" then
snd.play("feed")
show({above("i_feed")})
show({on("i_feed",0,0)},true)
wait(ACT_DELAY)
elseif kind=="pet" then
local beast=animalAt(tx,ty)
snd.play(beast and beast.kind or "happy")
show({on("heart",0,-6)},true)
show({on("heart",0,-9)})
show({on("heart",0,-6)},true)
elseif kind=="fill" then
snd.play("fill")
show({on("i_can",0,-3)},true)
show({on("drops",0,-6),on("i_can",0,-3)},true)
show({above("i_can")})
elseif kind=="ship" then
local index=st.hi or 1
local item=({"turnip","potato","tomato","egg","i_milk"})[index]
local amount=index==4 and st.eg or index==5 and st.ml or (st.hv[index] or 0)
if item and amount>0 then
snd.play("coin")
show({above(item)}) show({on(item,0,-9)},true) show({on(item,0,-3)},true)
end
end
end
local TOOLS={"1:Hoe","2:H2O","3:Seed","4:Pick"}
local buttons={} -- кликабельные надписи
local function button(x,y,col,label,fn)
if x>1 and x+#label-1>tw then x,y=1,y+1 end -- не помещается: на новую строку
at(x,y,col,label)
buttons[#buttons+1]={x=x,y=y,w=#label,fn=fn}
return x+#label+1,y
end
local bagwin=window.create(term.current(),1,1,tw,th)
local bagbox=pixelbox.new(bagwin,colors.black)
local function seed(i) return {name=C[O[i]][1],icon="i_seed_"..O[i],count=function() return st.sd[i] end,
info=C[O[i]][1].." seeds. Buy: "..C[O[i]][2].."G",pick=function() st.tl,st.si=3,i end} end
local function stock(i) if i==4 then return st.eg elseif i==5 then return st.ml end return st.hv[i] end
local function produce(i,name,icon,price)
local function count() return stock(i) end
return {name=name,icon=icon,count=count,info=name..". Sells for "..price.."G",
pick=function() if count()<1 then return "You have no "..name end st.tl,st.hi=5,i end}
end
local BAG={
{label="Tools",
{name="Hoe",icon="i_hoe",label=function() return "Lv."..st.lv end,info="Tills soil, clears weeds and rocks",pick=function() st.tl=1 end},
{name="Can",icon="i_can",label=function() return st.wt.."/"..st.mw end,info="Waters tilled soil. Refill at pond",pick=function() st.tl=2 end},
{name="Pick",icon="i_hand",label=function() return "" end,info="Picks ripe crops",pick=function() st.tl=4 end}},
{label="Seeds",seed(1),seed(2),seed(3)},
{label="Crops",produce(1,"Turnip","i_turnip",C.turnip[3]),produce(2,"Potato","i_potato",C.potato[3]),
produce(3,"Tomato","i_tomato",C.tomato[3])},
{label="Ranch",produce(4,"Egg","egg",80),produce(5,"Milk","i_milk",MILK_PRICE),
{name="Feed",icon="i_feed",count=function() return st.feed end,info="Animal feed. Face an animal, Space",
pick=function() return "Just face an animal and press Space" end}},
}
local function held()
if st.tl==1 then return 1,1 elseif st.tl==2 then return 1,2 elseif st.tl==4 then return 1,3
elseif st.tl==3 then return 2,math.max(1,math.min(3,st.si or 1)) end
st.hi=math.max(1,math.min(5,st.hi or 1))
if st.hi>3 then return 4,st.hi-3 end
return 3,st.hi
end
local function holding()
local r,c=held()
local it=BAG[r][c]
return it.name..(it.count and " x"..it.count() or "")
end
local function slotPos(r,c) return c*11-1,2+(r-1)*4 end
local function center(x,y,col,text) at(x+3-math.floor(#text/2),y,col,text) end
local function drawBag(cr,cc,note)
screen.setVisible(false)
local view=box box=bagbox
box:clear(colors.black)
for r,row in ipairs(BAG) do for c,it in ipairs(row) do
local x,y=slotPos(r,c)
local px,py=(x-1)*2,(y-1)*3
local sel=r==cr and c==cc
local fill={} for j=1,9 do fill[j]=string.rep(sel and "." or ",",12) end
draw(fill,px,py)
if sel then local bar={} for j=1,9 do bar[j]="#" end draw(bar,px+1,py) draw(bar,px+10,py) end
draw(SPR[it.icon],px+2,py)
end end
box:render()
box=view
term.setBackgroundColor(colors.black)
at(2,1,colors.white,"BACKPACK")
at(tw-8,1,colors.lightGray,"[I:close]")
local hr,hc=held()
for r,row in ipairs(BAG) do
at(1,2+(r-1)*4+1,colors.lightGray,row.label)
for c,it in ipairs(row) do
local x,y=slotPos(r,c)
local n=it.count and it.count()
local text=it.name.." "..(n and "x"..n or it.label())
if r==hr and c==hc then text="*"..text end
center(x,y+3,(r==cr and c==cc) and colors.white or n==0 and colors.gray or colors.lightGray,text)
end
end
at(1,th-1,colors.white,note or BAG[cr][cc].info)
at(1,th,colors.lightGray,"Arrows/WASD, Space=take, *=in hand")
screen.setVisible(true)
end
local function openBag()
local cr,cc=held()
local note
local function take()
note=BAG[cr][cc].pick()
if not note then st.msg="In hand: "..holding() return true end
end
while true do
drawBag(cr,cc,note)
local ev,a,b,c=os.pullEvent()
if ev=="key" then
note=nil
if D[a] then
cr=math.max(1,math.min(#BAG,cr+D[a][2]))
cc=math.max(1,math.min(#BAG[cr],cc+D[a][1]))
elseif a==keys.space or a==keys.enter then if take() then return end
elseif a==keys.i or a==keys.tab or a==keys.q then return end
elseif ev=="mouse_click" and a==1 then
if c==1 and b>=tw-8 then return end
for r,row in ipairs(BAG) do for i in ipairs(row) do
local x,y=slotPos(r,i)
if b>=x-1 and b<x+8 and c>=y and c<=y+3 then cr,cc=r,i if take() then return end end
end end
end
end
end
local function shop(title,items)
local cur,note=1,nil
local function buy(it) -- деньги убыли = покупка удалась
local before=st.m
local text=it.buy()
if st.m<before then snd.play("coin") sv() end
return text
end
while true do
local list=items()
screen.setVisible(false)
local view=box box=bagbox
box:clear(colors.black)
for i in ipairs(list) do
local py=(3+(i-1)*4)*3 - 3
local fill={} for j=1,9 do fill[j]=string.rep(i==cur and "." or ",",12) end
draw(fill,2,py)
draw(SPR[list[i].icon],4,py)
end
box:render()
box=view
term.setBackgroundColor(colors.black)
at(2,1,colors.white,title)
at(tw-8,1,colors.lightGray,"[Q:exit]")
at(2,2,colors.lightGray,"Money: "..st.m.."G")
for i,it in ipairs(list) do
local y=3+(i-1)*4
at(10,y,i==cur and colors.white or colors.lightGray,(i==cur and "> " or "  ")..it.name)
at(12,y+1,colors.lightGray,it.info)
end
at(1,th-1,colors.white,note or "")
at(1,th,colors.lightGray,"Up/Down, Space=buy, Q=exit")
screen.setVisible(true)
local ev,a,b,c=os.pullEvent()
if ev=="key" then
if D[a] then cur,note=math.max(1,math.min(#list,cur+D[a][2])),nil
elseif a==keys.space or a==keys.enter then note=buy(list[cur])
elseif a==keys.q or a==keys.tab then break end
elseif ev=="mouse_click" and a==1 then
if c==1 and b>=tw-8 then break end
for i in ipairs(list) do
local y=3+(i-1)*4
if c>=y and c<=y+2 then cur,note=i,buy(list[i]) end
end
end
end
st.msg="Come again!"
sv()
end
seedShop=function()
shop("SEED SHOP",function()
local list={}
for i=1,3 do
local ci=C[O[i]]
local seasons={} for _,n in ipairs(S) do if ci[7][n] then seasons[#seasons+1]=n end end
list[i]={name=ci[1].." seeds  "..ci[2].."G",info=table.concat(seasons,"/")..", have "..st.sd[i],icon="i_seed_"..O[i],
buy=function()
if st.m<ci[2] then return "Not enough money" end
st.m,st.sd[i],st.si=st.m-ci[2],st.sd[i]+1,i
return "Bought "..ci[1].." seeds"
end}
end
return list
end)
end
local function orchItem(k)
local q=ORCH[k]
return {name=q[1].."  "..q[2].."G",info="Income "..q[4].."G / "..q[3].." days",icon=k==3 and "hive" or "tree",
buy=function()
local p=SLOTS[#st.orch+1]
if not p then return "The orchard is full" end
local t=st.t[p[2]][p[1]]
if t.c>0 or (st.x==p[1] and st.y==p[2]) then return "Clear the spot at the top first" end
if st.m<q[2] then return "Not enough money" end
st.m=st.m-q[2] t.tl,t.wt,t.db=false,false,nil
st.orch[#st.orch+1]={k=k,t=0}
return "Placed at the top of your farm"
end}
end
toolShop=function()
shop("TOOL SHOP",function()
local price=U[st.lv]
return {{name=price and ("Upgrade to Lv."..(st.lv+1).."  "..price.."G") or "Tools are Lv."..st.lv.." (max)",
info="Longer hoe, bigger can",icon="i_hoe",
buy=function()
if not price then return "Nothing left to upgrade" end
if st.m<price then return "Not enough money" end
st.m,st.lv=st.m-price,st.lv+1
st.mw=st.lv==2 and 18 or 28 st.wt=st.mw
return "Tools are now Lv."..st.lv
end},
{name=st.rod and "Fishing rod (owned)" or "Fishing rod  200G",
info="Use on water. Sell fish in the bin",icon="i_rod",
buy=function()
if st.rod then return "You already have a rod" end
if st.m<200 then return "Not enough money" end
st.m,st.rod=st.m-200,true
return "Use it on the pond or river"
end},
{name="Blue Feather  1000G",info="For a proposal. 5 hearts",icon="heart",
buy=function()
if st.ring or st.married then return "You don't need another" end
if st.m<1000 then return "Not enough money" end
st.m,st.ring=st.m-1000,true
return "Give it to someone special"
end},
orchItem(#st.orch%3+1)}
end)
end
local function sn_status()
if tw<45 then -- короткая строка для pocket-компьютера и черепахи
return "D"..st.d..string.format(" %02d:%02d ",math.floor(st.tm/60),st.tm%60)..st.m.."G E"..st.e.." W"..st.wt
end
return period().." "..S[st.s].." D"..st.d..string.format(" %02d:%02d ",math.floor(st.tm/60),st.tm%60)..st.w.." "..st.m.."G E:"..st.e.." W:"..st.wt.."/"..st.mw
end
local GIFT={"turnip","potato","tomato","egg","milk"}
local function hearts(i)
local h=math.floor(st.fr[i].p/20)
return string.rep("\3",h)..string.rep("-",5-h),h
end
local function friends(p) for j=1,#NPC do st.fr[j].p=math.min(100,st.fr[j].p+p) end end
local function festAction()
if not festival() or st.fest==st.n or st.tm>=1200 then return end
if st.s==1 then return "Dance",function()
friends(5) st.e=20 return "What a dance! Everyone likes you more." end
elseif st.s==2 then
if #st.an==0 then return end
return "Enter animal",function()
local best=0 for _,a in ipairs(st.an) do best=math.max(best,a.love) end
local place,prize=3,100
if best>=60 then place,prize=1,1000 elseif best>=30 then place,prize=2,400 end
st.m=st.m+prize return "Place "..place.."! You win "..prize.."G." end
elseif st.s==3 then
if st.tl~=5 or not st.hi or st.hi>3 or st.hv[st.hi]<1 then return end
return "Enter crop",function()
local prize=C[O[st.hi]][3]*3+200
st.hv[st.hi],st.m=st.hv[st.hi]-1,st.m+prize friends(3)
return "A fine "..GIFT[st.hi].."! Prize "..prize.."G." end
end
return "Make a wish",function()
friends(5) for j=1,3 do st.sd[j]=st.sd[j]+1 end return "A shooting star! +1 of each seed." end
end
talk=function(i)
local npc,f=NPC[i],st.fr[i]
local _,h=hearts(i)
local tier=h>=4 and 3 or h>=2 and 2 or 1
local text=st.w=="Rain" and npc.rain or npc.lines[tier][(st.n+i)%#npc.lines[tier]+1]
if (st.n+i)%2==0 and st.w~="Rain" then text=npc.season[S[st.s]] end
if i==1 and st.married then text=(st.n%2==0) and "Welcome home, dear!" or "I fed everyone and filled your can." end
if st.s==npc.bday[1] and st.d==npc.bday[2] then text="It's my birthday today!" end
if festival() then
text=npc.fest[st.s]
if st.fest~=st.n and st.s==3 then text=text.." (hold a crop)" end
end
if f.talk~=st.n then f.talk,f.p=st.n,math.min(100,f.p+2) end
if f.ev<1 and f.p>=40 then f.ev,text,f.p=1,npc.events[1],f.p+5
elseif f.ev==1 and f.p>=80 then f.ev,text,f.p=2,npc.events[2],math.min(100,f.p+5) end
local cur=1
while true do
local r=npc.reward
if not f.got and f.p>=60 then
f.got=true
if r.money then st.m=st.m+r.money text=text.." "..r.text.." (+"..r.money.."G)"
else st.sd[r.seed]=st.sd[r.seed]+r.n text=text.." "..r.text.." (+"..r.n.." "..C[O[r.seed]][1].." seeds)" end
end
local opts={}
if st.tl==5 and st.hi and stock(st.hi)>0 then
local item=GIFT[st.hi]
opts[#opts+1]={label="Give "..item,fn=function()
if f.gift==st.n then text="One gift a day is plenty!" return end
local pts=npc.gifts[item]
if st.hi==4 then st.eg=st.eg-1 elseif st.hi==5 then st.ml=st.ml-1 else st.hv[st.hi]=st.hv[st.hi]-1 end
if st.s==npc.bday[1] and st.d==npc.bday[2] and pts>0 then pts=pts*3 end
f.gift,f.p=st.n,math.max(0,math.min(100,f.p+pts))
snd.play(pts>0 and "happy" or "sad")
text=pts>=15 and "WOW! I love "..item.."! Thank you!" or pts>=8 and "Oh, nice "..item..". Thanks!"
or pts>0 and "Thank you." or "Ugh... I don't like "..item.."."
end}
end
if i==1 and f.p>=100 and f.ev==2 and st.ring and not st.married then
opts[#opts+1]={label="Propose",fn=function()
st.married,st.ring=true,false snd.play("happy")
text="Yes! Let's live together!"
end}
end
local label,act=festAction()
if label then opts[#opts+1]={label=label,fn=function()
st.fest=st.n text=act() snd.play("happy")
end} end
opts[#opts+1]={label="Bye",fn=function() return true end}
cur=math.min(cur,#opts)
screen.setVisible(false)
term.setBackgroundColor(colors.black) term.clear()
at(1,1,colors.white,sn_status())
talking=true render() talking=false
term.setBackgroundColor(colors.black)
local top=th-5
for y=top,th do at(1,y,colors.white,string.rep(" ",tw)) end
at(1,top,colors.lightGray,string.rep("-",tw))
local _,hh=hearts(i)
local rank=i==1 and st.married and "Spouse" or ({"Stranger","Neighbor","Friend","Good friend","Close friend","Best friend"})[hh+1]
at(2,top+1,colors.white,npc.name.."  "..hearts(i).."  "..rank)
local line,y="",top+2
for word in text:gmatch("%S+") do
if #line+#word+1>tw-2 then at(2,y,colors.white,line) line,y=word,y+1
else line=line=="" and word or line.." "..word end
end
at(2,y,colors.white,line)
local x,pos=2,{}
for k,o in ipairs(opts) do
at(x,th,k==cur and colors.white or colors.lightGray,(k==cur and ">" or " ")..o.label)
pos[k]={x,x+#o.label} x=x+#o.label+4
end
screen.setVisible(true)
local ev,a,b,c=os.pullEvent()
local pick
if ev=="key" then
if D[a] then cur=math.max(1,math.min(#opts,cur+D[a][1]+D[a][2]))
elseif a==keys.space or a==keys.enter then pick=cur
elseif a==keys.q then break end
elseif ev=="mouse_click" and a==1 and c==th then
for k,p in ipairs(pos) do if b>=p[1] and b<=p[2] then pick=k end end
end
if pick and opts[pick].fn() then break end
end
st.msg=npc.name.."  "..hearts(i)
sv()
end
ranchShop=function()
shop("RANCH SHOP",function()
local list={}
for i,id in ipairs({"hen","cow"}) do
local k=KIND[id]
list[i]={name=k.name.."  "..k.price.."G",info=(id=="hen" and "Gives eggs" or "Gives milk")..", have "..animalCount(id).."/"..k.max,icon=k.spr,
buy=function()
if animalCount(id)>=k.max then return "No more room" end
if st.m<k.price then return "Not enough money" end
st.m=st.m-k.price addAnimal(id)
return "A new "..k.name:lower().." is at your farm!"
end}
end
list[3]={name="Feed  "..FEED_PRICE.."G",info="One meal, have "..st.feed,icon="i_feed",
buy=function()
if st.m<FEED_PRICE then return "Not enough money" end
st.m,st.feed=st.m-FEED_PRICE,st.feed+1
return "Bought feed"
end}
return list
end)
end
local function scene(box)
screen.setVisible(false)
term.setBackgroundColor(colors.black) term.clear()
at(1,1,colors.white,sn_status())
render()
box()
screen.setVisible(true)
end
local function info(title,lines)
local w=math.min(tw,30)
menu.pick(math.floor((tw-w)/2)+1,3,w,title,lines,scene)
end
local big=tw>=44 and th>=17 -- графические меню; на маленьком экране простой список
local ui={box=bagbox,screen=screen,status=sn_status}
local PAGES={
Status=function()
if big then return menu.cards(ui,"STATUS",{
{"i_turnip",st.m.."G","Shipped "..st.sv.."G"},{"heart","Energy "..st.e.."/20"},
{"i_can","Water "..st.wt.."/"..st.mw},{"i_hoe","Tools Lv."..st.lv},
{"i_hand","In hand",holding()},{"calendar",S[st.s].." day "..st.d,"Weather: "..st.w}}) end
info("STATUS",{"Money: "..st.m.."G","Shipped today: "..st.sv.."G",
"Energy: "..st.e.."/20","Water: "..st.wt.."/"..st.mw,"Tools: Lv."..st.lv,
"In hand: "..holding(),S[st.s].." day "..st.d.." of 10, "..st.w})
end,
Animals=function()
if big then
local list={}
for _,a in ipairs(st.an) do
list[#list+1]={KIND[a.kind].spr,KIND[a.kind].name.."  \3"..a.love,a.ready and "ready!" or a.fed and "fed" or "hungry"}
end
list[#list+1]={"i_feed","Feed",st.feed.." left"}
return menu.cards(ui,"ANIMALS",list)
end
local lines={}
for _,a in ipairs(st.an) do
lines[#lines+1]=KIND[a.kind].name.." <3 "..a.love..(a.ready and " ready!" or a.fed and " fed" or " hungry")
end
lines[#lines+1]="Feed left: "..st.feed
info("ANIMALS",lines)
end,
Friends=function()
if big then
local list={}
for i,n in ipairs(NPC) do list[i]={n.sprite,n.name,hearts(i)} end
return menu.cards(ui,"FRIENDS",list)
end
local lines={}
for i,n in ipairs(NPC) do lines[i]=n.name.."  "..hearts(i) end
info("FRIENDS",lines)
end,
}
local function options()
local cur=1
while true do
local sound,tune="Sound "..(st.mute and "off" or "on"),"Music "..(st.nomusic and "off" or "on")
if big then cur=menu.tiles(ui,"OPTIONS",{{label=sound,icon="tv"},{label=tune,icon="heart"},{label="Back",icon="sign"}},3,cur)
else cur=menu.pick(tw-17,2,18,"OPTIONS",{sound,tune,"Back"},scene,cur) end
if cur==1 then cmd("m") elseif cur==2 then cmd("n") else return end
end
end
local function openMenu()
local items={"Items","Status","Animals","Friends","Options","Save","Quit","Close"}
local cur=1
while true do
if big then
local tiles={}
local ICON={"i_hand","calendar","hen","heart","tv","bin","mat","sign"}
for i,label in ipairs(items) do tiles[i]={label=label,icon=ICON[i]} end
cur=menu.tiles(ui,"MENU",tiles,4,cur)
else cur=menu.pick(tw-13,2,14,"MENU",items,scene,cur) end
local item=cur and items[cur]
if item=="Items" then openBag() return
elseif PAGES[item] then PAGES[item]()
elseif item=="Options" then options()
elseif item=="Save" then
st.msg="Game saved"
sv()
return
elseif item=="Quit" then return true
else return end
end
end
local warned -- день, в который уже предупреждали
local function bedtime()
if st.tm>=22*60 then
screen.setVisible(false)
term.setBackgroundColor(colors.black) term.clear()
at(math.max(1,math.floor((tw-18)/2)+1),math.floor(th/2),colors.white,"So sleepy... Zzz")
screen.setVisible(true)
wait(1.5)
st.home,st.place,st.rx,st.ry,st.dx,st.dy=true,nil,2,2,-1,0
st.x,st.y,st.ex=3,5,3
day()
elseif st.tm>=21*60 and warned~=st.n then
warned,st.msg=st.n,"It's late! Go home to bed"
end
end
local function main()
while true do
bedtime()
local ci=C[O[st.si]]
buttons={}
if dirty and os.clock()-saved>=2 then sv() end
screen.setVisible(false)
term.setBackgroundColor(colors.black) term.clear()
at(1,1,colors.white,sn_status())
render()
local y=OY+VH*TH
local x=1
for i,n in ipairs(TOOLS) do x,y=button(x,y,st.tl==i and colors.white or colors.lightGray,(st.tl==i and ">" or " ")..n,function() st.tl=i end) end
x,y=button(x,y,st.tl==5 and colors.white or colors.lightGray,"I:Bag",openBag)
local function text(label) -- надпись без клика, с тем же переносом
x,y=button(x,y,colors.lightGray,label)
table.remove(buttons)
end
text(st.tl==5 and holding() or "Bin:"..st.sv)
x,y=1,y+1
x,y=button(x,y,colors.lightGray,"C:"..ci[1].."("..st.sd[st.si]..")",function() cmd("c") end)
text("Feed:"..st.feed)
x,y=button(x,y,colors.lightGray,st.mute and "M:off" or "M:snd",function() cmd("m") end)
x,y=button(x,y,colors.lightGray,st.nomusic and "N:off" or "N:mus",function() cmd("n") end)
button(x,y,colors.lightGray,"Menu",openMenu)
y=buttons[#buttons].y+1
at(1,y,colors.white,st.msg:sub(1,tw))
if y<th then at(1,y+1,colors.white,st.msg:sub(tw+1,tw*2)) end
screen.setVisible(true)
local ev,a,b,c=os.pullEvent()
if ev=="key" or ev=="mouse_click" then dirty=true end
if ev=="key" then
if D[a] then move(D[a][1],D[a][2])
elseif a>=keys.one and a<=keys.four then st.tl=a-keys.one+1
elseif a==keys.space then use()
elseif a==keys.i or a==keys.tab then openBag()
elseif a==keys.enter or a==keys.q then if openMenu() then break end
else cmd(keys.getName(a)) end
elseif ev=="mouse_click" and a==1 then
local quit=false
for _,bt in ipairs(buttons) do
if c==bt.y and b>=bt.x and b<bt.x+bt.w then quit=bt.fn() end
end
if quit then break end
if b>=OX and b<OX+VW*TW and c>=OY and c<OY+VH*TH then
local px,py=pos_of()
local rx,ry=camx+math.floor((b-OX)/TW)-px,camy+math.floor((c-OY)/TH)-py
if rx==0 and ry==0 then use()
else
local dx,dy=0,0
if math.abs(rx)>=math.abs(ry) then dx=rx>0 and 1 or -1 else dy=ry>0 and 1 or -1 end
if math.abs(rx)+math.abs(ry)==1 and not ((st.home or st.place=="village" or farmRoad(px+dx,py+dy)) and walkable(px+dx,py+dy)) then st.dx,st.dy=dx,dy use()
else move(dx,dy) end
end
end
end
end
end
local function playMusic()
music.run(function() return st.s,st.tm>=1200,st.mute or st.nomusic end)
end
local function ticker()
local n=0
while true do
sleep(0.15)
n=n+1
if st.w=="Rain" and not st.home and n%14==0 then snd.play("rain") end
end
end
local good,err=pcall(parallel.waitForAny,main,playMusic,ticker)
screen.setVisible(true)
for c,v in pairs(old) do term.setPaletteColor(c,table.unpack(v)) end
sv() term.redirect(native) term.setBackgroundColor(colors.black) term.clear() term.setCursorPos(1,1)
if not good then printError(err) end
