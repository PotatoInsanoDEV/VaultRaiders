# Vault Raiders: onde paramos e como continuar

Foto do projeto tirada em 26/12/2026, no fim da tarde.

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

Atenção: os agentes do PC antigo continuam trabalhando depois desta foto. Escolha **um** PC para continuar. Se os dois mexerem no código, viram duas versões diferentes.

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
| Parte | Situação |
|---|---|
| Cidade, heróis, monstros, skins, masmorras, roleta, cápsulas, supremo e transformação antiga | Prontos e vistos no Studio |
| Chefe das Catacumbas, recompensa e volta à cidade | Testado no Studio |
| Placas cinza na entrada das Catacumbas (`CatacombBuilder.lua`) e cidade sem chão na volta (cortina em `ArenaArt.client.lua`) | Corrigido, falta ver no Studio |
| Altar, ferreiro, passivas, preview VER, servidor das primeiras habilidades | Prontos, só testados fora do Studio |
| Desenhos das 48 primeiras habilidades | Escritos nos 4 arquivos de `src/Client/SkillArt`; os agentes não tinham terminado de revisar |
| Transformações por arma (`Awakenings/`, `AwakeningForms.lua`) | Prontas, 40 formas, falta ver no Studio |
| Auras por arma (`WeaponAura.lua`) | Desenhadas (ver `prints/auras_armas.png`), revisão não terminada, falta ver no Studio |
| Mira (`Aim.lua`, `AimMarks.client.lua`, `Attack.client.lua`) | Escrita, em andamento, **ainda não ligada** ao SkillBar e ao Main |
| Segunda habilidade: regras no servidor | Em andamento |
| Segunda habilidade: aura dos buffs (`BuffAura.client.lua`) | Começada |
| Segunda habilidade: ícones, painel de buffs, desenhos dos ataques (`BuffIcons`, `BuffHud`, `SkillArt/Second`) | **Não existem ainda** |
| Drops e eventos: tabelas e servidor (`LootData.lua`, `EventService.lua`) | Escritos, em andamento |
| Aviso e painel do evento (`EventHud.client.lua`) | **Não existe ainda** |

### O que falta, em ordem
1. Terminar as partes "em andamento". As instruções completas estão em `continuar/roteiros/` (troque o caminho antigo do projeto pelo novo).
2. Ligar as partes. Linhas exatas em `continuar/relatorios/` (passivas, ferreiro-janela). Principais:
   - `Main.client.lua`: tirar o bloco de clique que chama `RequestAttack` (vira `Attack.client.lua`), tirar `ForgePrompt` da lista de janelas e criar `Kit.OpenForge`.
   - `SkillBar.client.lua`: botão da segunda habilidade (tecla C, aviso "ability2"), segurar/soltar/arrastar com `Aim`.
   - Segunda habilidade nas janelas: cartão da habilidade, loja, altar (escolher Q ou C), troca, VER.
   - Textos antigos do altar que dizem que a loja e a forja dão armas boas.
   - O desenho da habilidade precisa crescer junto com a passiva de alcance.
3. Rodar todos os testes (abaixo) e corrigir.
4. Testar no Studio: habilidades Q e C de várias armas, mira, buffs, auras, transformações, altar, ferreiro, passivas, VER, evento, drops, chefe, morte e volta, **troca com 2 jogadores** (Servidor local) e **celular** (emulador).
5. Tirar as teclas de teste, salvar o jogo, mandar prints e GIFs.
6. Depois: sons e música (não há nenhum), mais itens por classe, publicar e testar o salvamento.

### Como trabalhar
- Precisa de **Node.js** (testes e imagens fora do Studio) e **Python** (scripts pequenos). Só Windows: as imagens usam fontes de `C:/Windows/Fonts`.
- Dentro de `projeto/`: `./tools/rojo.exe serve default.project.json`, e no Studio conectar pelo plugin Rojo. Se faltar o plugin, `tools/Rojo.rbxm` vai em `%LOCALAPPDATA%/Roblox/Plugins`. O Rojo não atualiza um teste já rodando: parar, editar, dar Play de novo.
- Montar o arquivo do jogo: `./tools/rojo.exe build -o jogo.rbxl`
- Testes: `node tools/preview/check.mjs`, `combat.mjs`, `trade.mjs`, `blacksmith.mjs`, `passives.mjs` (todos em `tools/preview/`). Imagens: `run.mjs` (3D) e `gui.mjs` (telas); ver `tools/preview/README.md`.
- Resultado nesta foto: check ok em 163 arquivos; troca 158/0; ferreiro 166/0; passivas 281/0; combate com **2 falhas** ("the skill shown follows the equipped weapon, not the look"), na parte de drops que estava sendo editada.
- Teclas de teste: `python tools/tour.py on` liga, `python tools/tour.py` tira. Já estão fora desta cópia.
- Limites do Studio: malhas com até 60 mil normais e 20 mil triângulos, poucas ao mesmo tempo; sempre passar por Quarry, MeshKit e PaintKit.
- No Studio o jogador recebe todas as skins de propósito (`PlayerDataService`).
- Para publicar: em Experience Settings > Security, ligar "Allow Mesh / Image APIs".
