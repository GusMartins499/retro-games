# retro-games

Configuração e saves dos meus emuladores (PS1, PS2, SNES e N64) no Linux, para
reinstalar tudo depois de formatar o PC.

- **ES-DE**: o menu, que lista os jogos e abre o emulador certo.
- **RetroArch** (Flatpak) com os cores PCSX ReARMed / Beetle PSX HW (PS1),
  Snes9x (SNES) e Mupen64Plus-Next (N64).
- **PCSX2** (Flatpak) para o PS2.

As ROMs e BIOS **não** ficam aqui.

## Instalar

```sh
git clone https://github.com/GusMartins499/retro-games.git ~/www/retro-games
~/www/retro-games/install.sh
```

Depois copie as ROMs para `~/ROMs/{psx,snes,n64,ps2}` e abra o **ES-DE** pelo menu
de aplicativos.

O script pode ser rodado de novo sem problema: ele pula o que já está instalado.

## O que fica no repositório

| Pasta | Conteúdo |
|---|---|
| `saves/` | saves dos jogos e memory cards do PS1 e PS2, separados por emulador |
| `states/` | save states do RetroArch |
| `es-de/settings/` | configurações do ES-DE |
| `es-de/gamelists/` | escolha de emulador por sistema, favoritos e tempo de jogo |

O `install.sh` aponta o RetroArch para `saves/` e `states/` e cria links de
`~/ES-DE/settings` e `~/ES-DE/gamelists` para `es-de/`.

## Backup dos saves

```sh
~/www/retro-games/backup.sh
```

Faz commit e push de tudo que mudou em `saves/`, `states/` e `es-de/`.

## ROMs

- PS1: `.cue` + `.bin`, `.chd` ou `.pbp`, nunca `.rar` ou `.zip`. Para um jogo
  com vários `.bin` aparecer uma vez só no ES-DE, coloque os arquivos numa pasta
  com o nome do `.cue`, por exemplo:
  `psx/Road Rash (USA).cue/Road Rash (USA).cue` e `.../Road Rash (USA).bin`.
- SNES: `.sfc`, `.smc` ou `.zip`.
- N64: `.z64`, `.n64`, `.v64` ou `.zip`.
- PS2: `.iso` ou `.chd`. O PCSX2 não abre `.zip`: extraia o `.iso` antes.

## PS1 e BIOS

O PS1 usa o **PCSX ReARMed**, que funciona sem BIOS. Com uma BIOS
(`scph5501.bin`) em `~/.var/app/org.libretro.RetroArch/config/retroarch/system/`,
dá para trocar para o **Beetle PSX HW** no ES-DE (*Other settings → Alternative
emulators*), que tem compatibilidade melhor.

O memory card 1 é criado sozinho por jogo (`saves/PCSX-ReARMed/<jogo>.srm`) e o
card 2 é compartilhado (`saves/PCSX-ReARMed/pcsx-card2.mcd`).

## PS2

O PS2 usa o **PCSX2** e precisa de BIOS. Coloque a BIOS em
`~/.var/app/net.pcsx2.PCSX2/config/PCSX2/bios/`. Se houver uma instalação antiga
em `~/.config/PCSX2`, o `install.sh` copia as BIOS e os memory cards de lá. A
BIOS padrão é a `scph39001.bin` (USA). Para jogos europeus, troque em
*Settings → BIOS* no PCSX2.

Os memory cards ficam em `saves/PCSX2/memcards/` e os save states em
`states/PCSX2/`. O controle 1 já vem mapeado para o primeiro controle conectado.
