-- THOOM: порт для CC: Tweaked
-- Оригинал (Thumby, MicroPython): @SunnyChowTheGuy, обложка @AyreGuitar,
-- на основе 3D MAZE от 3DSage.
-- Управление: стрелки/WASD, Space (или Shift, Z) = кнопка A / стрейф, Q = выход

-- ===== графика =====
local S = {}
S.BG={162,69,170,5,162,85,162,245,186,245,170,221,186,125,174,223,171,127,190,255,187,127,255,255,187,255,255,255,187,127,187,255,171,255,255,255,187,127,175,255,171,87,171,159,171,87,171,223,139,87,171,31,171,23,171,85,11,69,171,21,171,7,170,65,130,85,162,213,162,81,170,193,186,255,250,255,186,117,186,221,168,253,168,249,170,127,174,255,170,119,170,223,170,103,170,253,170,117,234,245,170,241,232,245,170,245,234,249,170,245,232,253,184,245,234,253,170,245,234,253,186,244,250,253,186,247,234,253,170,247,234,253,170,247,234,253,186,255,250,253,186,253,250,253,253,235,253,183,253,235,252,247,252,235,252,183,252,235,252,247,253,235,252,183,252,235,252,247,252,235,252,183,252,235,252,247,253,235,253,183,253,235,253,247,253,235,253,183,253,235,252,247,252,235,252,183,252,235,252,247,252,235,252,183,252,235,252,247,252,235,252,183,253,235,253,247,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255}
S.NormWall={0,0,228,238,238,238,238,238,238,238,228,0,0,228,238,238,238,238,238,238,238,228,0,0,0,0,2,2,2,2,2,2,2,2,2,0,0,2,2,2,2,2,2,2,2,2,0,0}
S.DoorWall={0,254,254,254,0,0,254,2,2,2,2,2,2,2,6,198,6,254,0,0,254,254,254,0,0,3,3,3,0,0,15,8,8,8,8,8,8,8,8,8,8,15,0,0,3,3,3,0}
S.IconWall={0,254,248,248,250,242,2,6,230,52,112,248,248,112,52,230,6,2,242,250,248,248,254,0,0,3,3,3,3,3,3,0,0,3,7,3,3,7,3,0,0,3,3,3,3,3,3,0}
S.IconWall2={0,254,248,248,250,242,2,6,246,148,184,248,248,184,148,246,6,2,242,250,248,248,254,0,0,3,3,3,3,3,2,0,0,5,11,9,9,11,5,0,0,2,3,3,3,3,3,0}
S.IconWallB={0,15,8,8,26,242,2,2,250,212,228,252,252,228,212,250,2,2,242,26,8,8,15,0,0,0,0,0,0,3,14,0,0,5,8,8,8,8,5,0,0,14,3,0,0,0,0,0}
S.IconWallD={15,15,59,33,41,233,13,5,229,245,113,240,248,56,116,230,6,2,242,26,8,8,15,15,0,0,0,0,0,7,12,0,3,6,2,7,7,7,7,3,0,12,7,0,0,0,0,0}
S.DangerWall={0,0,254,254,254,0,0,254,254,254,254,0,0,254,254,254,254,0,0,254,254,254,0,0,6,6,2,0,0,4,6,6,2,0,0,4,6,6,2,0,0,4,6,6,2,0,0,4}
S.HexoWall={112,112,112,112,36,142,142,142,142,142,36,112,112,112,112,112,36,142,142,142,142,142,36,112,0,0,0,0,1,3,3,3,3,3,1,0,0,0,0,0,1,3,3,3,3,3,1,0}
S.BrickWall={224,224,238,14,14,238,238,238,224,224,238,14,14,238,238,238,224,224,238,14,14,238,238,238,0,0,14,14,14,14,14,14,0,0,14,14,14,14,14,14,0,0,14,14,14,14,14,14}
S.SpecialWall={0,0,158,158,158,0,0,254,0,254,254,194,226,254,254,0,254,0,0,158,158,158,0,0,0,0,3,3,3,0,0,15,0,7,3,1,1,3,7,0,15,0,0,3,3,3,0,0}
S.Title={255,1,1,129,193,1,1,1,1,1,193,129,1,1,255,1,1,1,1,1,63,63,63,1,1,1,1,1,253,3,1,1,1,1,193,193,193,1,1,1,1,3,255,3,1,1,1,1,193,193,193,1,1,1,1,3,253,1,1,1,1,1,15,63,7,1,1,1,1,1,253,255,255,254,255,255,255,0,192,224,240,0,255,255,255,254,255,0,240,224,192,0,248,248,248,0,248,252,254,0,255,0,254,252,248,0,255,255,255,0,0,0,0,0,255,0,0,0,0,0,255,255,255,0,248,252,254,0,255,0,254,252,248,0,224,192,128,0,0,0,0,0,255,255,255,255,255,255,255,0,255,255,255,0,255,255,255,255,255,0,63,31,143,192,239,255,255,0,63,31,143,192,239,240,231,207,159,62,125,251,247,224,127,62,28,128,255,128,28,62,127,224,247,251,125,62,159,207,231,240,239,192,143,31,63,0,248,195,248,0,255,254,252,0,255,255,255,255,255,255,239,192,227,241,248,252,254,255,255,255,254,252,254,255,255,255,255,255,254,252,254,255,255,255,255,255,255,255,127,63,62,60,57,56,124,254,255,255,255,255,255,254,252,248,249,252,254,255,255,255,255,255,255,255,255,255,254,252,255,255,251,240,231,207,159,128,191,255,255,226,226,250,248,248,255,226,226,250,224,228,255,241,224,234,234,234,255,232,232,234,226,226,255,232,232,234,226,226,255,224,192,159,159,149,159,138,192,224,255,232,232,234,226,226,255,254,254,224,224,254,238,231,243,249,250,224,225,255,226,226,250,224,228,255,254,254,224,224,254,254}
S.shotgun={112,12,2,1,1,1,2,124,2,1,1,1,2,12,112}
S.shotgunM={112,124,126,127,127,127,126,124,126,127,127,127,126,124,112}
S.shotgun_idle={124,70,195,129,129,3,7,5,9,9,17,19,50,38,36,100,76,200,136,152,16,48,32,32,96,64,64,192,128,128,128,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,15,24,22,54,44,108,88,88,48,48,96,96,96,64,65,1,1,3,2,2,4,4,8,8,16,17,17,49,3,2,18,22,52,36,4,12,40,104,88,80,48,96}
S.shotgun_idleM={124,126,255,255,255,255,255,255,255,255,255,255,254,254,252,252,252,248,248,248,240,240,224,224,224,192,192,192,128,128,128,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,15,31,31,63,63,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,126,126,126,124,124,124,124,120,120,120,112,112,96}
S.shotgun_blast={0,0,0,0,0,0,0,0,32,64,0,0,0,0,236,0,0,0,0,0,0,32,32,36,36,44,36,184,120,126,250,255,255,244,248,112,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0}
S.shotgun_blastM={0,0,0,0,0,0,0,48,96,224,192,128,192,240,255,192,0,0,32,32,32,50,50,118,126,254,254,254,255,255,255,255,255,255,254,124,0,0,0,0,0,0,0,0,1,0,1,1,1,1,0,0,0,0}
S.shotgun_reload={0,0,0,0,0,0,128,224,112,144,224,240,240,120,28,14,134,206,156,120,112,0,0,0,0,0,0,0,128,240,254,255,255,255,255,255,127,118,48,56,57,27,25,29,12,32,126,124,48,0,0,6,7,7,6,6,6,6,6,4,4,4,0,0,0,0,0,0,0,0,0,0,0,0,0}
S.shotgun_reloadM={0,0,0,192,224,240,248,248,248,248,248,248,252,254,255,255,255,255,255,252,252,248,0,0,0,0,128,248,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,127,127,255,255,254,252,120,6,7,7,7,7,7,7,7,7,7,7,7,7,1,0,0,0,0,0,0,0,0,0,0,0}
S.imp32={22,32,{0,0,0,0,0,0,0,0,224,44,60,44,228,0,0,0,0,0,0,0,0,0,0,0,96,56,30,15,15,14,253,186,202,186,189,254,15,15,15,28,56,192,0,0,0,0,4,0,0,0,0,60,191,249,7,7,1,191,62,0,0,0,2,1,0,0,0,0,0,0,0,0,0,0,0,3,0,0,0,15,0,0,0,0,0,0,0,0},{0,0,128,128,0,128,128,248,252,254,254,254,254,252,128,128,128,128,64,0,0,0,32,224,252,254,63,31,31,255,255,255,255,255,255,255,255,31,31,63,252,248,192,32,0,15,15,12,0,0,60,255,255,255,255,15,255,255,255,126,0,14,15,3,1,0,0,0,0,0,0,0,0,32,55,31,63,32,31,31,15,0,0,0,0,0,0,0}}
S.imp24={16,24,{0,0,128,192,224,128,124,76,124,128,224,192,128,0,0,0,0,3,0,0,0,243,123,59,127,243,0,0,0,3,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0},{0,144,224,224,240,252,254,254,254,252,240,224,224,144,0,0,127,111,3,1,243,255,255,127,255,255,243,1,99,127,31,0,0,0,0,0,67,127,127,64,3,63,31,0,0,0,0,0}}
S.imp18={14,18,{127,23,143,183,183,96,238,224,119,183,175,23,127,255,248,240,255,255,225,12,51,251,12,129,243,240,252,255,3,3,3,3,3,0,0,3,2,3,3,3,3,3},{128,232,112,120,120,255,255,255,248,120,112,232,128,0,7,15,0,0,30,255,207,7,255,126,12,15,3,0,0,0,0,0,0,3,3,0,1,0,0,0,0,0}}
S.imp14={10,14,{0,32,16,8,176,246,176,8,16,0,0,0,0,0,3,0,0,0,0,0},{224,240,56,252,255,255,255,252,56,240,1,1,0,7,63,1,15,3,0,1}}
S.imp10={8,10,{207,211,8,206,62,200,147,199,3,3,0,1,2,2,3,3},{48,60,255,255,255,255,124,56,0,0,3,3,1,1,0,0}}
S.imp6={5,6,{51,4,30,36,59},{12,63,63,31,12}}
S.imp32B={22,32,{0,0,0,0,0,0,0,0,0,128,128,224,192,192,192,192,0,0,0,0,0,0,0,0,128,128,192,64,32,32,48,2,241,231,7,131,231,195,67,0,96,224,192,0,0,1,3,3,1,0,0,112,252,62,7,7,2,255,255,255,0,0,0,16,63,0,0,0,0,0,0,0,0,0,1,0,0,0,0,31,3,0,0,0,0,0,0,0},{0,0,16,48,32,32,112,226,198,255,252,240,248,254,255,248,244,238,230,167,33,0,32,226,198,194,232,252,255,119,255,255,255,255,255,255,255,255,239,255,247,243,226,194,3,3,15,7,3,17,248,254,255,255,127,31,255,255,255,255,255,0,51,63,127,63,0,0,0,0,0,16,56,59,31,25,206,224,127,127,255,199,129,0,0,0,0,0}}
S.imp24B={16,24,{255,115,243,255,55,143,141,195,231,225,192,195,73,13,156,223,231,151,219,226,52,208,225,241,65,227,199,2,240,101,125,3,255,255,255,255,220,203,199,224,127,0,7,48,255,255,255,255},{0,140,12,0,200,240,242,252,248,254,255,252,246,242,99,32,24,120,60,29,207,239,255,255,255,255,255,255,15,158,254,252,0,0,0,0,35,55,63,31,128,255,255,207,0,0,0,0}}
S.imp18B={14,18,{127,219,219,51,70,1,19,59,57,176,3,5,206,223,253,250,250,124,3,28,230,246,7,63,192,252,249,243,3,3,3,3,3,3,1,0,2,0,1,3,3,3},{128,36,36,204,185,254,252,252,254,255,252,250,49,32,2,7,7,131,252,255,31,15,255,255,63,3,6,12,0,0,0,0,0,0,2,3,1,3,2,0,0,0}}
S.imp14B={10,14,{0,0,0,0,24,156,136,0,0,0,0,0,0,0,1,1,3,0,0,0},{200,234,60,253,254,254,255,252,253,196,0,0,16,31,7,51,63,15,0,3}}
S.imp10B={8,10,{199,147,200,48,192,8,211,206,3,3,2,2,1,0,3,3},{56,124,255,255,255,255,60,49,0,0,1,1,3,3,0,0}}
S.imp32D={22,11,{255,255,127,127,15,35,153,205,140,57,59,3,253,253,57,7,63,63,63,63,63,63,4,4,4,4,4,6,7,7,7,7,2,0,1,0,1,6,6,6,6,7,5,7},{0,0,128,128,240,252,126,62,127,254,252,252,254,254,254,248,192,192,192,192,192,192,3,3,3,3,3,1,0,0,0,0,5,7,7,7,6,1,1,1,1,0,2,0}}
S.imp24D={16,8,{191,159,159,131,237,246,230,97,29,61,195,135,143,143,207,207},{64,96,96,124,30,15,31,158,254,254,60,120,112,112,48,48}}
S.imp18D={14,7,{95,79,67,77,118,2,29,109,99,79,79,79,111,111},{32,48,60,62,15,127,126,30,28,48,48,48,16,16}}
S.imp14D={8,4,{7,1,9,0,0,11,11,11},{8,14,6,15,15,4,4,4}}
S.key16={16,16,{0,224,248,124,156,94,222,94,222,94,222,28,252,248,224,0,0,7,31,56,57,121,113,115,115,115,115,48,63,31,7,0},{224,248,252,254,254,255,255,255,255,255,255,254,254,252,248,224,7,31,63,127,127,255,255,255,255,255,255,127,127,63,31,7}}
S.key12={12,12,{240,28,100,86,118,214,246,214,246,4,252,0,1,2,6,6,4,4,4,4,4,4,3,0},{248,252,254,255,255,255,255,255,255,254,252,248,1,3,7,15,15,15,15,15,15,7,3,1}}
S.key8={8,8,{0,60,102,70,86,70,60,0},{60,126,255,255,255,255,126,60}}
S.demon32={24,32,{255,255,31,7,11,59,11,51,51,123,123,251,241,222,229,251,251,103,23,239,239,239,31,255,255,3,0,0,98,251,240,15,175,175,207,210,223,195,175,174,206,14,240,6,133,225,16,255,255,252,252,252,14,243,192,0,31,144,217,208,208,217,208,143,51,216,124,62,31,193,254,255,255,223,207,215,151,120,63,143,192,203,215,207,223,255,247,243,224,224,224,242,247,255,255,255},{0,0,224,248,252,252,252,252,252,252,252,252,254,255,254,252,252,248,248,240,240,240,224,0,0,252,255,255,159,7,15,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,239,0,0,3,3,3,241,252,255,255,255,127,63,63,63,63,63,127,255,255,255,255,255,63,1,0,0,32,48,56,120,255,255,127,63,60,56,48,32,0,8,12,31,31,31,13,8,0,0,0}}
S.demon24={18,24,{63,15,7,179,13,229,233,253,253,61,254,253,233,11,183,55,119,7,192,192,200,124,60,0,248,138,156,140,204,138,56,222,192,240,60,0,255,159,175,176,127,62,128,174,158,254,238,230,192,193,225,237,252,255},{192,240,248,252,254,254,254,254,254,254,255,254,254,252,248,248,248,248,63,63,55,131,195,255,255,255,255,255,255,255,255,255,255,255,255,255,0,96,112,127,255,255,127,113,97,1,17,25,63,63,31,19,3,0}}
S.demon18={14,18,{15,115,141,13,33,189,61,29,60,189,35,11,203,3,252,252,15,240,239,9,233,233,233,7,25,28,223,192,3,0,1,1,1,0,3,3,3,3,3,3,3,3},{240,252,126,254,254,254,254,254,255,254,252,252,252,252,3,3,240,255,255,255,31,31,31,255,255,255,63,63,0,3,3,3,3,3,0,0,0,0,0,0,0,0}}
S.demon14={11,14,{7,27,237,1,93,125,124,221,1,253,3,63,15,17,30,1,61,61,32,35,59,56},{248,252,30,254,254,254,255,254,254,254,252,0,48,62,63,63,3,3,31,31,7,7}}
S.demon10={8,10,{193,5,249,189,60,9,115,135,3,0,0,3,2,2,3,3},{62,254,254,126,255,254,252,120,0,3,3,0,1,1,0,0}}
S.demon6={5,6,{49,6,54,42,53},{14,63,15,31,14}}
S.demon32B={34,32,{255,255,127,127,127,191,175,47,31,27,19,195,231,231,240,225,199,15,7,189,191,111,127,255,255,255,255,255,255,255,255,255,255,255,128,126,127,39,131,247,247,243,241,0,12,216,216,217,213,245,180,118,119,205,121,53,143,224,100,49,25,123,119,111,111,223,191,127,255,255,255,255,255,255,255,15,241,224,192,7,15,143,207,247,247,7,198,242,120,248,224,6,31,255,255,254,254,254,224,237,239,224,255,255,255,255,255,191,159,175,54,113,127,63,128,135,143,63,31,7,24,28,15,31,7,24,62,127,255,255,255,255,255,255,255,255},{0,0,128,128,128,192,208,208,224,228,236,252,248,248,255,254,248,240,248,194,192,144,128,0,0,0,0,0,0,0,0,0,0,0,127,255,255,255,127,15,15,15,15,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,254,254,252,248,240,240,224,192,128,0,0,0,0,0,0,0,240,254,255,255,255,255,127,63,15,15,255,255,255,255,255,255,249,224,0,0,1,1,1,31,31,31,31,0,0,0,0,0,64,96,112,249,255,255,255,127,120,112,192,224,248,255,255,255,255,255,231,193,128,0,0,0,0,0,0,0,0}}
S.demon24B={26,24,{63,63,95,223,235,195,6,4,33,51,51,184,177,131,194,175,167,239,159,95,31,159,255,255,255,255,248,246,247,240,254,126,158,0,63,127,127,191,186,22,6,133,195,1,116,246,243,230,133,109,123,7,255,255,255,255,191,156,35,127,60,128,190,255,63,0,56,63,63,7,48,127,255,255,255,255,255,255},{192,192,224,224,244,252,249,251,254,252,252,255,254,252,253,240,248,240,224,224,224,96,0,0,0,0,7,15,15,15,1,129,225,255,255,255,255,127,127,255,255,255,255,255,143,15,15,31,126,254,252,248,0,0,0,0,64,99,255,255,255,127,65,0,192,255,255,255,255,255,207,128,0,0,0,0,0,0}}
S.demon18B={20,18,{15,207,23,181,179,2,193,201,236,169,161,51,215,213,111,175,143,127,127,255,254,254,254,255,199,48,227,3,243,251,59,195,251,48,132,252,252,225,239,224,3,3,3,1,0,1,1,0,3,0,0,0,0,0,0,3,3,3,3,3},{240,240,248,122,124,253,254,254,255,254,254,252,248,250,240,240,240,128,128,0,1,1,1,0,56,255,255,255,15,7,199,255,255,255,123,3,3,31,31,31,0,0,0,2,3,3,3,3,0,3,3,3,3,3,3,0,0,0,0,0}}
S.demon14B={15,14,{143,183,135,197,131,18,177,155,129,231,37,175,175,95,63,63,63,63,63,41,32,37,62,24,6,6,57,63,62,62},{112,120,120,58,124,253,254,252,254,248,250,112,112,224,192,0,0,0,0,22,31,27,1,39,63,63,6,0,1,1}}
S.demon10B={11,10,{231,227,242,1,36,177,57,8,231,134,143,3,3,2,2,3,1,0,0,3,3,3},{24,28,13,254,255,126,254,255,24,121,112,0,0,1,1,0,2,3,3,0,0,0}}
S.demon32D={34,13,{255,199,199,135,7,131,195,227,243,243,113,113,225,233,204,253,253,253,125,125,121,249,253,253,141,13,77,93,219,155,59,119,119,7,27,19,17,20,22,7,3,15,15,15,0,28,28,28,29,29,30,30,30,30,28,24,17,1,9,13,15,15,14,13,5,17,31,31},{0,56,56,120,248,252,252,252,252,252,254,254,254,254,255,254,254,254,254,254,254,254,254,254,254,254,190,190,60,124,252,248,248,248,4,12,14,15,15,31,31,31,31,31,31,3,3,3,3,3,1,1,1,1,3,7,15,31,31,31,31,31,31,30,30,14,0,0}}
S.demon24D={24,9,{115,49,145,193,97,241,248,56,152,156,158,222,222,222,156,28,62,118,230,214,165,157,27,195,0,0,0,0,0,0,0,0,1,1,1,1,1,1,1,1,0,0,0,0,0,0,1,1},{140,206,238,254,254,254,255,255,127,127,127,63,63,63,127,255,255,255,255,239,222,254,252,60,1,1,1,1,1,1,1,1,0,0,0,0,0,0,0,0,1,1,1,1,1,1,0,0}}
S.demon18D={16,6,{57,9,17,25,25,8,10,46,46,46,14,30,25,17,3,51},{6,54,62,62,62,63,63,31,31,31,63,63,62,62,60,12}}
S.demon14D={11,4,{12,0,4,4,6,2,6,6,4,0,12},{3,15,15,15,15,15,15,15,15,15,3}}
S.keyUI={124,135,153,149,29,53,61,53,61,1,255,0,0,0,1,1,1,1,1,1,1,0}
S.keyUIM={124,255,255,255,255,255,255,255,255,255,255,0,0,0,1,1,1,1,1,1,1,0}
S.pressUI={1,3,1}
S.explosion={37,30,{255,255,127,63,31,31,15,15,15,7,7,195,99,33,193,208,216,216,220,140,200,201,203,219,19,7,31,15,15,31,63,191,63,127,255,255,255,15,3,0,0,0,26,28,6,24,26,252,252,242,254,255,255,255,255,255,255,255,255,255,255,255,255,238,220,243,14,60,120,0,32,7,31,63,254,240,192,192,0,6,0,0,6,14,12,1,19,183,175,191,159,159,127,127,127,255,251,111,143,7,7,195,145,140,132,16,12,128,130,227,248,63,63,63,63,63,63,63,62,60,60,61,61,56,56,49,33,33,33,4,0,4,6,35,49,57,56,56,62,62,62,62,63,63,63,63,63,63},{0,0,128,192,224,224,240,240,240,248,248,252,252,254,254,255,255,255,255,255,255,254,252,252,252,248,224,240,240,224,192,192,192,128,0,0,0,240,252,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,248,224,192,1,15,63,63,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,127,127,31,7,0,0,0,0,0,0,0,1,3,3,3,3,7,7,15,31,31,31,63,63,63,63,31,15,7,7,7,1,1,1,1,0,0,0,0,0,0}}
S.explosion2={38,33,{255,255,255,255,255,255,143,79,87,247,243,250,249,243,247,231,234,199,199,198,74,73,75,139,203,199,11,23,39,111,159,223,127,127,255,255,255,255,127,255,47,15,243,248,250,252,252,11,243,255,251,251,223,15,207,107,155,184,233,225,241,100,229,239,224,224,131,112,99,7,191,56,232,119,31,255,255,207,117,2,17,129,156,252,193,50,77,23,23,135,179,255,236,110,252,104,242,239,207,121,112,127,115,115,255,191,247,255,39,140,224,153,195,255,255,255,254,255,255,255,229,224,192,192,181,192,38,112,100,96,96,161,163,191,31,159,31,28,252,140,208,224,226,151,215,229,220,239,240,251,255,255,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1},{0,0,0,0,0,160,240,240,184,248,252,253,254,254,249,250,255,255,255,255,255,254,252,244,244,248,244,236,216,240,224,224,128,128,0,0,0,0,128,0,208,248,252,255,253,255,255,255,255,255,255,255,255,255,63,159,255,223,31,31,15,159,31,31,255,255,255,143,159,255,255,255,247,136,224,0,0,48,139,255,238,254,255,255,255,205,179,239,239,255,207,255,255,145,19,151,253,240,240,246,255,255,255,255,255,255,255,255,255,127,31,230,252,8,0,0,1,3,3,15,31,31,63,63,74,63,217,143,191,191,255,127,127,127,255,127,255,255,63,127,63,31,31,107,107,123,63,28,15,4,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0}}
S.guyLeft={255,15,3,1,1,0,4,4,142,6,14,6,138,130,2,128,0,0,0,1,1,3,15,255,63,0,0,192,224,7,7,7,207,159,31,187,187,31,31,31,223,207,15,232,224,0,0,63,252,240,128,119,207,255,255,127,127,127,103,111,111,103,127,127,127,255,255,207,119,128,240,252,31,31,31,30,28,25,23,23,15,15,13,13,13,13,15,15,23,23,25,28,30,31,31,31}
S.guyRight={255,15,3,1,1,0,4,4,142,6,14,6,138,130,2,128,0,0,0,1,1,3,15,255,63,0,0,224,8,207,207,31,31,159,31,187,187,31,31,143,199,7,7,224,192,0,0,63,252,240,128,119,207,255,255,127,127,127,103,111,111,103,127,127,127,255,255,207,119,128,240,252,31,31,31,30,28,25,23,23,15,15,13,13,13,13,15,15,23,23,25,28,30,31,31,31}
S.guyHurt={255,15,3,1,1,0,0,0,24,60,28,44,28,12,8,0,0,0,0,1,1,3,15,255,63,0,0,0,32,112,252,254,248,112,96,32,32,112,120,224,240,248,120,32,0,0,0,63,252,240,0,230,8,250,248,248,122,68,28,30,94,92,68,122,248,248,250,8,230,0,240,252,31,31,31,30,25,19,7,8,8,11,11,11,11,3,3,0,8,7,19,25,30,31,31,31}
S.guyDie={255,15,3,1,1,0,0,8,60,252,124,60,124,60,8,0,0,0,0,1,1,3,15,255,63,0,0,0,0,0,0,0,128,0,128,0,0,0,0,0,0,0,0,0,0,0,0,63,252,224,0,88,156,112,2,243,51,57,121,249,249,121,57,50,50,18,240,0,92,0,224,252,31,31,31,28,24,16,0,5,0,0,0,4,4,0,0,0,0,0,19,24,28,31,31,31}
S.fireball={16,16,{95,15,7,3,145,225,227,241,232,241,227,211,135,7,15,159,252,240,224,208,143,143,27,135,143,15,135,137,192,224,240,249},{160,240,248,252,254,254,252,254,255,254,252,252,248,248,240,96,3,15,31,63,127,127,255,127,127,255,127,127,63,31,15,6}}

