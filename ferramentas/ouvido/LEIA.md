# Ouvir o jogo sem ouvidos

Grava só o som do Studio (nada do resto do PC) e mede.

1. No Studio: volume do jogo em 10 (Esc, Config.) e a opção "Only Play Audio from Window in Focus" desligada. Para não fazer barulho no quarto, `volume.exe <pid do Studio> 0.02` e gravar com ganho 50. **No fim, devolver os três:** 0, ligada, `volume.exe <pid> 1`.
2. No Client, ligar o registro: cada som tocado escreve `OUVE s <ms> <arquivo> <velocidade> <volume>` e cada aviso `OUVE a <ms> <atributo> <valor>` (o ms é `DateTime.now().UnixTimestampMillis`). Morre quando o Play para.
3. `ouvido.exe <pid> <segundos> <saida.wav> [ganho]`
4. `ouve.py <wav> [desenho.jpg|-] [inicio] [fim]`: volume (LUFS), pico, energia por faixa. `estereo.py <wav>`: abertura do estéreo e volume por minuto.
5. `faixas.py <wav> <registro do Studio> [sons]`: quanto cada som passa da música, na melhor faixa. Meta dos avisos de golpe: 12 dB no meio e 6 dB nos piores 10%.
6. `espectro.py <wav> <registro> cue,hold,go,...`: melhor que `faixas.py` para sons que vêm logo depois de um golpe: compara com os 0,2 s de antes. `envelope.py`: em que instante o som sai de verdade depois do pedido.
7. `musica.py <wav> <registro>`: corta a gravação em mapa, luta comum e cada fase de Chefe e mede volume, grave, brilho, batidas e notas de cada pedaço.

**Som que chega atrasado:** um `AudioPlayer` novo, com arquivo que ninguém mais segura, leva uns 0,3 s para tocar. Por isso `Lib/Sfx` guarda um tocador parado por arquivo (`SoundService.SfxBank`).

Python: `.venv-video` com `PYTHONIOENCODING=utf-8`. Registro do Studio: o mais novo em `%LOCALAPPDATA%\Roblox\logs`.
