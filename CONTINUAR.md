# Vault Raiders: onde paramos e como continuar

Foto do projeto tirada em 26/12/2026, à noite. O trabalho **passou para o PC do dannd** (`C:\VaultRaiders`); no PC antigo tudo foi parado.

## Para você (leia só isto)

1. No GitHub, clique em **Code > Download ZIP** e extraia a pasta (ou copie a pasta `VaultRaiders` por pen drive).
2. Instale o **Roblox Studio** e entre na sua conta.
3. Para **jogar**, dê dois cliques em `JOGO_ESTAVEL.rbxl` e aperte Play (F5).
4. Para **continuar com o Claude**, abra o app do Claude nesse PC, escolha a pasta `VaultRaiders` e mande:

> Leia o arquivo CONTINUAR.md inteiro e continue o projeto de onde paramos. Fale comigo em português.

| Arquivo ou pasta | O que é |
|---|---|
| `JOGO_ESTAVEL.rbxl` | Versão de antes das novidades de hoje. É a que foi jogada no Studio. **Use esta para jogar.** |
| `JOGO_EM_ANDAMENTO.rbxl` | Versão com as novidades pela metade. Pode dar erro. |
| `projeto/` | Todo o código e as ferramentas |
| `projeto/prints/` e `imagens/` | Prints, GIFs e o visual de cada coisa |
| `continuar/relatorios/` | O que cada agente entregou e o que falta ligar (em inglês) |
| `continuar/roteiros/` | As instruções completas dadas aos agentes, para repetir uma parte se precisar |

O PC antigo não mexe mais no código. Continue só neste. Repositório: https://github.com/PotatoInsanoDEV/VaultRaiders

---

## Para o Claude que vai continuar

### O jogo
RPG de masmorra em anime para Roblox, PC e celular, **original**, do mesmo gênero de "Treasure Quest" (só referência de gênero e qualidade; não copiar nomes, personagens nem arte). Cidade de Aurora como lobby, escolha de classe (Guerreiro, Mago, Arqueiro, Guardião), dois portais: Cofre de Cristal (ondas, chefe a cada 4) e Catacumbas Estelares (salas até o chefe). Loja, forja, roleta, cápsulas, troca entre jogadores, guildas, skins, transformação (F), supremo (R).

### Preferências do dono do projeto (valem sempre)
- Falar em **português do Brasil**, simples: é iniciante em Roblox e muitas vezes está no celular. Mandar print ou GIF sempre que algo ficar pronto.
- Padrão visual: anime/cartoon com acabamento AAA. Já reclamou de "cara de protótipo", "bonecos lego/massinha", "anão gordo", "tudo quadrado". Efeitos bem chamativos.
- **Gosta dos monstros**: não mexer em EnemyFactory, EnemySkin e EnemyVisuals.
- Estilo dos heróis aprovado: "modelo C", mais cartoon e anime.
- Não baixar arquivos sem perguntar antes. Não assinar serviços. Nada de script de terceiros.

### Design
- **Painéis**: preto com pinceladas e borda de fogo laranja, letras inclinadas, cor da borda pela raridade. Tudo sai de `src/Client/HudKit.lua` (pinturas com `src/Shared/PaintKit.lua`). Ver `projeto/prints/ferreiro.png`, `passivas.png`, `altar_janela.png`.
- **Mundo**: malhas low-poly de cores vivas feitas por código (`src/Shared/MeshKit.lua`, `src/Client/Arena/Quarry.lua`). Ver `projeto/prints/altar_cidade.png`.
- **Efeitos**: desenho com contorno preto, formas afiadas, cor do elemento: `Energy.lua`, `SkillArt/Kit.lua`.
- **Raridade**: Comum, Rara, Épica, Lendária, Mítica. Elementos: Aço, Safira, Sangue, Gelo, Fogo, Raio, Vazio, Sol, Dragão, Estrela.
- As armas são 12 ids; cada classe vê espada, cajado, arco ou maça.