-- ===== экран =====
local SW, SH = 72, 40
local floor, sqrt, abs, sin, cos = math.floor, math.sqrt, math.abs, math.sin, math.cos
local random = math.random
local P2 = {[0]=1,2,4,8,16,32,64,128}

local function trunc(v) if v < 0 then return -floor(-v) end return floor(v) end

local screen = {}
local function fill(c) for i = 0, SW*SH-1 do screen[i] = c end end
local function pset(x, y, c)
  if x >= 0 and x < SW and y >= 0 and y < SH then screen[y*SW+x] = c end
end
-- бит (x,y) из картинки формата Thumby: байт = 8 пикселей по вертикали
local function bit(data, w, x, y)
  local b = data[floor(y/8)*w + x + 1]
  if not b then return 0 end
  return floor(b / P2[y % 8]) % 2
end

local function blit(img, x, y, w, h)
  for i = 0, w-1 do
    for j = 0, h-1 do pset(x+i, y+j, bit(img, w, i, j)) end
  end
end

-- спрайт с маской; minX/maxX обрезают по горизонтали, scale (8.8) растягивает
local function blitMask(img, mask, x, y, w, h, mirror, minX, maxX, scale, realW, realH)
  minX, maxX = minX or 0, maxX or SW
  scale, realW, realH = scale or 256, realW or w, realH or h
  for i = math.max(minX, x, 0), math.min(maxX, x+w, SW) - 1 do
    local col = i - x
    if mirror then col = w-1-col end
    local sx = floor(col*scale/256)
    if sx >= 0 and sx < realW then
      for j = math.max(y, 0), math.min(y+h, SH) - 1 do
        local sy = floor((j-y)*scale/256)
        if sy < realH and bit(mask, realW, sx, sy) == 1 then
          screen[j*SW+i] = bit(img, realW, sx, sy)
        end
      end
    end
  end
