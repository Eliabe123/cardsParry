--!strict
-- Ícones da interface em pixel (12 x 12), desenhados aqui mesmo. Um símbolo se lê antes da palavra, em qualquer idioma.
local Pixel = require(script.Parent.Pixel)
local I = {}
local c = Color3.fromRGB
local PAL: { [string]: Color3 } = {
	k = c(26, 18, 40), w = c(250, 246, 236), l = c(206, 214, 232), g = c(168, 172, 196), G = c(112, 114, 146),
	y = c(255, 208, 92), o = c(246, 142, 54), r = c(232, 78, 82), R = c(168, 40, 66), b = c(66, 112, 206), c = c(122, 212, 250),
	n = c(112, 214, 128), N = c(54, 146, 98), p = c(150, 98, 226), t = c(170, 112, 72), T = c(112, 68, 52), s = c(248, 206, 168), m = c(164, 240, 214),
}
local G: { [string]: { string } } = {
	attack = { "........kkkk", ".......kwwlk", "......kwwlgk", ".....kwwlgk.", "....kwwlgk..", ".kkkwwlgk...", ".kykwlgk....", "..kyygk.....", "..ktyyk.....", ".kttkkyk....", "kttk..kk....", "kkk........." },
	cards = { "............", "..kkkkkk....", ".kppppppk...", ".kpyppppkkk.", ".kppppppkwwk", ".kppyyppkwwk", ".kppyyppkrwk", ".kppppppkrwk", ".kppppypkwwk", ".kppppppkwwk", "..kkkkkkkkk.", "............" },
	aim = { "....kkkk....", "..kkrrrrkk..", ".krrwwwwrrk.", ".krwwrrwwrk.", "krwwrrrrwwrk", "krwrrwwrrwrk", "krwrrwwrrwrk", "krwwrrrrwwrk", ".krwwrrwwrk.", ".krrwwwwrrk.", "..kkrrrrkk..", "....kkkk...." },
	tactic = { "..kk........", ".ktkkkkkkk..", ".ktcccccck..", ".ktcwccccck.", ".ktccwcccck.", ".ktcccccck..", ".ktkcccck...", ".ktkkkkk....", ".ktk........", ".ktk........", ".ktk........", "..kk........" },
	flask = { "....kkkk....", "....kttk....", "....kwwk....", "....kwwk....", "...kwwlwk...", "..kwwwwlwk..", ".knnnnnnnnk.", ".knnwnnnnnk.", ".knwnnnNnnk.", ".knnnnnNnnk.", "..kNNNNNNk..", "...kkkkkk..." },
	seal = { "..kkkkkkkk..", ".klwwwwwwlk.", ".kwwwwwwwwk.", ".kwwwkkwwwk.", ".kwwkrrkwwk.", ".kwkrrRRkwk.", ".kwkrRRRkwk.", ".kwwkRRkwwk.", ".kwwwkkwwwk.", ".kwwwwwwwwk.", ".klwwwwwwlk.", "..kkkkkkkk.." },
	overdrive = { "......kkkk..", ".....kyyyk..", "....kyyyk...", "...kyyyk....", "..kyyyykkk..", ".kyyyyyyyk..", ".kkkkyyyk...", "...kyyok....", "..kyyok.....", "..kyok......", ".kyok.......", ".kkk........" },
	parry = { ".kkkkkkkkkk.", "kcccccbbbbbk", "kcwcccbbbbbk", "kcwcccbbbbbk", "kcccccbbbbbk", "kbbbbbccccck", "kbbbbbccccck", ".kbbbbcccck.", ".kbbbbcccck.", "..kbbbccck..", "...kkbckk...", ".....kk....." },
	dodge = { "............", "....kkkkk...", "ww..kyyyk...", "....koyyk...", "www.koyyk...", "....koyyk...", "ww..koyykkk.", "....koyyyyyk", "www.kooyyyyk", "....kkkkkkkk", "....kwwwwwwk", "....kkkkkkkk" },
	trap = { "............", "..k......k..", ".kwk.kk.kwk.", ".kwwkwwkwwk.", "kgkwkwwkwkgk", "kgkkkkkkkkgk", "kgkppppppkgk", "kggkkkkkkggk", ".kggggggggk.", "..kkkkkkkk..", "............", "............" },
	wait = { ".kkkkkkkkkk.", ".kyyyyyyyyk.", "..kwwwwwwk..", "..kwyyyywk..", "...kwyywk...", "....kwwk....", "....kwwk....", "...kwywwk...", "..kwwyywwk..", "..kwyyyywk..", ".kyyyyyyyyk.", ".kkkkkkkkkk." },
	swap = { "...k........", "..kckkkkkk..", ".kcccccccck.", "..kckkkkkk..", "...k........", "............", "........k...", "..kkkkkkyk..", ".kyyyyyyyyk.", "..kkkkkkyk..", "........k...", "............" },
	back = { "............", "....kk......", "...kwk......", "..kwwkkkkk..", ".kwwwwwwwwk.", "kwwwwwwwwwwk", ".kwwwwwwwwk.", "..kwwkkkkk..", "...kwk......", "....kk......", "............", "............" },
	heart = { "............", ".kkk....kkk.", "krrrk..krrrk", "krwrrkkrrrrk", "krwrrrrrrrrk", "krrrrrrrrrRk", ".krrrrrrrRk.", "..krrrrrRk..", "...krrrRk...", "....krRk....", ".....kk.....", "............" },
	heartoff = { "............", ".kkk....kkk.", "kGGGk..kGGGk", "kGGGGkkGGGGk", "kGGGGGGGGGGk", "kGGGGGGGGGGk", ".kGGGGGGGGk.", "..kGGGGGGk..", "...kGGGGk...", "....kGGk....", ".....kk.....", "............" },
	coin = { "...kkkkkk...", "..kyyyyyok..", ".kywwyyyyok.", "kywyykkyyyok", "kywyykoyyyok", "kyyyykoyyyok", "kyyyykoyyyok", "kyyyykoyyyok", "kyyyykkyyook", ".kyyyyyyook.", "..kooooook..", "...kkkkkk..." },
	camp = { ".....k......", "....kyk.k...", "...kyookok..", "..kyooyook..", ".koryyyyrok.", ".korywwyrok.", ".krrywwyrrk.", "..krryyrrk..", ".kkkkkkkkkk.", "kttTttttTttk", "ktTkkkkkkTtk", "kkk......kkk" },
	trainer = { "...kkkkkk...", "..kttttttk..", ".kttttttttk.", ".kttssssttk.", ".ktsksskstk.", "..kssssssk..", "...kssssk...", "..kkkkkkkk..", ".kbbbyybbbk.", "kbbbbyybbbbk", "kbsbbbbbbsbk", "kkkkkkkkkkkk" },
	shop = { "....kkkk....", "...kttttk...", "....kyyk....", "...ktTTtk...", "..kttttttk..", ".kttyyyyttk.", ".ktyyttyytk.", "kttyyttttttk", "kttyyttyyttk", "ktttyyyytTTk", ".kttttttTTk.", "..kkkkkkkk.." },
	album = { ".kkkkkkkkkk.", "knnnnnnnnkwk", "knyyyyynnkwk", "knynnnynnkwk", "knynynynnkwk", "knynnnynnkwk", "knyyyyynnkwk", "knnnnnnnnkwk", "kNNNNNNNNkwk", "kkkkkkkkkkwk", "kwwwwwwwwwwk", ".kkkkkkkkkk." },
	party = { "............", "..kkkk......", ".kttttkkkk..", ".ksssskyyyyk", ".ksssskssssk", "..kkkkkssssk", ".kbbbbkkkkk.", "kbbbbbbkrrk.", "kbbbbbbkrrrk", "kbbbbbbkrrrk", "kkkkkkkkkkkk", "............" },
	options = { "....kkkk....", "....kggk....", "..kkggggkk..", "..kggggggk..", "kkggk..kggkk", "kgggk..kgggk", "kgggk..kgGGk", "kkggk..kgGkk", "..kggggGGk..", "..kkgGGGkk..", "....kGGk....", "....kkkk...." },
	star = { ".....kk.....", "....kyyk....", "....kyyk....", "kkkkyyyykkkk", "kyyyyyyyyyyk", ".kyyyyyyyok.", "..kyyyyyok..", "..kyyyyyok..", ".kyyykkyyok.", ".kyok..kyok.", ".kkk....kkk.", "............" },
	Fire = { ".....k......", "....kok.....", "....kook.k..", "...korrkkok.", "..korrrrkok.", "..krroorrrk.", ".krroyyorrk.", ".kroyyyyork.", ".kroywwyork.", ".krrywwyrrk.", "..krryyrrk..", "...kkkkkk..." },
	Water = { ".....kk.....", "....kcck....", "....kcck....", "...kcccbk...", "..kccccbbk..", "..kcwccbbk..", ".kcwcccbbbk.", ".kcwcccbbbk.", ".kcccccbbbk.", ".kccccbbbbk.", "..kbbbbbbk..", "...kkkkkk..." },
	Lightning = { "......kkkk..", ".....kyyyk..", "....kyyyk...", "...kyyyk....", "..kyyyykkk..", ".kyyyyyyyk..", ".kkkkyyyk...", "...kyyok....", "..kyyok.....", "..kyok......", ".kyok.......", ".kkk........" },
	Wind = { "............", "...kkkkk....", "..kmmmmmk...", "..kk..kmmk..", "kkkkkkkmmk..", "kmmmmmmmkkk.", "kkkkkkkkkmmk", "kmmmmmmmmmmk", "kkkkkkkkkkk.", "....kmmmk...", "....kkkmk...", "......kkk..." },
	Earth = { "............", ".....kk.....", "....kllk....", "...klttTk...", "...kltttTk..", "..klttttTk..", "..kltttttTk.", ".klttttttTk.", ".knnttttTTnk", "knnnnntTnnnk", "kNNnnNNNnNNk", "kkkkkkkkkkkk" },
}
local MORE: { [string]: { string } } = {
	-- telas do Menu: trancado, feito, tempo, somar, presente, seguir, escrever
	lock = { "...kkkkkk...", "..kggggggk..", ".kggkkkkggk.", ".kgk....kgk.", ".kgk....kgk.", "kkkkkkkkkkkk", "kyyyyyyyyyok", "kyyyykkyyyok", "kyyyykkyyyok", "kyyyyykyyyok", "kyoooooooook", "kkkkkkkkkkkk" },
	check = { "............", "..........kk", ".........knn", "kk......knnk", "knk....knnk.", "knnk..knnk..", ".knnkknnk...", "..knnnnk....", "...knnk.....", "....kk......", "............", "............" },
	clock = { "...kkkkkk...", "..kwwwwwwk..", ".kwwwkkwwwk.", "kwwwwkkwwwwk", "kwwwwkkwwwwk", "kwwwwkkwwwwk", "kwwwwkkkkkwk", "kwwwwwkkkkwk", "kwwwwwwwwwwk", ".kwwwwwwwwk.", "..klllllllk.", "...kkkkkk..." },
	plus = { "............", "....kkkk....", "....knnk....", "....knnk....", ".kkkknnkkkk.", ".knnnnnnnnk.", ".knnnnnnnNk.", ".kkkknnkkkk.", "....knnk....", "....knNk....", "....kkkk....", "............" },
	gift = { "..kkk..kkk..", ".kyyykkyyyk.", ".kyk.yy.kyk.", "..kyyyyyyk..", "kkkkkyykkkkk", "krrrryyrrrRk", "kkkkkyykkkkk", ".krrryyrrRk.", ".krrryyrrRk.", ".krrryyrrRk.", ".kRRRooRRRk.", ".kkkkkkkkkk." },
	lens = { "...kkkkk....", "..kgwwwgk...", ".kgcccccgk..", ".kwcwcccwk..", ".kwcccccwk..", ".kwcccccwk..", ".kgcccccgk..", "..kgwwwgkk..", "...kkkkkttk.", "........kttk", ".........ktk", "..........k." },
	pencil = { ".........kk.", "........krrk", ".......kgrrk", "......kygkk.", ".....kyyok..", "....kyyok...", "...kyyok....", "..kyyok.....", ".kssok......", ".kksk.......", ".kkk........", "............" },
	crossbow = { "..kkkkkkkk..", ".kttttttttk.", "kttkkwwkkttk", "ktk.kwwk.ktk", "kk.kkggkk.kk", "k..kwggwk..k", ".kkwkggkwkk.", "....kttk....", "....kttk....", "....kTTk....", "....kTTk....", ".....kk....." },
	sling = { ".kk......kk.", "kttk....kttk", "kttkwwwwkttk", ".kttkrrkttk.", ".kttkrrkttk.", "..kttkkttk..", "..ktttttTk..", "...kttTTk...", "....ktTk....", "....ktTk....", "....ktTk....", "....kkkk...." },
	bow = { "...kkk......", "...kttkk....", "...wkkttk...", "...w..kttk..", "...w...kttk.", "kkkwkkkkkttk", "krrwwwwwwwwk", "kkkwkkkkkttk", "...w...kttk.", "...w..kttk..", "...wkkttk...", "...kttkk...." },
	brasa = { "............", "...kkkkkk...", "..kGGGGGGk..", ".kGGorrGGGk.", ".kGoyyrGrGk.", ".kGryyorrGk.", ".kGGrooyrGk.", ".kGrGryyrGk.", ".kGGGGrrGGk.", "..kGGGGGGk..", "...kkkkkk...", "............" },
	perola = { "............", "...kkkkkk...", "..kmmmmmmk..", ".kmmkkkkmmk.", ".kmkwwwlkmk.", ".kmkwwllkmk.", ".kmkllllkmk.", ".kkkkkkkkkk.", ".kbbbbbbbbk.", "..kbcbbcbk..", "...kkkkkk...", "............" },
	apito = { "............", "............", ".kkkkkkkkkk.", "kyyyyyyyyyyk", "kyykkkkyyook", "kyyyyyyyyok.", ".kkkkyyyyok.", "...kyyyyyok.", "...kyykkyok.", "...kyyyyyok.", "....koooook.", ".....kkkkk.." },
	selo = { "....kkkk....", "..kkggggkk..", ".kgglllgGGk.", ".kglkkkkgGk.", "kglkrrrrkgGk", "kglkrwwrkgGk", "kglkrrrrkgGk", "kggkkkkkkGGk", ".kgggGGGGGk.", ".kkgGGGGGkk.", "..kkkkkkkk..", "............" },
	trevo = { "...kk..kk...", "..knnkknnk..", ".knnnnnnnnk.", ".knnNnnNnnk.", "..kknnnnkk..", ".knnNnnNnnk.", ".knnnnnnnnk.", "..knnkknnk..", "...kkNNkk...", ".....kNk....", ".....kNNk...", "......kk...." },
	lente = { "...kkkkk....", "..kyyyyyk...", ".kycccccyk..", ".kycwcccyk..", ".kycwcccyk..", ".kycccccyk..", "..kyyyyyk...", "...kkkkktk..", "........ktk.", ".........ktk", "..........kk", "............" },
	stew = { "...w..w.....", "....w..w....", "...w..w.....", ".kkkkkkkkkk.", "kGrrnyrrnyGk", "kkkkkkkkkkkk", ".kggggggGGk.", ".kggggggGGk.", ".kggggggGGk.", "..kgggGGGk..", "...kkkkkk...", "............" },
	roast = { "............", "....kkkkk...", "..kkoooookk.", ".kootttttook", ".koottttootk", ".kootttttotk", "..kkoootttk.", ".kwkkkkkkk..", "kwwwk.......", ".kwwk.......", "..kk........", "............" },
	tea = { "....w..w....", "...w..w.....", "....w..w....", "............", "kkkkkkkkk...", "kllllllwkkk.", "kwttttttkwwk", "kwwwwwwwk.wk", "kwwwwwwlkwwk", ".kwwwwlkkkk.", "..kkkkkk....", ".kkkkkkkk..." },
	oil = { "....kkkk....", "....kttk....", "....kwwk....", "..kkkwwkkk..", ".kwwwwwwwwk.", ".kweeeeeewk.", ".kwewweeewk.", ".kwewweeewk.", ".kweeeeeewk.", ".kwwwwwwwwk.", "..kkkkkkkk..", "............" },
	-- falar e ir embora (janela da conversa)
	talk = { "............", ".kkkkkkkkkk.", "kwwwwwwwwwwk", "kwwwwwwwwwwk", "kwbbwbbwbbwk", "kwbbwbbwbbwk", "kwwwwwwwwwwk", "kwwwwwwwwwwk", ".kkwwkkkkkk.", "..kwwk......", "..kwk.......", "...k........" },
	exit = { "kkkkkkk.....", "ktttttk.....", "ktTTTtk.kk..", "ktTTTtk.kwk.", "ktTTTtkkkwwk", "ktTyTtkwwwwk", "ktTTTtkwwwwk", "ktTTTtkkkwwk", "ktTTTtk.kwk.", "ktTTTtk.kk..", "ktttttk.....", "kkkkkkk....." },
	-- Opções: trilha, efeitos, tremor, clarão pela metade, letra, celular e idioma
	music = { "....kkkkkkkk", "....kyyyyyyk", "....kyyyyyyk", "....kykkkkyk", "....kyk..kyk", "....kyk..kyk", "....kyk..kyk", ".kkkkyk.kkyk", "kyyyyykkyyyk", "kyyyyykkyyyk", "kyyyokkkyyok", ".kkkk...kkk." },
	sound = { "......kk....", ".....kwk..c.", "....kwwk...c", "kkkkwwwk.c.c", "kllwwwwk.c.c", "kllwwwwk.c.c", "kllwwwwk.c.c", "kllwwwwk.c.c", "kkkkwwwk.c.c", "....kwwk...c", ".....kwk..c.", "......kk...." },
	shake = { "............", "............", "y..kkkkkk..y", ".y.kcccck.y.", "y..kccwck..y", ".y.kcccck.y.", "y..knccnk..y", ".y.knnnnk.y.", "y..knNNnk..y", ".y.kkkkkk.y.", "............", "............" },
	flash = { ".....yG.....", ".y...yG...G.", "..y.kkkk.G..", "...kwwGGk...", "..kwwwGGGk..", "yykwwwGGGkGG", "yykwwwGGGkGG", "..kwwwGGGk..", "...kwwGGk...", "..y.kkkk.G..", ".y...yG...G.", ".....yG....." },
	letter = { "............", "......kkkkk.", "......kwwwk.", ".....kwwkwwk", ".....kwkkkwk", ".....kwk.kwk", ".kkk.kwkkkwk", "kwwwkkwwwwwk", "kwkwkkwkkkwk", "kwwwkkwk.kwk", "kwkwkkwk.kwk", "kkkkkkkk.kkk" },
	phone = { "..kkkkkkkk..", "..kggggggk..", "..kbbbbbbk..", "..kbbbbnbk..", "..kbbbbnbk..", "..kbbnbnbk..", "..kbbnbnbk..", "..knbnbnbk..", "..kbbbbbbk..", "..kggwwggk..", "..kggggggk..", "..kkkkkkkk.." },
	globe = { "...kkkkkk...", "..kccnnnck..", ".kccnnnnnck.", "kcccnnnnccck", "kcccccnncnnk", "kcnccccccnnk", "knnnccccccnk", "knnnncccccck", "kcnnnccnncck", ".kcnnccnnck.", "..kcncccck..", "...kkkkkk..." },
	north = { ".....kk.....", "....kyyk....", "...kyyyyk...", "..kyyyyyyk..", ".kyyyyyyyyk.", "kkkkyyyykkkk", "...kyyyok...", "...kyyyok...", "...kyyyok...", "...kyyyok...", "...kooook...", "....kkkk...." },
	northeast = { "...kkkkkkkkk", "...kyyyyyyyk", "...kyyyyyyyk", "....kkyyyyyk", "....kyyyyyyk", "...kyyyokyyk", "..kyyyok.kyk", ".kyyyok..kyk", "kyyyok...kkk", "kyyok.......", ".kok........", "..k........." },
	-- Lembranças (Configs/Keepsakes)
	k_spark = { "..y.........", ".....y.kk...", ".y.y..kssk..", "...k..kssk..", "yy.kskkssk..", "...ksskssk..", "..kskssssck.", ".ksskssssck.", ".ksssssssck.", "..ksssssck..", "...kbbbbk...", "...kkkkkk..." },
	k_cat = { ".kk......kk.", ".kok....kok.", ".krokkkkork.", ".kooooooook.", "kooooooooook", "kokkooookkok", "koyyooooyyok", "kooookkooook", ".kwwwkkwwwk.", ".kowwwwwwok.", "..koooooook.", "...kkkkkkk.." },
	k_rush = { "............", "............", "yy.kkkkkkkk.", "...kwwwwwwk.", "y..kkwwwwkk.", "...kwkwwkwk.", "yy.kwwkkwwk.", "...kwwrrwwk.", "y..kwwwwwwk.", "...kkkkkkkk.", "............", "............" },
	k_pebble = { ".......kkk..", "......kglGk.", "......kgGGk.", ".......kkk..", ".kkkkk......", ".kttTk...y..", ".kttTk..y...", ".ktttkkk....", ".ktttwtwkk..", ".kttttttttk.", ".kwwwwwwwwk.", ".kkkkkkkkkk." },
	k_broth = { "...w...w....", "....w...w...", "...w...w....", "............", ".kkkkkkkkkk.", "kooyooooyook", "kwoooynooowk", ".kwwwwwwwwk.", ".kwrwrrwrwk.", "..kwwrrwwk..", "...kwwwwk...", "....kkkk...." },
	k_glass = { "............", ".kkkkkkkkkk.", ".kwcccccwck.", ".kwcckcccck.", ".kwccckccck.", ".kwcckkkcck.", "..kckccckk..", "..kcckcckk..", "..kccckcck..", "...kcccck...", "...kbbbbk...", "...kkkkkk..." },
	k_echo = { "kkkkkkkk....", "kwwwwwwk....", "kwwrrwwk....", "kwwrrwwk....", "kwwwwwwkkkkk", "kwwrrwwkgggk", "kwwwwwwkgGgk", "kkwwkkkkgGgk", ".kwk...kgggk", ".kk....kgGgk", ".......kkgkk", "........kk.." },
	k_relay = { "............", ".kkkkk......", ".kpppk.y....", ".kpwpk.yy...", ".kpppkyyyy..", ".kpppk.yy...", ".kkkkk.y....", "....y.kkkkk.", "...yy.krrrk.", "..yyyykrwrk.", "...yy.krrrk.", "....y.kkkkk." },
	k_stub = { "...kkkk.....", "..knnnnk.kk.", ".knnNnnkknnk", ".kNnnNkknNnk", "..kkkNknNnk.", "....kNNNkk..", ".....kNk....", ".kkkkkNkkkk.", "kgggkkNkkggk", "kgGGGkNkGGgk", "kGGGGGkGGGGk", "kkkkkkkkkkkk" },
	k_gale = { "......kkkkkk", ".....krrryyk", "....krrryyyk", "...krrryyyyk", "...krryyyybk", "...kkyyyybbk", "...kyyyybbk.", "...kkkkkkk..", "..c.........", ".c..c.......", "..cc..c.....", "......c....." },
	k_hunter = { ".kkkkkkkkkk.", ".kyyyyyyyyk.", ".kykykykkyk.", ".kyyyyyyyyk.", ".kykkkkyyyk.", ".kkwwwwkyyk.", ".kkwkwwkooyk", ".kkwwwwkkkyk", ".kywwwwwwkyk", ".kykkkkkkyyk", ".kyyyyyyyyyk", ".kkkkkkkkkkk" },
	k_hush = { "...kkkkkk...", "..kssssssk..", ".kssssssssk.", ".kskksskksk.", ".kssssssssk.", ".ksssskkssk.", ".kssrkssksk.", "..ksskssk...", "...kkkssk...", "....ksssk...", "...kssssk...", "...kkkkkk..." },
	-- passos da Jornada (Configs/Steps): partes do painel, formas das pedras (tom = cor da nota) e o verbo de cada passo
	torch = { "......k.....", ".....kok....", "....koook...", "....koyok...", "...koyyyok..", "...koywyok..", "....koook...", "....kkkkk...", ".....ktk....", ".....ktk....", ".....kTk....", ".....kkk...." },
	torchoff = { "............", "............", "............", "............", "............", "....kkkkk...", "....kGGGk...", "....kkkkk...", ".....ktk....", ".....ktk....", ".....kTk....", ".....kkk...." },
	note1 = { "............", "....kkkk....", "..kkeeeekk..", "..keeeeeek..", ".keewweeeek.", ".keeweeeeek.", ".keeeeeeeek.", ".keeeeeeeek.", "..keeeeeek..", "..kkeeeekk..", "....kkkk....", "............" },
	note2 = { "............", ".....kk.....", "....keek....", "....keek....", "...keeeek...", "...kweeek...", "..kweeeeek..", "..kweeeeek..", ".keeeeeeeek.", ".keeeeeeeek.", ".kkkkkkkkkk.", "............" },
	note3 = { "............", ".kkkkkkkkkk.", ".keeeeeeeek.", ".kewweeeeek.", ".keweeeeeek.", ".keeeeeeeek.", ".keeeeeeeek.", ".keeeeeeeek.", ".keeeeeeeek.", ".keeeeeeeek.", ".kkkkkkkkkk.", "............" },
	note4 = { ".....kk.....", "....keek....", "...keeeek...", "..keweeeek..", ".keweeeeeek.", "keeeeeeeeeek", "keeeeeeeeeek", ".keeeeeeeek.", "..keeeeeek..", "...keeeek...", "....keek....", ".....kk....." },
	ring = { "....kkkk....", "..kkeeeekk..", ".keekkkkeek.", ".kek....kek.", "kek......kek", "kek......kek", "kek......kek", "kek......kek", ".kek....kek.", ".keekkkkeek.", "..kkeeeekk..", "....kkkk...." },
	eye = { "............", "............", "...kkkkkk...", ".kkwwwwwwkk.", "kwwwbbbbwwwk", "kwwbbkwbbwwk", "kwwbbkkbbwwk", "kwwwbbbbwwwk", ".kkwwwwwwkk.", "...kkkkkk...", "............", "............" },
	foot = { "............", "...kkkkk....", "...ktttk....", "...ktttk....", "...ktttk....", "...ktttkk...", "...kttttkkk.", "...kttttttk.", "..kttttttttk", "..kkkkkkkkkk", "..kGGGGGGGGk", "..kkkkkkkkkk" },
	map = { "............", ".kkkkkkkkkk.", ".kswwwwwwsk.", ".kwrwrwwwwk.", ".kwwrwwwtwk.", ".kwrwrwttwk.", ".kwwwwwtwwk.", ".kwttttwwwk.", ".kwtwwwwwkk.", ".kswwwwwkk..", ".kkkkkkkk...", "............" },
	uptree = { "....kssk....", "...kkkkkk...", "..knnnnnnk..", ".knnNnnnnnk.", ".knnnnnNnnk.", ".knNnnnnnnk.", "..knnnNnnk..", "...kkttkk...", "....kttk....", "....kTtk....", "...kkTtkk...", "............" },
	chest = { "............", "..kkkkkkkk..", ".kttttttttk.", "kttttttttttk", "kTTTTTTTTTTk", "kkkkkyykkkkk", "kttttyyttttk", "kttttkkttttk", "kttttttttttk", "kTTTTTTTTTTk", "kkkkkkkkkkkk", "............" },
}
-- o Poço (Configs/Well): ele mesmo, a corda, a mãozinha de quem aponta, a pedra que cumprimenta, a meia perdida e o anzol
for name, g in {
	well = { "....kkkk....", "..kkrrrrkk..", ".krrrrrrrrk.", "kkkkkkkkkkkk", ".kt......tk.", ".kt..kk..tk.", ".kt..kk..tk.", "kkkkkkkkkkkk", "kgGgggGggGgk", "kGGgGGGgGGGk", "kgGgggGggGgk", "kkkkkkkkkkkk" },
	rope = { ".....kssk...", ".....ktsk...", ".....kssk...", ".....kstk...", "....kkkkk...", "...ksssstk..", "..kstkkkssk.", "..kssk.kstk.", "..kstkkkssk.", "...ksstssk..", "....kkkkk...", "............" },
	sack = { "....kkkk....", "....ktTk....", ".....rr.....", "....kttk....", "...ktttTk...", "..ktttttTk..", ".ktttyyttTk.", ".kttyooytTk.", ".kttyooytTk.", ".ktttyyttTk.", "..kTttttTk..", "...kkkkkk..." },
	hand = { "....k.k.....", "..kkskskk...", ".ksksksksk..", ".ksksksksk..", ".kskskskskk.", ".ksssssssksk", ".ksssssssssk", ".ksssssssssk", ".kssssssssk.", "..kssssssk..", "...ksssssk..", "...kkkkkkk.." },
	rockhand = { "............", "...kkkkk....", "..kgggggk...", ".kggwkwggk..", ".kggkkkgggk.", "kgggggggggkk", "kggkkkkgggGk", "kgksssskgGGk", "kgkskskskGGk", "kGkssssskGGk", "kGGkkkkkGGGk", "kkkkkkkkkkkk" },
	sock = { "....kkkkkk..", "....kwrwrk..", "....krrrrk..", "....kwwwwk..", "....krrrrk..", "....kwwwwk..", "...kkrrrrk..", ".kkwwwwwwk..", "krrrrrrrrk..", "kwwwwwwwk...", "krrrrrkk....", ".kkkkk......" },
	hook = { "......kk....", ".....kggk...", ".....kkkk...", ".....kgk....", ".....kgk....", ".....kgk....", ".....kgk..k.", ".....kgk.kgk", ".....kgk.kgk", ".....kggkkgk", "......kgggk.", ".......kkk.." },
} do MORE[name] = g end
-- o catavento: uma pá, girada quatro vezes
do
	local q = { "..kkk.", ".kelk.", "keelk.", "keeekk", "kkeeek", ".kkkkw" }
	local g = {}
	for y = 1, 12 do
		local row = ""
		for x = 1, 12 do
			local a, b = x, y
			for _ = 1, 3 do if a > 6 or b > 6 then a, b = b, 13 - a end end -- traz o ponto de volta para a primeira pá
			row ..= q[b]:sub(a, a)
		end
		g[y] = row
	end
	MORE.vane = g
end
for name, g in MORE do G[name] = g end
for name, g in G do assert(#g == 12, name) for i, r in g do assert(#r == 12, name .. i) end end
function I.has(name: string): boolean return G[name] ~= nil end
-- desenha o ícone num quadro transparente do tamanho pedido
-- tone: a cor do que muda (o líquido do óleo)
function I.put(parent: Instance, name: string, size: number, pos: UDim2, z: number?, tone: Color3?): Frame
	local h = Instance.new("Frame")
	h.Name = "Icon" h.BackgroundTransparency = 1 h.BorderSizePixel = 0 h.Size = UDim2.fromOffset(size, size) h.Position = pos h.ZIndex = z or 2
	local pal = PAL
	if tone then pal = table.clone(PAL) pal.e = tone end
	Pixel.render(G[name] or G.star, pal, h)
	h.Parent = parent
	return h
end
return I
