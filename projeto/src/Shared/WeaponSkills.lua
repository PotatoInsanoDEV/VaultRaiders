-- The two skills of every weapon: the first (button Q) attacks, the second (button C) is
-- often a buff. A weapon id is a sword, staff, bow or mace depending on the class, so each
-- class has its own pair for each id. The id of a first skill is the id of the weapon it
-- was born in; that of a second skill is the same with a "2" behind it. The save keeps
-- only what was changed at the altar, by the same names: data.WeaponSkills["IronSword"]
-- = "FrostFang", data.WeaponSkills["IronSword2"] = "FrostFang2".
--
-- Kind says how the server deals the damage (Services/SkillService) and what shape the
-- art follows (Client/SkillArt/<Class>):
--   Nova   around the hero               Blast  at the point Range ahead
--   Line   forward: Range long, Width wide   Dash   the same, and the hero runs through it
--   Spin   around the hero while he walks    Rain   over the point Range ahead
--   Vortex the same, and pulls the monsters  Chain  jumps between monsters, Hop studs apart
--   Volley one shot for each monster in front (at most two each)
--   Ward   a shield: Reduction for Duration, Taunt = radius that draws the monsters
--   Buff   strengthens the hero for Duration, no blow of its own
-- Damage is per hit; Ticks hits come Interval apart, the first at Contact.
-- Extras: Burn { damage per second, seconds }, Slow { share, seconds }, Stun seconds,
-- Heal share of the caster's health, Push studs.
-- Buff, on any Kind, lasts Duration seconds from the cast: Speed and Power are shares added
-- to the walk and to all damage, Haste the share cut from the basic attack's cooldown, Steal
-- the share of the damage dealt that heals, Regen the share of the health healed per second,
-- Immune the seconds without taking damage, Hidden the seconds in which monsters lose the
-- hero (his own blow ends it), Party the radius in which allies get it all but Immune and
-- Hidden. Ready = true readies the first skill again.
-- Move is the body motion (Heroes/Motion): Slam Spin Dash Cast Raise Shoot.

local ItemData = require(script.Parent.ItemData)

local rgb = Color3.fromRGB
local WeaponSkills = {}

WeaponSkills.Elements = {
	Steel = { Name = "Aço", Color = rgb(255, 170, 70) },
	Royal = { Name = "Safira", Color = rgb(60, 130, 255) },
	Blood = { Name = "Sangue", Color = rgb(235, 40, 60) },
	Ice = { Name = "Gelo", Color = rgb(90, 215, 255) },
	Fire = { Name = "Fogo", Color = rgb(255, 100, 24) },
	Storm = { Name = "Raio", Color = rgb(140, 110, 255) },
	Void = { Name = "Vazio", Color = rgb(190, 50, 255) },
	Sun = { Name = "Sol", Color = rgb(255, 205, 50) },
	Dragon = { Name = "Dragão", Color = rgb(255, 36, 36) },
	Star = { Name = "Estrela", Color = rgb(80, 255, 225) },
}

-- element of the weapon itself (its aura) and of its own skill
WeaponSkills.ElementOf = {
	RustySword = "Steel", IronSword = "Steel", SoldierSword = "Steel", KnightBlade = "Royal", RedcliffSword = "Blood", FrostFang = "Ice",
	FlameEdge = "Fire", StormCleaver = "Storm", VoidReaper = "Void", SolarBrand = "Sun", DragonFury = "Dragon", CelestialEdge = "Star",
}

local CONTACT = { Warrior = 0.36, Mage = 0.52, Archer = 0.47, Tank = 0.3 }