end

local function fillRect(x, y, w, h, c)
  for i = x, x+w-1 do for j = y, y+h-1 do pset(i, j, c) end end
end

-- шрифт 3x5: строки сверху вниз, 3 бита на строку
local FONT = {
  A="25755",B="65656",C="34443",D="65556",E="74647",F="74644",G="34553",H="55755",
  I="72227",J="11152",K="55655",L="44447",M="57755",N="65555",O="25552",P="65644",
  Q="25563",R="65655",S="34216",T="72222",U="55557",V="55552",W="55775",X="55255",
  Y="55222",Z="71247",["0"]="75557",["1"]="26227",["2"]="61247",["3"]="61216",
  ["4"]="55711",["5"]="74616",["6"]="34757",["7"]="71222",["8"]="75757",["9"]="75716",
  ["^"]="25000",["<"]="12421",[">"]="42124",[":"]="02020",["+"]="02720",["%"]="51245",
  ["@"]="25743",["'"]="22000",["!"]="22202",["."]="00002",["-"]="00700",
}
local function text(s, x, y, c)
  s = s:upper()
  for n = 1, #s do
    local g = FONT[s:sub(n, n)]
    if g then
      for row = 0, 4 do
        local v = tonumber(g:sub(row+1, row+1))
        for col = 0, 2 do
          if floor(v / P2[2-col]) % 2 == 1 then pset(x+(n-1)*4+col, y+row, c) end
        end
      end
    end
  end
