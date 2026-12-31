local pixelbox=require("pixelbox_lite")
local SPR=require("sprites")
local menu={}
local SHADE={["."]=colors.white,[","]=colors.lightGray,["+"]=colors.gray,["#"]=colors.black}
local function text(x,y,fg,bg,s)
term.setCursorPos(x,y) term.setTextColor(fg) term.setBackgroundColor(bg) term.write(s)
end
local function center(x,y,w,fg,bg,s)
s=s:sub(1,w)
text(x+math.floor((w-#s)/2),y,fg,bg,s)
end
local function fill(box,px,py,w,h,col)
for y=math.max(1,py),math.min(box.height,py+h-1) do
for x=math.max(1,px),math.min(box.width,px+w-1) do box.canvas[y][x]=col end
end
end
local function cells(box,x,y,w,h,col) fill(box,(x-1)*2+1,(y-1)*3+1,w*2,h*3,col) end
local function sprite(box,spr,px,py)
for j,row in ipairs(spr) do
for i=1,#row do
local col=SHADE[row:sub(i,i)]
if col then fill(box,px+i-1,py+j-1,1,1,col) end
end
end
end
local function frame(box,x,y,w,h)
cells(box,x,y,w,h,colors.brown)
local px,py,pw,ph=(x-1)*2+1,(y-1)*3+1,w*2,h*3
fill(box,px+1,py+1,pw-2,ph-2,colors.orange)
cells(box,x+1,y+1,w-2,h-2,colors.white)
for _,c in ipairs({{px,py},{px+pw-1,py},{px,py+ph-1},{px+pw-1,py+ph-1}}) do fill(box,c[1],c[2],1,1,colors.black) end
end
menu.cells,menu.sprite,menu.frame,menu.fill=cells,sprite,frame,fill
local function meadow(box,w,h)
box:clear(colors.lightGray)
for y=5,box.height-2,7 do
for x=3+(y%14),box.width-3,13 do fill(box,x,y,1,2,colors.gray) fill(box,x+2,y+1,1,1,colors.gray) end
end
cells(box,1,1,w,1,colors.brown)
end
function menu.tiles(ui,title,items,cols,cur)
cur=cur or 1
local TW_,TH_=10,5
while true do
local w,h=term.getSize()
cols=math.min(cols,#items)
local rows=math.ceil(#items/cols)
local pw,ph=cols*TW_+2,rows*TH_+2
local x,y=math.floor((w-pw)/2)+1,math.max(2,math.floor((h-ph)/2)+1)
local box=ui.box
ui.screen.setVisible(false)
meadow(box,w,h)
frame(box,x,y,pw,ph)
local places={}
for i,it in ipairs(items) do
local tx,ty=x+1+((i-1)%cols)*TW_,y+1+math.floor((i-1)/cols)*TH_
places[i]={tx,ty}
if i==cur then
cells(box,tx,ty,TW_,TH_,colors.yellow)
local px,py=(tx-1)*2+1,(ty-1)*3+1
for _,c in ipairs({{0,0,4,1},{0,0,1,4},{16,0,4,1},{19,0,1,4},{0,14,4,1},{0,11,1,4},{16,14,4,1},{19,11,1,4}}) do
fill(box,px+c[1],py+c[2],c[3],c[4],colors.brown)
end
end
sprite(box,SPR[it.icon],(tx+2)*2+1,ty*3-1)
end
box:render()
text(2,1,colors.white,colors.brown,ui.status():sub(1,w-2))
center(x,y,pw,colors.white,colors.brown," "..title.." ")
for i,it in ipairs(items) do
center(places[i][1],places[i][2]+4,TW_,colors.black,i==cur and colors.yellow or colors.white,it.label)
end
center(1,h,w,colors.black,colors.lightGray,"Arrows, Space=OK, Q=back")
term.setBackgroundColor(colors.black)
ui.screen.setVisible(true)
local ev,a,b,c=os.pullEvent()
if ev=="key" then
if a==keys.left or a==keys.a then cur=(cur-2)%#items+1
elseif a==keys.right or a==keys.d then cur=cur%#items+1
elseif a==keys.up or a==keys.w then if cur>cols then cur=cur-cols end
elseif a==keys.down or a==keys.s then cur=math.min(#items,cur+cols)
elseif a==keys.space or a==keys.enter then return cur
elseif a==keys.q or a==keys.tab or a==keys.backspace then return end
elseif ev=="mouse_click" and a==1 then
for i,p in ipairs(places) do
if b>=p[1] and b<p[1]+TW_ and c>=p[2] and c<p[2]+TH_ then return i end
end
if b<x or b>=x+pw or c<y or c>=y+ph then return end
end
end
end
function menu.cards(ui,title,list)
while true do
local w,h=term.getSize()
local cols=#list>3 and 2 or 1
local cw,rows=24,math.ceil(#list/cols)
local pw,ph=cols*cw+2,rows*3+2
local x,y=math.floor((w-pw)/2)+1,math.max(2,math.floor((h-ph)/2)+1)
local box=ui.box
ui.screen.setVisible(false)
meadow(box,w,h)
frame(box,x,y,pw,ph)
local places={}
for i,it in ipairs(list) do
local cx,cy=x+1+((i-1)%cols)*cw,y+1+math.floor((i-1)/cols)*3
places[i]={cx,cy}
sprite(box,SPR[it[1]],(cx-1)*2+1,(cy-1)*3+1)
end
box:render()
text(2,1,colors.white,colors.brown,ui.status():sub(1,w-2))
center(x,y,pw,colors.white,colors.brown," "..title.." ")
for i,it in ipairs(list) do
local p=places[i]
text(p[1]+5,p[2],colors.black,colors.white,it[2]:sub(1,cw-5))
text(p[1]+5,p[2]+1,colors.gray,colors.white,(it[3] or ""):sub(1,cw-5))
end
center(1,h,w,colors.black,colors.lightGray,"Space / Q = back")
term.setBackgroundColor(colors.black)
ui.screen.setVisible(true)
local ev,a=os.pullEvent()
if ev=="mouse_click" or ev=="key" and (a==keys.space or a==keys.enter or a==keys.q or a==keys.tab or a==keys.backspace) then return end
end
end
local function at(x,y,fg,bg,s) text(x,y,fg,bg,s) end
function menu.box(x,y,w,title,lines,cur)
local edge="+"..string.rep("-",w-2).."+"
at(x,y,colors.black,colors.white,edge)
if title then at(x+2,y,colors.black,colors.white," "..title.." ") end
for i,s in ipairs(lines) do
local text=((cur==i and "> " or "  ")..s..string.rep(" ",w)):sub(1,w-2)
at(x,y+i,colors.black,colors.white,"|"..text.."|")
end
at(x,y+#lines+1,colors.black,colors.white,edge)
term.setBackgroundColor(colors.black)
end
function menu.pick(x,y,w,title,lines,redraw,cur)
cur=cur or 1
while true do
redraw(function() menu.box(x,y,w,title,lines,cur) end)
local ev,a,b,c=os.pullEvent()
if ev=="key" then
if a==keys.up or a==keys.w then cur=(cur-2)%#lines+1
elseif a==keys.down or a==keys.s then cur=cur%#lines+1
elseif a==keys.space or a==keys.enter then return cur
elseif a==keys.q or a==keys.tab or a==keys.backspace then return end
elseif ev=="mouse_click" and a==1 then
local i=c-y
if b>=x and b<x+w and i>=1 and i<=#lines then return i end
return
end
end
end
local FONT={
H={"#...#","#...#","#...#","#####","#...#","#...#","#...#"},
A={".###.","#...#","#...#","#####","#...#","#...#","#...#"},
R={"####.","#...#","#...#","####.","#.#..","#..#.","#...#"},
V={"#...#","#...#","#...#","#...#","#...#",".#.#.","..#.."},
E={"#####","#....","#....","####.","#....","#....","#####"},
S={".####","#....","#....",".###.","....#","....#","####."},
T={"#####","..#..","..#..","..#..","..#..","..#..","..#.."},
M={"#...#","##.##","#.#.#","#.#.#","#...#","#...#","#...#"},
O={".###.","#...#","#...#","#...#","#...#","#...#",".###."},
N={"#...#","##..#","##..#","#.#.#","#..##","#..##","#...#"},
}
local function word(box,s,py,k,col,off,dx)
local px=math.floor((box.width-(#s*6-1)*k)/2)+1+(dx or 0)
for i=1,#s do
for j,row in ipairs(FONT[s:sub(i,i)]) do
for n=1,5 do
if row:sub(n,n)=="#" then fill(box,px+((i-1)*6+n-1)*k+off,py+(j-1)*k+off,k,k,col) end
end
end
end
end
local function landscape(box,h,ground)
box:clear(colors.lightBlue)
local W,H=box.width,box.height
local function disc(cx,cy,r,col)
for y=-r,r do local d=math.floor(math.sqrt(r*r-y*y)) fill(box,cx-d,cy+y,d*2+1,1,col) end
end
disc(W-10,ground-13,5,colors.yellow)
for x=1,W do -- холмы
local top=ground-7+math.floor(math.sin(x/11)*4)
fill(box,x,top,1,H-top+1,colors.lime)
end
fill(box,1,ground+2,W,H,colors.green)
for y=ground+6,H,5 do for x=2+y%3,W,6 do fill(box,x,y,2,1,colors.lime) end end
end
function menu.title(hasSave)
local w,h=term.getSize()
local native=term.current()
local win=window.create(native,1,1,w,h)
local box=pixelbox.new(win,colors.black)
local pal={white=0xFFF6DC,lightGray=0xE0A868,gray=0x8A5A3C,black=0x2A1C18,brown=0x7A4A24,orange=0xD89048,
lightBlue=0x8CD0F0,yellow=0xFFD848,lime=0x88C850,green=0x4C9040,red=0xC03830}
local old={}
for name,hex in pairs(pal) do
local c=colors[name]
old[c]={term.getPaletteColor(c)}
term.setPaletteColor(c,hex) win.setPaletteColor(c,hex)
end
local items=hasSave and {"Continue","New Game","Quit"} or {"New Game","Quit"}
local k=(w>=44 and h>=18) and 2 or 1
local bh=#items+2
local by=h-bh
local ground=(by-1)*3
local cur,confirm,result=1,false,nil
while not result do
local list=confirm and {"No, keep it","Yes, erase"} or items
win.setVisible(false)
local back=term.redirect(win)
landscape(box,h,ground)
for _,l in ipairs({{"HARVEST",3,colors.white},{"MOON",3+8*k,colors.yellow}}) do
for _,o in ipairs({{-1,0},{1,0},{0,-1},{0,1},{2,2},{1,1}}) do -- тёмный контур и тень
word(box,l[1],l[2]+o[2],k,colors.black,0,o[1])
end
word(box,l[1],l[2],k,l[3],0)
end
if w>=44 then
sprite(box,SPR.house,1,ground-6)
sprite(box,SPR.cow,box.width-22,ground+4)
sprite(box,SPR.hen,box.width-11,ground+10)
end
local bx=math.floor((w-18)/2)+1
frame(box,bx,by,18,bh)
cells(box,bx+1,by+cur,16,1,colors.yellow)
box:render()
for i,s in ipairs(list) do
center(bx+1,by+i,16,colors.black,i==cur and colors.yellow or colors.white,i==cur and "> "..s.." <" or s)
end
if confirm then center(bx,by,18,colors.white,colors.brown," Erase save? ") end
term.redirect(back)
win.setVisible(true)
local ev,a,b,c=os.pullEvent()
local pick
if ev=="key" then
if a==keys.up or a==keys.w then cur=(cur-2)%#list+1
elseif a==keys.down or a==keys.s then cur=cur%#list+1
elseif a==keys.space or a==keys.enter then pick=cur
elseif a==keys.q and confirm then confirm,cur=false,1 end
elseif ev=="mouse_click" and a==1 and b>=bx and b<bx+18 and c>by and c<=by+#list then pick=c-by end
if pick then
if confirm then
if pick==2 then result="new" else confirm,cur=false,1 end
elseif items[pick]=="Continue" then result="continue"
elseif items[pick]=="Quit" then result="quit"
elseif hasSave then confirm,cur=true,1
else result="new" end
end
end
for c,v in pairs(old) do term.setPaletteColor(c,table.unpack(v)) end
term.setBackgroundColor(colors.black) term.clear()
return result
end
return menu