local SKILLS = {
	Warrior = {
		RustySword = { Name = "Investida Sísmica", Kind = "Nova", Move = "Slam", Cooldown = 8, Damage = 40, Radius = 12, Text = "Golpeia o chão e atinge todos ao redor." },
		IronSword = { Name = "Estocada de Ferro", Kind = "Dash", Move = "Dash", Cooldown = 7, Damage = 45, Range = 18, Width = 7, Text = "Avança e atravessa os inimigos no caminho." },
		SoldierSword = { Name = "Redemoinho de Aço", Kind = "Spin", Move = "Spin", Cooldown = 8, Damage = 14, Ticks = 4, Interval = 0.25, Radius = 9, Text = "Gira a lâmina enquanto anda." },
		KnightBlade = { Name = "Lâmina Crescente", Kind = "Line", Move = "Slam", Cooldown = 8, Damage = 75, Range = 34, Width = 9, Text = "Lança uma meia-lua que corta tudo à frente." },
		RedcliffSword = { Name = "Sede de Redcliff", Kind = "Nova", Move = "Spin", Cooldown = 9, Damage = 70, Radius = 11, Heal = 0.12, Text = "Corte circular que devolve vida." },
		FrostFang = { Name = "Prisão Glacial", Kind = "Nova", Move = "Slam", Cooldown = 10, Damage = 70, Radius = 13, Stun = 1.6, Text = "Espinhos de gelo congelam quem está perto." },
		FlameEdge = { Name = "Rastro Infernal", Kind = "Dash", Move = "Dash", Cooldown = 9, Damage = 95, Range = 26, Width = 9, Burn = { 15, 4 }, Text = "Avança em chamas e deixa tudo queimando." },
		StormCleaver = { Name = "Passo do Relâmpago", Kind = "Chain", Move = "Slam", Cooldown = 9, Damage = 140, Hits = 6, Range = 24, Hop = 14, Stun = 0.4, Text = "O raio salta de inimigo em inimigo." },
		VoidReaper = { Name = "Fenda do Nada", Kind = "Vortex", Move = "Slam", Cooldown = 12, Damage = 40, Ticks = 6, Interval = 0.3, Range = 14, Radius = 15, Text = "Rasga o ar e suga os inimigos para dentro." },
		SolarBrand = { Name = "Queda do Sol", Kind = "Blast", Move = "Slam", Cooldown = 13, Damage = 200, Range = 18, Radius = 17, Burn = { 20, 3 }, Heal = 0.1, Text = "Um sol cai à sua frente e explode." },
		DragonFury = { Name = "Rugido do Dragão", Kind = "Line", Move = "Cast", Cooldown = 13, Damage = 62, Ticks = 5, Interval = 0.25, Range = 36, Width = 20, Burn = { 25, 4 }, Text = "Uma cabeça de dragão cospe fogo sem parar." },
		CelestialEdge = { Name = "Mil Cortes Celestiais", Kind = "Rain", Move = "Raise", Cooldown = 14, Damage = 42, Ticks = 10, Interval = 0.15, Range = 12, Radius = 20, Text = "Espadas de estrela cortam a área inteira." },
	},
	Mage = {
		RustySword = { Name = "Explosão Arcana", Kind = "Blast", Move = "Cast", Cooldown = 10, Damage = 55, Range = 40, Radius = 14, Text = "Uma esfera que explode à distância." },
		IronSword = { Name = "Trio de Centelhas", Kind = "Volley", Move = "Cast", Cooldown = 8, Damage = 48, Hits = 3, Range = 40, Text = "Três centelhas perseguem os inimigos." },
		SoldierSword = { Name = "Lança de Luz", Kind = "Line", Move = "Cast", Cooldown = 9, Damage = 58, Range = 45, Width = 5, Text = "Um raio reto que atravessa todos." },
		KnightBlade = { Name = "Prisma de Safira", Kind = "Chain", Move = "Cast", Cooldown = 9, Damage = 85, Hits = 5, Range = 38, Hop = 14, Text = "O cristal reflete de inimigo em inimigo." },
		RedcliffSword = { Name = "Sifão Rubro", Kind = "Blast", Move = "Raise", Cooldown = 10, Damage = 80, Range = 34, Radius = 12, Heal = 0.12, Text = "Explode em sangue e devolve vida." },
		FrostFang = { Name = "Nevasca", Kind = "Rain", Move = "Raise", Cooldown = 11, Damage = 24, Ticks = 6, Interval = 0.35, Range = 32, Radius = 15, Slow = { 0.5, 2.5 }, Text = "Lanças de gelo caem e deixam todos lentos." },
		FlameEdge = { Name = "Meteoro", Kind = "Blast", Move = "Raise", Cooldown = 11, Damage = 125, Range = 36, Radius = 15, Burn = { 16, 4 }, Text = "Um meteoro cai e incendeia a área." },
		StormCleaver = { Name = "Julgamento da Tormenta", Kind = "Chain", Move = "Raise", Cooldown = 11, Damage = 150, Hits = 8, Range = 40, Hop = 16, Stun = 0.4, Text = "Trovões saltam entre oito inimigos." },
		VoidReaper = { Name = "Horizonte de Eventos", Kind = "Vortex", Move = "Cast", Cooldown = 13, Damage = 44, Ticks = 7, Interval = 0.3, Range = 30, Radius = 17, Text = "Abre um buraco negro que puxa e esmaga." },
		SolarBrand = { Name = "Supernova", Kind = "Blast", Move = "Raise", Cooldown = 14, Damage = 215, Range = 32, Radius = 20, Burn = { 20, 4 }, Text = "Uma estrela nasce, encolhe e explode." },
		DragonFury = { Name = "Serpente Dracônica", Kind = "Line", Move = "Cast", Cooldown = 14, Damage = 85, Ticks = 4, Interval = 0.2, Range = 50, Width = 14, Burn = { 25, 4 }, Text = "Um dragão de fogo voa devorando a linha." },
		CelestialEdge = { Name = "Chuva de Constelações", Kind = "Rain", Move = "Raise", Cooldown = 15, Damage = 58, Ticks = 12, Interval = 0.2, Range = 32, Radius = 22, Text = "As estrelas do céu caem uma por uma." },
	},
	Archer = {
		RustySword = { Name = "Chuva de Flechas", Kind = "Volley", Move = "Shoot", Cooldown = 9, Damage = 20, Hits = 5, Range = 35, Text = "Uma rajada que acerta vários inimigos à frente." },
		IronSword = { Name = "Flecha Perfurante", Kind = "Line", Move = "Shoot", Cooldown = 8, Damage = 50, Range = 45, Width = 4, Text = "Atravessa todos em linha reta." },
		SoldierSword = { Name = "Flecha de Estilhaços", Kind = "Blast", Move = "Shoot", Cooldown = 9, Damage = 48, Range = 24, Radius = 11, Text = "Explode em estilhaços onde cai." },
		KnightBlade = { Name = "Falcão de Safira", Kind = "Chain", Move = "Shoot", Cooldown = 9, Damage = 80, Hits = 5, Range = 38, Hop = 14, Text = "Um falcão ataca um inimigo após o outro." },
		RedcliffSword = { Name = "Flecha Vampira", Kind = "Line", Move = "Shoot", Cooldown = 9, Damage = 80, Range = 45, Width = 6, Heal = 0.1, Text = "Bebe a vida de quem atravessa." },
		FrostFang = { Name = "Seta da Era Glacial", Kind = "Blast", Move = "Shoot", Cooldown = 10, Damage = 75, Range = 36, Radius = 12, Stun = 1.5, Text = "Congela a área em um bloco de gelo." },
		FlameEdge = { Name = "Voo da Fênix", Kind = "Line", Move = "Shoot", Cooldown = 10, Damage = 110, Range = 48, Width = 10, Burn = { 16, 4 }, Text = "A flecha vira uma fênix em chamas." },
		StormCleaver = { Name = "Tempestade de Setas", Kind = "Rain", Move = "Raise", Cooldown = 10, Damage = 22, Ticks = 8, Interval = 0.2, Range = 28, Radius = 16, Stun = 0.25, Text = "Flechas de raio desabam do céu." },
		VoidReaper = { Name = "Olho do Vazio", Kind = "Vortex", Move = "Shoot", Cooldown = 12, Damage = 46, Ticks = 6, Interval = 0.3, Range = 30, Radius = 15, Text = "A flecha abre um olho que suga tudo." },
		SolarBrand = { Name = "Flecha do Zênite", Kind = "Blast", Move = "Raise", Cooldown = 13, Damage = 190, Range = 36, Radius = 18, Burn = { 20, 3 }, Text = "Sobe ao sol e volta como um pilar de luz." },
		DragonFury = { Name = "Revoada de Dragões", Kind = "Volley", Move = "Shoot", Cooldown = 13, Damage = 200, Hits = 9, Range = 42, Burn = { 25, 3 }, Text = "Nove dragões caçam quem estiver à frente." },
		CelestialEdge = { Name = "Via Láctea", Kind = "Line", Move = "Shoot", Cooldown = 14, Damage = 52, Ticks = 8, Interval = 0.15, Range = 60, Width = 16, Text = "Um rio de estrelas varre a arena." },
	},
	Tank = {
		RustySword = { Name = "Muralha de Ferro", Kind = "Ward", Move = "Raise", Cooldown = 14, Reduction = 0.5, Duration = 5, Taunt = 20, Text = "Escudo que corta o dano e atrai os inimigos." },
		IronSword = { Name = "Investida de Escudo", Kind = "Dash", Move = "Dash", Cooldown = 10, Damage = 38, Range = 18, Width = 9, Stun = 0.8, Text = "Atropela e deixa os inimigos tontos." },
		SoldierSword = { Name = "Brado da Guarda", Kind = "Ward", Move = "Raise", Cooldown = 13, Reduction = 0.4, Duration = 5, Taunt = 22, Heal = 0.1, Text = "Um grito que protege, cura e provoca." },
		KnightBlade = { Name = "Mangual Giratório", Kind = "Spin", Move = "Spin", Cooldown = 10, Damage = 16, Ticks = 5, Interval = 0.25, Radius = 11, Taunt = 16, Text = "Gira a arma e puxa a atenção de todos." },
		RedcliffSword = { Name = "Tremor de Redcliff", Kind = "Nova", Move = "Slam", Cooldown = 10, Damage = 65, Radius = 15, Push = 8, Heal = 0.08, Text = "O chão racha, empurra e devolve vida." },
		FrostFang = { Name = "Baluarte Glacial", Kind = "Ward", Move = "Slam", Cooldown = 13, Reduction = 0.55, Duration = 5, Taunt = 22, Damage = 45, Radius = 14, Slow = { 0.5, 4 }, Text = "Muralha de gelo que fere e deixa lento." },
		FlameEdge = { Name = "Forja Viva", Kind = "Ward", Move = "Raise", Cooldown = 14, Reduction = 0.4, Duration = 6, Taunt = 20, Damage = 22, Ticks = 6, Interval = 1, Radius = 12, Text = "A armadura em brasa queima quem chega perto." },
		StormCleaver = { Name = "Martelo do Trovão", Kind = "Blast", Move = "Slam", Cooldown = 11, Damage = 115, Range = 16, Radius = 14, Stun = 1.2, Text = "O trovão cai junto com o martelo." },
		VoidReaper = { Name = "Colapso", Kind = "Vortex", Move = "Slam", Cooldown = 13, Damage = 40, Ticks = 5, Interval = 0.3, Range = 0, Radius = 18, Reduction = 0.4, Duration = 3, Text = "O mundo desaba em volta de você." },
		SolarBrand = { Name = "Aurora Protetora", Kind = "Ward", Move = "Raise", Cooldown = 16, Reduction = 0.6, Duration = 6, Taunt = 24, Heal = 0.3, Damage = 170, Radius = 18, Text = "O amanhecer cura você e queima o resto." },
		DragonFury = { Name = "Pisada do Dragão", Kind = "Nova", Move = "Slam", Cooldown = 14, Damage = 85, Ticks = 3, Interval = 0.4, Radius = 22, Burn = { 25, 3 }, Stun = 0.5, Text = "Três pisadas de um dragão gigante." },
		CelestialEdge = { Name = "Égide das Estrelas", Kind = "Ward", Move = "Raise", Cooldown = 16, Reduction = 0.75, Duration = 6, Taunt = 28, Heal = 0.2, Damage = 48, Ticks = 8, Interval = 0.6, Radius = 20, Text = "Escudo celeste cercado de estrelas cortantes." },
	},
}