end

-- ===== звук (нужен динамик, без него тихо) =====
local speaker
local function sound(instrument, pitch, vol)
  if speaker then pcall(speaker.playNote, instrument, vol or 1, pitch) end
end

-- ===== состояние =====
local held = {}
local function down(...)
  for _, name in ipairs({...}) do
    if keys[name] and held[keys[name]] then return true end
  end
  return false
end
local function btnU() return down("up", "w") end
local function btnD() return down("down", "s") end
local function btnL() return down("left", "a") end
local function btnR() return down("right", "d") end
local function btnA() return down("space", "leftShift", "z") end
local function btnFire() return btnA() or down("enter", "x") end

local ROT, MOVESPEED = 0.12, 0.08
local TCOS, TSIN = cos(ROT), sin(ROT)

local Map, doors
local posX, posY, dirX, dirY, planeX, planeY, PA
local gameState, walking, aiming, shooting, getKey, hp, yOffset
local music, frame, gamePhase, negativeVFX
local depthMap, entities, boss, lv1, lv2, meltMap, captured

local function len2d(x, y) return sqrt(x*x + y*y) end
local function normalize(x, y)
  local l = len2d(x, y)
  if l == 0 then return 0, 0 end
  return x/l, y/l
end

local function move(ox, oy, mx, my, speed, r)
  local hit = false
  if Map[floor(oy)][floor(ox + mx*(speed+r))] == 0 then ox = ox + mx*speed else hit = true end
  if Map[floor(oy + my*(speed+r))][floor(ox)] == 0 then oy = oy + my*speed else hit = true end
  return ox, oy, hit