### Regras decididas pelo dono
1. **Duas habilidades por arma**: Q (ataque) e C (muitas são buff: velocidade, imune, dano...). Mais rara = muito mais forte. São 96 em `src/Shared/WeaponSkills.lua`; a segunda tem o id da arma com "2" no fim.
2. **Altar das Runas**: duas armas da mesma classe trocam de habilidade por ouro; nada se perde. Primeira com primeira, segunda com segunda.
3. **Ferreiro**: nível da arma só com ouro, cada nível mais caro (12%); refino +1 a +10 com ouro e materiais, nunca falha, aumenta a habilidade e libera níveis (10 até 50). Regras em `src/Shared/WeaponPower.lua`.
4. **Passivas**: ramos Alcance, Sorte e Dano; pontos ao subir de nível, distribuídos pelo jogador. Existem passivas **só VIP**, visíveis e trancadas com aviso. Falta criar o Game Pass e pôr o número em `src/Shared/VipData.lua`.
5. **Mira**: mira na tela, círculo no chão no tamanho real da área, projéteis seguem a mira. Segurar mostra, soltar lança, toque rápido lança direto. Golpe normal: segurar o botão, sem precisar clicar no monstro.
6. **Armas boas só de chefes e eventos**: a loja vende só comuns; épicas e lendárias em chefes; míticas em chefes de evento (e raramente em ondas altas). Forja só de armadura. Tabelas em `src/Shared/LootData.lua`.
7. **Preview** de skins, armas e habilidades em loja, forja e cápsulas (botão VER).
8. **Auras e brilhos** diferentes por arma, e **transformação** diferente e mais chamativa por arma.

Pergunta em aberto, sem resposta dele: subir de nível não aumenta vida nem dano (hoje só libera armas e dá ponto de passiva). Sugestão feita: uns 3% por nível.

### Situação nesta foto
Nada da lista "fora do Studio" foi visto dentro do Roblox ainda.

| Parte | Situação |
|---|---|
| Cidade, heróis, monstros, skins, masmorras, roleta, cápsulas, supremo, transformação antiga, chefe das Catacumbas | Prontos e vistos no Studio |
| Placas cinza nas Catacumbas (`CatacombBuilder.lua`) e cidade sem chão na volta (`ArenaArt.client.lua`) | Corrigido, falta ver no Studio |
| Altar, passivas, preview VER, auras, transformações por arma | Prontos, testados fora do Studio |
| Ferreiro (nível e refino) | Pronto e revisado, servidor já ligado. **Falta** ligar no Main (2 linhas) e o brilho em +4, +7 e +10, prometido na janela: ninguém lê o atributo `WeaponRefine` no cliente |
| Combate no servidor: mira, segunda habilidade, buffs (`BuffService`) | Pronto e testado |
| Mira no cliente (`Aim`, `AimMarks.client`, `Attack.client`) | Pronta, **ainda não ligada** ao SkillBar e ao Main |
| Desenhos das primeiras habilidades | Guerreiro e Arqueiro prontos. Mago e Guardião escritos; o agente foi parado na conferência final das imagens |
| Desenhos das segundas habilidades de ataque (`SkillArt/Second.lua`) | Escritos; parado na conferência final. **Não ligados**: `artOf` em `SkillFx.lua` só procura no arquivo da classe; falta procurar também em `Second.lua` (uma tabela por classe) |
| Buffs: aura, ícones e painel (`BuffAura.client`, `BuffArt`, `BuffLook`, `BuffPieces`, `BuffIcons`, `BuffHud.client`) | Escritos; parado ao conferir o painel (`BuffHud`) em 3 telas |
| Drops e eventos (`LootData`, `EventService`, `EventHud.client`, `EventWorld.client`, `EventArt`) | Escritos; parado na conferência final |

Os agentes parados não deixaram relatório: magias-Mage, magias-Tank, buffs, ataques2 e drops. As instruções que receberam estão em `continuar/roteiros/`, e os rascunhos e cenas de teste em `continuar/rascunhos/`. A revisão geral ("prova") desses roteiros **não foi feita**.

