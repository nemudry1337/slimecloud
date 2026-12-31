local PITCH={g=1,a=3,h=5,C=6,D=8,E=10,F=11,G=13,A=15,B=17,c=18,d=20,e=22}
local SONGS={
{ -- Весна: лёгкая и светлая
step=0.3,lead="flute",bass="harp",
mel="E.G.c.BAG.E.D...F.A.d.cBA.G.E...E.G.c.de.d.c.A.B.A.G.F.D.C......",
low="C...G...C...g...D...a...C...g...C...E...F...a...g...g...C...G..."},
{ -- Лето: быстрая и бодрая
step=0.2,lead="xylophone",bass="bass",
mel="CEGcG.E.DFAdA.F.EGceccG.FEDCDGC.c.cBA.G.A.AGF.E.FGABcdecG.B.c...",
low="C.G.C.G.D.a.D.a.E.h.C.G.F.g.g.g.F.C.F.C.D.a.C.G.F.g.g.D.C.g.C..."},
{ -- Осень: спокойная, в миноре
step=0.4,lead="guitar",bass="bass",
mel="A...c.B.A.E.....F...A.G.E.......A...c.d.e.d.c...B.A.G.B.A.......",
low="a.......C.......D.......E.......a.......F.......g.......a......."},
{ -- Зима: редкие колокольчики
step=0.45,lead="chime",bass="harp",
mel="c...G...E...G...A...F...D.......c...e...d...B...c...G...C.......",
low="C.......C.......F.......g.......a.......g.......C.......C......."},
}
SONGS[5]={ -- заставка и главное меню
step=0.25,lead="harp",bass="bass",
mel="C.E.G.c.B.G.A...F.A.c.e.d.c.G...E.G.c.e.d.B.G...A.c.B.A.G.E.C...",
low="C...E...G...D...F...A...C...g...C...E...g...D...F...g...C...C..."}
local music={}
function music.run(state)
local season,i
while true do
local s,night,off=state()
if s~=season then season,i=s,1 end
local song=SONGS[s]
local sp=not off and peripheral.find("speaker")
if sp then
local vol=night and 0.2 or 0.4 -- ночью тише
local m,b=PITCH[song.mel:sub(i,i)],PITCH[song.low:sub(i,i)]
if m then pcall(sp.playNote,song.lead,vol,m) end
if b then pcall(sp.playNote,song.bass,vol*0.7,b) end
i=i%#song.mel+1
end
sleep(night and song.step*1.3 or song.step) -- и медленнее
end
end
music.songs=SONGS
return music