end

local function damage()
  if hp <= 0 then return end
  hp = hp - 10
  if hp <= 0 then frame = 0 end
  negativeVFX = 1
end

-- ===== враги и предметы =====
local function dist(e) return len2d(posX-e.x, posY-e.y) end

-- выбор картинки по масштабу: список {порог, спрайт}
local function pick(list, scale)
  for _, item in ipairs(list) do
    if scale > item[1] then return item[2] end
  end
end

local function lods(big, list)
  local out = {{1.15, big}, {1, big}}
  for _, v in ipairs(list) do out[#out+1] = v end
  return out
end

local function monsterSet(p)
  local function s(n) return S[p..n] end
  return {
    alive = lods(s"32", {{.7,s"24"},{.54,s"18"},{.4,s"14"},{.3,s"10"},{.1,s"6"}}),
    hurt  = lods(s"32B", {{.7,s"24B"},{.54,s"18B"},{.4,s"14B"},{.3,s"10B"}}),
    dead  = lods(s"32D", {{.7,s"24D"},{.54,s"18D"},{.1,s"14D"}}),
  }
end
local IMP, DEMON = monsterSet("imp"), monsterSet("demon")
local KEYSET = {{1.15,S.key16},{.7,S.key16},{.5,S.key12},{-1,S.key8}}

local function deadTick(e)
  if e.hp == 0 then
    e.frame = e.frame + 1
    if e.frame > 60 then return -1 end
  end
  return 0
end

local function entity(kind, x, y)
  return {kind=kind, x=x, y=y, hp=1, frame=0, active=false, attacking=0,
          speedX=0, speedY=0, rx=0, ry=0}
end

local FireBall

local Demon = {aim = true}
function Demon.update(e)
  if e.hp > 0 then
    if e.active then
      if e.attacking > 0 then
        e.attacking = e.attacking + 1
        if e.attacking == 10 and dist(e) < .8 then damage() end
        if e.attacking >= 20 then e.attacking = 0 end
      elseif dist(e) < .8 then
        e.attacking = 1
      else
        if e.frame == 0 then
          if random() < 0.5 then
            e.speedX, e.speedY = normalize(posX-e.x, posY-e.y)
          else
            e.speedX, e.speedY = normalize(random()*2-1, random()*2-1)
          end
        end
        e.x, e.y = move(e.x, e.y, e.speedX, e.speedY, 0.06, 0.25)
        e.frame = (e.frame + 1) % 30
      end
    elseif dist(e) < 3 then
      e.active = true
    end
  end
  return deadTick(e)
end

local Imp = {aim = true}
function Imp.update(e)
  if e.hp > 0 then
    if e.active then
      e.attacking = e.attacking + 1
      if e.attacking >= 56 then
        if e.attacking >= 65 then
          entities[#entities+1] = FireBall(e.x, e.y, posX-e.x, posY-e.y)
          e.attacking = 0
        end
      else
        if e.frame == 0 then
          if dist(e) < 1 then
            e.speedX, e.speedY = normalize(e.x-posX, e.y-posY)
          else
            e.speedX, e.speedY = normalize(random()*2-1, random()*2-1)
          end
        end
        e.x, e.y = move(e.x, e.y, e.speedX, e.speedY, 0.05, 0.25)
        e.frame = (e.frame + 1) % 30
      end
    elseif dist(e) < 3 then
      e.active = true
    end
  end
  return deadTick(e)
end

local function monsterSprite(set)
  return function(e, scale)
    local list = set.dead
    if e.hp == 1 then list = set.alive elseif e.frame < 6 then list = set.hurt end
    local flip = e.active and e.hp == 1 and frame % 10 < 5
    return pick(list, scale), scale > 1.15 and scale or 1, flip
  end
end
Demon.sprite, Imp.sprite = monsterSprite(DEMON), monsterSprite(IMP)

local function shootMonster(e) e.hp = 0; e.frame = 1 end
Demon.shoot, Imp.shoot = shootMonster, shootMonster

local Fire = {}
function Fire.update(e)
  local hit
  e.x, e.y, hit = move(e.x, e.y, e.speedX, e.speedY, 0.12, 0.2)
  if dist(e) < 0.2 then damage(); return -1 end
  if hit then return -1 end
end
function Fire.sprite(e, scale) return S.fireball, scale, false end

function FireBall(x, y, dx, dy)
  local e = entity(Fire, x, y)
  e.speedX, e.speedY = normalize(dx, dy)
  return e
end

local Boom = {}
function Boom.update(e)
  if e.frame == 0 then sound("basedrum", 4, 2) end
  e.frame = e.frame + 1
  if e.frame > 12 then
    e.x, e.y = e.ox + random() - 0.5, e.oy + random() - 0.5
    e.frame = 0
  end
end
function Boom.sprite(e, scale)
  if e.frame > 8 then return nil, scale, false end
  return e.frame > 4 and S.explosion2 or S.explosion, scale, false
end

local Key = {}
function Key.update(e)
  if len2d(e.x-(posX+dirX*0.3), e.y-(posY+dirY*0.3)) < 0.3 then
    getKey = 1
    sound("bell", 18)
    return -1
  end
end
function Key.sprite(e, scale)
  return pick(KEYSET, scale), scale > 1.15 and scale or 1, false
end

local function newBoss()
  return {active=false, minX=-1, maxX=-1, depth=0, hp=18, frame=0, hitFrame=0, spawnCount=0}
end

local function bossUpdate(b)
  if b.hp <= 0 then
    b.frame = b.frame + 1
  else
    b.frame = b.frame + 1
    if b.frame == 50 then
      entities[#entities+1] = FireBall(17.8, 6.5, posX-17.8, posY-6.5)
      b.frame = 0
      b.spawnCount = b.spawnCount + 1
      if b.spawnCount > 3 then
        if #entities < 5 then
          local e = entity(random() < 0.5 and Imp or Demon, 17.8, random() < 0.5 and 7.5 or 5.5)
          e.active = true
          entities[#entities+1] = e
        end
        b.spawnCount = 0
      end
    end
  end
  if b.hitFrame > 0 then b.hitFrame = b.hitFrame - 1 end
end

local function bossShoot(b)
  b.hp = b.hp - 1
  b.hitFrame = 10
  if b.hp <= 0 then b.frame = 0 end
end

-- ===== уровень =====
local MAP = {
  "5555166611111111111",
  "5000100000000111111",
  "5000000010000166661",
  "5000111111000100001",
  "5555100001101107001",
  "5005100001000100002",
  "5000000000000000003",
  "5005100001000100002",
  "5555100001000107001",
  "4444110111000100001",
  "4000000640000166661",
  "4000600640000111111",
  "4000600640000111111",
  "4444666611111111111",
}

local function newGame()
  Map = {}
  for y, row in ipairs(MAP) do
    Map[y-1] = {}
    for x = 1, #row do Map[y-1][x-1] = tonumber(row:sub(x, x)) end
  end
  doors = {{4,6}, {9,6}, {13,6}}
  for _, d in ipairs(doors) do Map[d[2]][d[1]] = 2 end
  lv1 = {entity(Demon,6,6.5), entity(Demon,8,5), entity(Demon,6.5,11.5),
         entity(Demon,2.5,11), entity(Key,1.5,11.5)}
  lv2 = {entity(Imp,10.5,6.5), entity(Imp,10.5,9), entity(Imp,10.5,1.5),
         entity(Imp,2.5,1.5), entity(Imp,2.5,3.5), entity(Key,1.5,2.5)}
  posX, posY, dirX, dirY, planeX, planeY, PA = 1.5, 6.5, 1, 0, 0, 0.5, 0
  gameState, walking, aiming, shooting, getKey, hp, yOffset = 0, 0, 0, 0, 0, 100, 4
  music, frame, gamePhase, negativeVFX = 0, -60, 0, 0
  depthMap, entities, boss = {}, {}, newBoss()
  for i = 0, SW-1 do depthMap[i] = 0 end
  meltMap = {}
  for i = 0, SW-1 do
    meltMap[i] = floor(12 - 12*cos(3.1415*2*i/72) + random(0, 9))
  end
  captured = nil
  fill(0)
end

local function openDoor(n) Map[doors[n][2]][doors[n][1]] = 0; sound("basedrum", 4, 2) end
local function closeDoor(n) Map[doors[n][2]][doors[n][1]] = 2 end
local function atDoor(n) return floor(posX) == doors[n][1]-1 and floor(posY) == doors[n][2] end
local function passed(n) return floor(posX) > doors[n][1] end

local function script()
  if gamePhase == 0 then
    if atDoor(1) then openDoor(1); entities = lv1; gamePhase = 1 end
  elseif gamePhase == 1 then
    if passed(1) then closeDoor(1); gamePhase = 2 end
  elseif gamePhase == 2 then
    if atDoor(2) and getKey == 1 then openDoor(2); getKey = 0; entities = lv2; gamePhase = 3 end
  elseif gamePhase == 3 then
    if passed(2) then closeDoor(2); gamePhase = 4 end
  elseif gamePhase == 4 then
    if atDoor(3) and getKey == 1 then
      openDoor(3); getKey = 0; entities = {}; gamePhase = 5; boss.active = true
    end
  elseif gamePhase == 5 then
    if passed(3) then closeDoor(3); gamePhase = 6 end
  elseif gamePhase == 6 then
    if boss.hp <= 0 then
      gamePhase = 4
      local e = entity(Boom, 17.2, 6.5)
      e.ox, e.oy = e.x, e.y
      entities = {e}
    end
  end
end

-- ===== рендер =====
local function drawBg()
  for x = 0, SW-1 do
    local u = (x + PA) % SW
    for y = 0, SH-1 do screen[y*SW+x] = bit(S.BG, SW, u, y) end
  end
end

local function raycast(x, walls)
  local cam = 2.0*x/SW - 1.0
  local rx = dirX + planeX*cam
  local ry = dirY + planeY*cam + 1e-15
  if rx == 0 then rx = 1e-15 end
  local mapX, mapY = floor(posX), floor(posY)
  local ddx = sqrt(1 + (ry*ry)/(rx*rx))
  local ddy = sqrt(1 + (rx*rx)/(ry*ry))
  local stepX, stepY, sdx, sdy
  if rx < 0 then stepX = -1; sdx = (posX-mapX)*ddx else stepX = 1; sdx = (mapX+1-posX)*ddx end
  if ry < 0 then stepY = -1; sdy = (posY-mapY)*ddy else stepY = 1; sdy = (mapY+1-posY)*ddy end
  local side, w = 0, 0
  for _ = 1, 9 do
    if sdx < sdy then sdx = sdx+ddx; mapX = mapX+stepX; side = 0
    else sdy = sdy+ddy; mapY = mapY+stepY; side = 1 end
    w = Map[mapY] and Map[mapY][mapX] or 1
    if w > 0 then break end
  end
  if w == 0 then return 99 end

  local perp
  if side == 0 then perp = abs((mapX - posX + (1-stepX)/2) / rx)
  else perp = abs((mapY - posY + (1-stepY)/2) / ry) end

  local lineH = floor(SH / (perp + 1e-7))
  if lineH < 1 then return perp end
  local top = -floor(lineH/2) + SH/2 - yOffset
  if top < 0 then top = 0 end
  local bottom = floor(lineH/2) + SH/2 - yOffset
  if bottom > SH then bottom = SH end

  local u
  if side == 1 then u = posX + (rx < 0 and -1 or 1)*abs(perp/ddx)
  else u = posY + (ry < 0 and -1 or 1)*abs(perp/ddy) end
  u = floor(((100 + u) % 1) * 24)

  if w == 3 then
    if boss.minX > x then boss.minX = x end
    if boss.maxX < x then boss.maxX = x end
    boss.depth = perp
  end

  local tex = walls[w]
  local vs = lineH > SH and floor((lineH-SH)/2*12/lineH*256) or 0
  local step = floor(12/lineH*256)
  for y = 0, bottom-top-1 do
    local v = floor((vs + y*step)/256)
    screen[(top+y)*SW + x] = bit(tex, 24, u, v)
  end
  return perp
end

local function drawEntity(e)
  local d = e.ry
  local finalX = trunc(e.rx/d*SW + 36)
  local scale = 1/(d + 1e-7)
  local lineH = floor(SH/2*scale)
  local spr, s, flip = e.kind.sprite(e, scale)
  if not spr then return end
  local w, h, img, mask = spr[1], spr[2], spr[3], spr[4]

  local minX = trunc(finalX - w*s/2)
  local maxX = trunc(minX + w*s)
  if minX < 0 then minX = 0 end
  if maxX >= SW then maxX = SW end
  for i = minX, maxX-1 do
    if depthMap[i] < d then minX = minX+1 else break end
  end
  local n = maxX
  for i = 0, maxX-minX-1 do
    if depthMap[n-i-1] < d then maxX = maxX-1 else break end
  end
  if maxX - minX <= 0 then return end

  if s == 1 then
    blitMask(img, mask, trunc(finalX - w/2), 20+lineH-h-yOffset, w, h, flip, minX, maxX)
  else
    blitMask(img, mask, trunc(finalX - w*s/2), 20+lineH-trunc(h*s)-yOffset,
             trunc(w*s), trunc(h*s), flip, minX, maxX, floor(256/s), w, h)
  end
end

local function gun(img, mask, x, y, w, h, mirror)
  blitMask(img, mask, x, y, w, h, mirror)
end

local function drawWeapon()
  if hp <= 0 then return end
  if shooting > 0 then
    if shooting < 5 then
      gun(S.shotgun_blast, S.shotgun_blastM, 18, 24, 15, 17, false)
      gun(S.shotgun_blast, S.shotgun_blastM, 36, 24, 15, 17, true)
      gun(S.shotgun, S.shotgunM, 29, shooting < 3 and 36 or 37, 15, 7)
    elseif shooting < 8 then
      gun(S.shotgun, S.shotgunM, 29-(shooting-5)*3, 37-(shooting-5)*2, 15, 7)
    else
      local n = sin((shooting-8)/8*3.14)
      gun(S.shotgun_idle, S.shotgun_idleM, 20-math.min(3, shooting-8), 25, 47, 15)
      gun(S.shotgun_reload, S.shotgun_reloadM, 2+(shooting-8)*3, 32-trunc(10*n), 25, 17)
    end
  elseif walking == 5 then
    gun(S.shotgun_idle, S.shotgun_idleM, 6, 29+trunc(3*sin(frame)), 47, 15)
  elseif walking > 2 then
    gun(S.shotgun_idle, S.shotgun_idleM, 6+(5-walking)*3, 29+(5-walking), 47, 15)
  else
    gun(S.shotgun, S.shotgunM, 29-walking, 33, 15, 7)
  end
end

local function process()
  local face
  if boss.hp <= 0 then face = S.IconWallD
  elseif boss.hitFrame > 0 then face = S.IconWallB
  elseif frame % 10 < 5 then face = S.IconWall
  else face = S.IconWall2 end
  local walls = {S.NormWall, S.DoorWall, face, S.HexoWall, S.DangerWall, S.BrickWall, S.SpecialWall}

  boss.minX, boss.maxX, boss.depth = SW+1, -1, -1
  drawBg()
  if boss.active then bossUpdate(boss) end
  for x = 0, SW-1 do depthMap[x] = raycast(x, walls) end

  local visible = {}
  local i = 1
  while i <= #entities do
    local e = entities[i]
    if e.kind.update(e) == -1 then
      table.remove(entities, i)
    else
      local ex, ey = e.x-posX, e.y-posY
      e.ry = ex*dirX + ey*dirY
      e.rx = -ex*dirY + ey*dirX
      if e.ry > 0.2 then visible[#visible+1] = e end
      i = i + 1
    end
  end
  table.sort(visible, function(a, b) return a.ry > b.ry end)

  local target
  for _, e in ipairs(visible) do
    drawEntity(e)
    if e.kind.aim and e.hp > 0 and abs(e.rx) < .24 and e.ry < 3 then target = e end
  end
  if not target and boss.hp > 0 and boss.minX < 36 and boss.maxX > 36 and boss.depth < 3.5 then
    target = boss
  end
  if target and walking < 4 then
    aiming = aiming + 1
    if aiming == 5 then
      sound("snare", 8, 2)
      if target == boss then bossShoot(boss) else target.kind.shoot(target) end
      shooting = 1
    end
  else
    aiming = 0
  end

  drawWeapon()
  if shooting > 0 then
    shooting = shooting + 1
    aiming = 0
    if shooting > 18 then shooting = 0 end
  end
  if getKey == 1 then blitMask(S.keyUI, S.keyUIM, 0, 0, 11, 9) end
  fillRect(55, 0, 19, 7, 0)
  text(string.format("%4s", math.max(hp, 0) .. "%"), 56, 1, 1)
  frame = frame + 1
end

local function selfMove(mx, my)
  posX, posY = move(posX, posY, mx, my, MOVESPEED, 0.3)
  walking = 5
end

local function rotate(s)
  dirX, dirY = dirX*TCOS - dirY*s, dirX*s + dirY*TCOS
  planeX, planeY = planeX*TCOS - planeY*s, planeX*s + planeY*TCOS
end

local function melt(img)
  for x = 0, SW-1 do
    local o = math.max(0, meltMap[x] + frame*2 - 32)
    for y = 0, SH-1-o do screen[(y+o)*SW+x] = img(x, y) end
  end
end

local MUSIC = {
  4,4,16,4, 4,14,4,4, 12,4,4,11, 4,4,12,14,
  4,4,16,4, 4,14,4,4, 12,4,4,11, 0,0,0,0,
  4,4,16,4, 4,14,4,4, 12,4,4,11, 4,4,12,14,
  4,4,16,4, 4,14,4,4, 12,4,4,11, 0,0,0,0,
  13,13,25,13, 13,23,13,13, 21,13,13,19, 13,13,20,21,
  11,11,23,11, 11,21,11,11, 19,10,10,18, 0,0,0,0,
  4,4,16,4, 4,14,4,4, 12,4,4,11, 4,4,12,14,
  4,4,16,4, 4,14,4,4, 12,4,4,16, 18,19,18,0,
}

local function prompt()
  if frame % 20 < 10 then blit(S.pressUI, 69, 38, 3, 2) end
end

-- один кадр игры (30 раз в секунду)
local function tick()
  if gameState == 0 then
    fill(0)
    if frame < 0 then
      text("Made by", 0, 10, 1)
      text("@SunnyChowTheGuy", 0, 18, 1)
      frame = frame + 1
    elseif frame == 0 then
      blit(S.Title, 0, 0, 72, 40)
      if btnFire() then frame = 1 end
    elseif frame > 50 then
      frame, gameState = 0, 1
    else
      melt(function(x, y) return bit(S.Title, 72, x, y) end)
      frame = frame + 1
    end
    if music % 5 == 0 then
      local n = MUSIC[floor(music/5) % #MUSIC + 1]
      if n ~= 0 then
        local p = n + 6
        if p > 24 then p = p - 12 end
        sound("bit", p, 0.6)
      end
    end
    music = music + 1
  elseif gameState == 1 then
    fill(0)
    text("^v : move", 1, 2, 1)
    text("<> : rotate", 1, 8, 1)
    text("<> + A : Strafe", 1, 14, 1)
    text("stop : auto shoot", 1, 20, 1)
    prompt()
    frame = frame + 1
    if btnFire() then gameState, frame = 2, 0 end
  elseif gameState == 2 then
    fill(1)
    if frame < 60 then
      local guy = floor(frame/15) % 2 == 0 and S.guyLeft or S.guyRight
      blit(guy, 24, 5, 24, 29)
    elseif frame < 120 then
      text("IT'S THOOMIN TIME!", 1, 18, 0)
    else
      frame, gameState = 0, 3
      return
    end
    frame = frame + 1
  elseif gameState == 3 then
    if hp > 0 then
      if walking > 0 then walking = walking - 1 end
      if btnU() then selfMove(dirX, dirY) end
      if btnD() then selfMove(-dirX, -dirY) end
      if btnA() then
        if btnL() then selfMove(dirY, -dirX) end
        if btnR() then selfMove(-dirY, dirX) end
      else
        if btnL() then rotate(-TSIN); PA = (PA - 4) % 72 end
        if btnR() then rotate(TSIN); PA = (PA + 4) % 72 end
      end
      if boss.hp <= 0 and boss.frame > 90 then
        captured = {}
        for i = 0, SW*SH-1 do captured[i] = screen[i] end
        gameState, frame = 4, 0
      end
    else
      frame = frame + 1
      if yOffset < 7 then yOffset = yOffset + 1 end
      if frame >= 60 then gameState, frame = 6, 0 end
    end
    script()
    process()
  elseif gameState == 4 then
    fill(0)
    melt(function(x, y) return captured[y*SW+x] end)
    frame = frame + 1
    if frame > 50 then frame, gameState = 0, 5 end
  elseif gameState == 5 then
    text("CONGRAT!", 1, 10, 1)
    text("YOU KILLED", 1, 18, 1)
    text("THE EMOJI OF SIN!", 1, 24, 1)
    frame = frame + 1
    if frame > 30 then
      prompt()
      if btnFire() then held = {}; newGame() end
    end
  elseif gameState == 6 then
    if frame < 60 then
      fill(1)
      blit(frame < 30 and S.guyHurt or S.guyDie, 24, 5, 24, 29)
    else
      fill(0)
      text("GAME OVER", 18, 17, 1)
      if frame > 90 then
        prompt()
        if btnFire() then held = {}; newGame(); return end
      end
    end
    frame = frame + 1
  end

  if negativeVFX > 0 then
    for i = 0, SW*SH-1 do screen[i] = 1 - screen[i] end
    negativeVFX = negativeVFX + 1
    if negativeVFX > 2 then negativeVFX = 0 end
  end
end

-- ===== вывод: 1 символ = 2x3 пикселя =====
local target = term.current()

local function present()
  local tw, th = target.getSize()
  local k = math.max(1, math.min(floor(tw*2/SW), floor(th*3/SH)))
  local cw, ch = math.ceil(SW*k/2), math.ceil(SH*k/3)
  local ox, oy = floor((tw-cw)/2), floor((th-ch)/2)
  local function px(x, y)
    x, y = floor(x/k), floor(y/k)
    if x >= SW or y >= SH then return 0 end
    return screen[y*SW+x]
  end
  for cy = 0, ch-1 do
    local chars, fg, bg = {}, {}, {}
    for cx = 0, cw-1 do
      local x, y = cx*2, cy*3
      local p6 = px(x+1, y+2)
      local code = 128
      local bits = {px(x,y), px(x+1,y), px(x,y+1), px(x+1,y+1), px(x,y+2)}
      for i = 1, 5 do
        if bits[i] ~= p6 then code = code + P2[i-1] end
      end
      chars[cx+1] = string.char(code)
      -- "f" = чёрный, "0" = белый
      fg[cx+1] = p6 == 1 and "f" or "0"
      bg[cx+1] = p6 == 1 and "0" or "f"
    end
    target.setCursorPos(ox+1, oy+cy+1)
    target.blit(table.concat(chars), table.concat(fg), table.concat(bg))
  end
end

-- ===== главный цикл =====
local function run()
  local tw, th = target.getSize()
  if tw < 36 or th < 14 then
    print("Нужен экран минимум 36x14 символов")
    return
  end
  speaker = peripheral and peripheral.find("speaker")
  if math.randomseed then math.randomseed(os.epoch("utc")) end
  target.setBackgroundColor(colors.black)
  target.clear()
  newGame()

  local STEP = 1000/30
  local last, acc = os.epoch("utc"), 0
  local timer = os.startTimer(0.05)
  while true do
    local ev, a = os.pullEventRaw()
    if ev == "terminate" or (ev == "key" and a == keys.q) then
      break
    elseif ev == "key" then
      held[a] = true
    elseif ev == "key_up" then
      held[a] = nil
    elseif ev == "term_resize" or ev == "monitor_resize" then
      target.setBackgroundColor(colors.black)
      target.clear()
    elseif ev == "timer" and a == timer then
      local now = os.epoch("utc")
      acc = math.min(acc + now - last, STEP*3)
      last = now
      local stepped = false
      while acc >= STEP do
        tick()
        acc = acc - STEP
        stepped = true
      end
      if stepped then present() end
      timer = os.startTimer(0.05)
    end
  end
end

local ok, err = pcall(run)
target.setBackgroundColor(colors.black)
target.setTextColor(colors.white)
target.clear()
target.setCursorPos(1, 1)
if not ok then printError(err) end
