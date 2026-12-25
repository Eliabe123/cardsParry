--!strict
-- Os 6 avisos rápidos da luta em grupo (docs/jogo/9-coop.md). Frase nova: só acrescentar aqui, o botão nasce sozinho.
export type Line = { icon: string, pt: string, en: string }
local Q: { Line } = {
	{ icon = "parry", pt = "Vou no Parry!", en = "Going for Parry!" },
	{ icon = "overdrive", pt = "Quebra agora!", en = "Break it now!" },
	{ icon = "wait", pt = "Espera!", en = "Wait!" },
	{ icon = "heart", pt = "Me levanta!", en = "Pick me up!" },
	{ icon = "seal", pt = "Vou capturar!", en = "Capturing it!" },
	{ icon = "star", pt = "Boa!", en = "Nice one!" },
}
return Q