### O que falta, em ordem
1. Revisar as 5 partes paradas acima (ler o código, gerar as imagens, corrigir).
2. Ligar as partes. As linhas exatas estão em `continuar/relatorios/`:
   - `mira.md` e `combate.md`: `Main.client.lua` (tirar o clique que chama `RequestAttack`, senão bate duas vezes), `SkillBar.client.lua` (segundo botão, tecla C, segurar e soltar com `Aim`), `HeroAnimator.client.lua`, `SkillCasts.client.lua`, `SkillFx.lua` (crescer com `SkillReach`), `Vfx.client.lua`.
   - `ferreiro-prova.md`: `ForgePrompt` e `Kit.OpenForge` no Main; mostrar nível e refino na loja e na troca. **Não** rodar o `wire.py` citado no relatório antigo.
   - `passivas.md`: `PassiveTree.Enlarge`. Escolher uma só forma de crescer o desenho, para não crescer duas vezes.
   - Segunda habilidade nas janelas: cartão, loja, altar (escolher Q ou C), troca, VER.
   - Textos antigos do altar que dizem que a loja e a forja dão armas boas.
   - `tools/preview/gui.mjs`: juntar as duas mudanças de `continuar/rascunhos/mira/gui2.mjs`.
3. Rodar todos os testes e corrigir.
4. Equilíbrio: o Arqueiro ficou forte demais nos testes (vence sem supremo; os outros três não), e os supremos somam o bônus inteiro da arma a cada golpe.
5. Testar no Studio: Q e C de várias armas, mira, buffs, auras, transformações, altar, ferreiro, passivas, VER, evento, drops, chefe, morte e volta, **troca com 2 jogadores** (Servidor local), **celular** (emulador) e o desempenho.
6. Tirar as teclas de teste, salvar o jogo, mandar prints e GIFs.
7. Depois: sons e música (não há nenhum), mais itens por classe, publicar e testar o salvamento.

### Como trabalhar
- Precisa de **Node.js** (testes e imagens fora do Studio) e **Python** (scripts pequenos). Só Windows: as imagens usam fontes de `C:/Windows/Fonts`.
- Dentro de `projeto/`: `./tools/rojo.exe serve default.project.json`, e no Studio conectar pelo plugin Rojo. Se faltar o plugin, `tools/Rojo.rbxm` vai em `%LOCALAPPDATA%/Roblox/Plugins`. O Rojo não atualiza um teste já rodando: parar, editar, dar Play de novo.
- Montar o arquivo do jogo: `./tools/rojo.exe build -o jogo.rbxl`
- Testes: `node tools/preview/check.mjs`, `combat.mjs`, `trade.mjs`, `blacksmith.mjs`, `passives.mjs` (todos em `tools/preview/`). Imagens: `run.mjs` (3D) e `gui.mjs` (telas); ver `tools/preview/README.md`.
- Resultado nesta foto: check ok em 169 arquivos; combate, troca (183), ferreiro (169) e passivas (281) com 0 falhas; o jogo monta. O combate inteiro leva uns 3 minutos.
- Os caminhos `C:/Users/gabri/...` nos relatórios e roteiros são do PC antigo: o projeto agora é a pasta `projeto/`, e os rascunhos úteis estão em `continuar/rascunhos/`.
- Enviar ao GitHub: a pasta baixada por ZIP não tem histórico. Para enviar, clonar o repositório e trabalhar no clone; o dono faz o próprio login.
- Teclas de teste: `python tools/tour.py on` liga, `python tools/tour.py` tira. Já estão fora desta cópia.
- Limites do Studio: malhas com até 60 mil normais e 20 mil triângulos, poucas ao mesmo tempo; sempre passar por Quarry, MeshKit e PaintKit.
- No Studio o jogador recebe todas as skins de propósito (`PlayerDataService`).
- Para publicar: em Experience Settings > Security, ligar "Allow Mesh / Image APIs".