-- Second skill of each weapon.
local SECOND = {
	Warrior = {
		RustySword = { Name = "Fôlego de Batalha", Kind = "Buff", Move = "Raise", Cooldown = 14, Duration = 5, Buff = { Speed = 0.25 }, Text = "Respira fundo e corre mais rápido." },
		IronSword = { Name = "Sangue Quente", Kind = "Buff", Move = "Raise", Cooldown = 16, Duration = 6, Buff = { Power = 0.2 }, Text = "A raiva deixa todos os golpes mais fortes." },
		SoldierSword = { Name = "Postura de Guarda", Kind = "Ward", Move = "Raise", Cooldown = 15, Duration = 5, Reduction = 0.35, Text = "Ergue a guarda e aguenta mais pancada." },
		KnightBlade = { Name = "Juramento do Cavaleiro", Kind = "Buff", Move = "Raise", Cooldown = 17, Duration = 6, Reduction = 0.2, Buff = { Power = 0.25 }, Text = "Jura vencer: mais dano e mais defesa." },
		RedcliffSword = { Name = "Frenesi Rubro", Kind = "Buff", Move = "Raise", Cooldown = 18, Duration = 6, Buff = { Haste = 0.3, Steal = 0.08 }, Text = "Ataca mais rápido e cada golpe devolve vida." },
		FrostFang = { Name = "Corte do Inverno", Kind = "Line", Move = "Slam", Cooldown = 11, Damage = 60, Range = 32, Width = 10, Slow = { 0.5, 3 }, Text = "Uma onda de gelo corre pelo chão." },
		FlameEdge = { Name = "Coração em Chamas", Kind = "Buff", Move = "Raise", Cooldown = 19, Duration = 7, Damage = 24, Ticks = 6, Interval = 1, Radius = 10, Buff = { Power = 0.3 }, Text = "Pega fogo: bate mais forte e queima quem chega perto." },
		StormCleaver = { Name = "Velocidade do Raio", Kind = "Buff", Move = "Raise", Cooldown = 18, Duration = 6, Buff = { Speed = 0.45, Haste = 0.3 }, Text = "Corre e ataca na velocidade do relâmpago." },
		VoidReaper = { Name = "Passo do Nada", Kind = "Dash", Move = "Dash", Cooldown = 12, Damage = 95, Range = 28, Width = 9, Duration = 1.2, Buff = { Immune = 1.2 }, Text = "Atravessa tudo sem poder ser ferido." },
		SolarBrand = { Name = "Bênção do Meio-Dia", Kind = "Buff", Move = "Raise", Cooldown = 24, Duration = 5, Buff = { Immune = 2.5, Regen = 0.06 }, Text = "O sol protege: imune por um instante e curando." },
		DragonFury = { Name = "Fúria do Dragão", Kind = "Buff", Move = "Raise", Cooldown = 25, Duration = 8, Buff = { Power = 0.55, Speed = 0.25 }, Text = "O sangue do dragão ferve: dano brutal." },
		CelestialEdge = { Name = "Ascensão Estelar", Kind = "Buff", Move = "Raise", Cooldown = 28, Duration = 8, Buff = { Immune = 3, Power = 0.45, Speed = 0.35 }, Text = "Vira estrela: imune, veloz e muito mais forte." },
	},
	Mage = {
		RustySword = { Name = "Fluxo de Mana", Kind = "Buff", Move = "Raise", Cooldown = 15, Duration = 5, Buff = { Haste = 0.2 }, Text = "A mana corre solta e os ataques aceleram." },
		IronSword = { Name = "Passo Etéreo", Kind = "Buff", Move = "Raise", Cooldown = 14, Duration = 4, Buff = { Speed = 0.35 }, Text = "Fica leve e escapa dos inimigos." },
		SoldierSword = { Name = "Barreira de Luz", Kind = "Ward", Move = "Raise", Cooldown = 16, Duration = 5, Reduction = 0.4, Text = "Um escudo de luz segura o dano." },
		KnightBlade = { Name = "Foco de Safira", Kind = "Buff", Move = "Raise", Cooldown = 17, Duration = 6, Buff = { Power = 0.28 }, Text = "Concentra a magia: tudo causa mais dano." },
		RedcliffSword = { Name = "Pacto de Sangue", Kind = "Buff", Move = "Raise", Cooldown = 18, Duration = 6, Buff = { Power = 0.15, Steal = 0.08 }, Text = "Cada magia bebe a vida do alvo." },
		FrostFang = { Name = "Nova Congelante", Kind = "Nova", Move = "Cast", Cooldown = 13, Damage = 50, Radius = 14, Stun = 1.4, Text = "Congela quem chegou perto demais." },
		FlameEdge = { Name = "Muralha de Brasas", Kind = "Rain", Move = "Cast", Cooldown = 14, Damage = 26, Ticks = 6, Interval = 0.4, Range = 26, Radius = 12, Burn = { 12, 3 }, Text = "O chão arde onde você mirar." },
		StormCleaver = { Name = "Sobrecarga", Kind = "Buff", Move = "Raise", Cooldown = 20, Duration = 6, Buff = { Haste = 0.35, Power = 0.2 }, Text = "Raios pelo corpo: ataca mais rápido e mais forte." },
		VoidReaper = { Name = "Entre Mundos", Kind = "Buff", Move = "Raise", Cooldown = 20, Duration = 4, Buff = { Immune = 2, Hidden = 4, Speed = 0.3 }, Text = "Some do mundo: imune e invisível para os monstros." },
		SolarBrand = { Name = "Círculo da Aurora", Kind = "Buff", Move = "Raise", Cooldown = 24, Duration = 7, Buff = { Regen = 0.05, Power = 0.3, Party = 24 }, Text = "Luz que cura e fortalece você e os aliados." },
		DragonFury = { Name = "Escamas Arcanas", Kind = "Buff", Move = "Raise", Cooldown = 25, Duration = 8, Reduction = 0.4, Buff = { Power = 0.4 }, Text = "Pele de dragão e magia muito mais forte." },
		CelestialEdge = { Name = "Tempo das Estrelas", Kind = "Buff", Move = "Raise", Cooldown = 30, Duration = 8, Buff = { Power = 0.4, Haste = 0.4, Immune = 2, Ready = true }, Text = "Dobra o tempo: recarrega a primeira habilidade na hora." },
	},
	Archer = {
		RustySword = { Name = "Passo Leve", Kind = "Buff", Move = "Raise", Cooldown = 13, Duration = 4, Buff = { Speed = 0.3 }, Text = "Corre mais que os monstros." },
		IronSword = { Name = "Olho de Águia", Kind = "Buff", Move = "Raise", Cooldown = 16, Duration = 6, Buff = { Power = 0.2 }, Text = "Mira nos pontos fracos: mais dano." },
		SoldierSword = { Name = "Mão Rápida", Kind = "Buff", Move = "Raise", Cooldown = 16, Duration = 5, Buff = { Haste = 0.25 }, Text = "Dispara flechas bem mais rápido." },
		KnightBlade = { Name = "Salto do Falcão", Kind = "Dash", Move = "Dash", Cooldown = 12, Damage = 50, Range = 24, Width = 7, Duration = 0.8, Buff = { Immune = 0.8 }, Text = "Mergulha para longe do perigo sem se ferir." },
		RedcliffSword = { Name = "Instinto Predador", Kind = "Buff", Move = "Raise", Cooldown = 18, Duration = 6, Buff = { Steal = 0.07, Speed = 0.25 }, Text = "Caça correndo e cada flecha devolve vida." },
		FrostFang = { Name = "Armadilha de Gelo", Kind = "Blast", Move = "Cast", Cooldown = 13, Damage = 45, Range = 28, Radius = 11, Stun = 1.6, Text = "Congela a área onde você mirar." },
		FlameEdge = { Name = "Flechas Ardentes", Kind = "Buff", Move = "Raise", Cooldown = 19, Duration = 7, Buff = { Power = 0.35 }, Text = "Todas as flechas saem em chamas." },
		StormCleaver = { Name = "Olho da Tormenta", Kind = "Buff", Move = "Raise", Cooldown = 19, Duration = 6, Buff = { Speed = 0.35, Haste = 0.35 }, Text = "Rápido como o vento, flechas sem parar." },
		VoidReaper = { Name = "Manto das Sombras", Kind = "Buff", Move = "Raise", Cooldown = 20, Duration = 5, Buff = { Hidden = 5, Speed = 0.3, Power = 0.3 }, Text = "Os monstros perdem você de vista." },
		SolarBrand = { Name = "Asas do Zênite", Kind = "Buff", Move = "Raise", Cooldown = 24, Duration = 6, Buff = { Immune = 2.5, Speed = 0.4 }, Text = "Asas de luz: imune e muito veloz." },
		DragonFury = { Name = "Pacto do Dragão", Kind = "Buff", Move = "Raise", Cooldown = 25, Duration = 8, Buff = { Power = 0.45, Haste = 0.3 }, Text = "O dragão guia cada flecha." },
		CelestialEdge = { Name = "Constelação do Caçador", Kind = "Buff", Move = "Raise", Cooldown = 28, Duration = 8, Buff = { Power = 0.4, Haste = 0.35, Speed = 0.3, Immune = 2 }, Text = "As estrelas caçam junto com você." },
	},
	Tank = {
		RustySword = { Name = "Batida de Escudo", Kind = "Nova", Move = "Slam", Cooldown = 9, Damage = 32, Radius = 10, Stun = 0.6, Text = "Bate no chão e atordoa quem está perto." },
		IronSword = { Name = "Pele de Ferro", Kind = "Ward", Move = "Raise", Cooldown = 15, Duration = 6, Reduction = 0.35, Text = "O corpo endurece e o dano cai." },
		SoldierSword = { Name = "Marcha Forçada", Kind = "Buff", Move = "Raise", Cooldown = 15, Duration = 5, Buff = { Speed = 0.35, Party = 20 }, Text = "Você e os aliados correm mais." },
		KnightBlade = { Name = "Estandarte Real", Kind = "Buff", Move = "Raise", Cooldown = 18, Duration = 7, Buff = { Power = 0.22, Party = 24 }, Text = "Um estandarte que fortalece o grupo inteiro." },
		RedcliffSword = { Name = "Vigor Rubro", Kind = "Buff", Move = "Raise", Cooldown = 18, Duration = 6, Buff = { Regen = 0.04 }, Text = "As feridas fecham sozinhas." },
		FrostFang = { Name = "Avalanche", Kind = "Line", Move = "Slam", Cooldown = 12, Damage = 58, Range = 28, Width = 12, Slow = { 0.5, 3 }, Push = 6, Text = "Neve que empurra e deixa todos lentos." },
		FlameEdge = { Name = "Ira da Forja", Kind = "Buff", Move = "Raise", Cooldown = 19, Duration = 7, Buff = { Power = 0.4 }, Text = "A arma em brasa bate muito mais forte." },
		StormCleaver = { Name = "Carga Trovejante", Kind = "Dash", Move = "Dash", Cooldown = 12, Damage = 85, Range = 24, Width = 11, Stun = 0.8, Text = "Investe como um trovão e atordoa." },
		VoidReaper = { Name = "Corpo do Vazio", Kind = "Buff", Move = "Raise", Cooldown = 22, Duration = 5, Taunt = 20, Buff = { Immune = 3 }, Text = "Nada pode ferir você, e todos vêm tentar." },
		SolarBrand = { Name = "Santuário Dourado", Kind = "Buff", Move = "Raise", Cooldown = 25, Duration = 7, Reduction = 0.3, Buff = { Regen = 0.05, Party = 26 }, Text = "Um santuário que cura todo o grupo." },
		DragonFury = { Name = "Coração de Dragão", Kind = "Buff", Move = "Raise", Cooldown = 25, Duration = 8, Reduction = 0.35, Buff = { Power = 0.5 }, Text = "Vira uma fera: mais dano e mais defesa." },
		CelestialEdge = { Name = "Titã Celestial", Kind = "Buff", Move = "Raise", Cooldown = 30, Duration = 8, Taunt = 26, Buff = { Immune = 4, Power = 0.4, Regen = 0.04 }, Text = "Um titã de estrelas: imune por quatro segundos." },
	},
}

for class, list in pairs(SECOND) do
	for id, skill in pairs(list) do
		skill.Second = true
		SKILLS[class][id .. "2"] = skill
	end
end

for class, list in pairs(SKILLS) do
	for id, skill in pairs(list) do
		local weapon = skill.Second and string.sub(id, 1, -2) or id
		skill.Id, skill.Class, skill.Weapon = id, class, weapon
		skill.Element = WeaponSkills.ElementOf[weapon]
		skill.Rarity = ItemData.Weapons[weapon].Rarity
		skill.Contact = skill.Contact or CONTACT[class]
	end
end

-- Skill of a class by id, or nil.
function WeaponSkills.Get(class, skillId)
	return SKILLS[class] and SKILLS[class][skillId] or nil
end

-- Name of a weapon's place for a skill, in the save and as the id of the skill born there.
function WeaponSkills.Key(weaponId, second)
	return second and weaponId .. "2" or weaponId
end

-- Id of the skill that a weapon of this save carries; second = true for the second one.
function WeaponSkills.IdOn(data, weaponId, second)
	local own = WeaponSkills.Key(weaponId, second)
	local moved = data.WeaponSkills and data.WeaponSkills[own]
	local skill = moved and SKILLS.Warrior[moved] -- every class has the same ids
	return skill and (skill.Second or false) == (second or false) and moved or own
end

function WeaponSkills.On(data, weaponId, second)
	return WeaponSkills.Get(data.Class, WeaponSkills.IdOn(data, weaponId, second))
end

-- Gold for exchanging the skills of two weapons: the rarer skill decides.
local COST = { Common = 100, Rare = 250, Epic = 600, Legendary = 1500, Mythic = 3000 }
function WeaponSkills.Cost(data, one, other, second)
	local function price(weaponId)
		return COST[SKILLS.Warrior[WeaponSkills.IdOn(data, weaponId, second)].Rarity]
	end
	return math.max(price(one), price(other))
end

-- Short facts for the panels: { "Dano 42 x10", "Recarga 14s", "Atordoa 0.4s", ... }
function WeaponSkills.Facts(skill)
	local facts = {}
	local function add(text, ...)
		table.insert(facts, string.format(text, ...))
	end
	if skill.Damage then
		add(skill.Ticks and "Dano %d x%d" or "Dano %d", skill.Damage, skill.Ticks)
	end
	local buff = skill.Buff or {}
	if buff.Immune then add("Imune %.1fs", buff.Immune) end
	if buff.Power then add("+%d%% de dano", buff.Power * 100) end
	if buff.Speed then add("+%d%% velocidade", buff.Speed * 100) end
	if buff.Haste then add("Ataca %d%% mais rápido", (1 / (1 - buff.Haste) - 1) * 100 + 0.5) end
	if buff.Steal then add("Rouba %d%% de vida", buff.Steal * 100) end
	if buff.Regen then add("Cura %d%%/s", buff.Regen * 100) end
	if buff.Hidden then add("Invisível %ds", buff.Hidden) end
	if buff.Ready then add("Recarrega o Q") end
	if buff.Party then add("Vale para o grupo") end
	if skill.Buff and skill.Duration >= 2 then add("Dura %ds", skill.Duration) end
	if skill.Hits then add("Até %d alvos", skill.Hits) end
	if skill.Reduction then add("-%d%% de dano por %ds", skill.Reduction * 100, skill.Duration) end
	if skill.Heal then add("Cura %d%%", skill.Heal * 100) end
	if skill.Burn then add("Queima %d/s por %ds", skill.Burn[1], skill.Burn[2]) end
	if skill.Slow then add("Lentidão %d%%", skill.Slow[1] * 100) end
	if skill.Stun then add(skill.Element == "Ice" and "Congela %.1fs" or "Atordoa %.1fs", skill.Stun) end
	add("Recarga %ds", skill.Cooldown)
	return facts
end

return WeaponSkills
