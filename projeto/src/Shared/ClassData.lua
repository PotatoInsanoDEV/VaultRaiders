-- Awakening: a stronger form, unlocked by filling a charge bar in combat. Damage and
-- Speed multiply, Reduction cuts damage taken, Heal restores part of the health.

-- Player classes. Each has base stats, a basic attack profile, an ultimate and an
-- awakening. The skill of button Q comes from the weapon (WeaponSkills.lua).
-- Contact: seconds from the button to the moment the blow is seen to land, one per
-- combo step; Flight marks the steps whose projectile adds its flight to it. They
-- follow Client/Vfx and Client/Heroes/Motion: change both sides together.
-- This is the system Treasure Quest does not have
-- (it only gives everyone the same generic weapon-based attack).

return {
	Warrior = {
		DisplayName = "Guerreiro",
		Color = Color3.fromRGB(196, 60, 60),
		BaseHealth = 170,
		BaseDamage = 16,
		MoveSpeed = 16,
		AttackRange = 7,
		AttackCooldown = 0.6,
		Contact = { 0.15, 0.13, 0.18 },
		Ultimate = { Name = "Julgamento do Titã", Cooldown = 45, Damage = 130, Ticks = 3, Delay = 1.2, Interval = 0.45, Radius = 30 },
		Awakening = { Name = "Eclipse Carmesim", Duration = 16, Damage = 1.7, Speed = 1.2, Reduction = 0.2, Heal = 0.25 },
	},
	Mage = {
		DisplayName = "Mago",
		Color = Color3.fromRGB(80, 110, 230),
		BaseHealth = 125,
		BaseDamage = 22,
		MoveSpeed = 16,
		AttackRange = 30,
		AttackCooldown = 0.9,
		Contact = { 0.12, 0.18, 0.29 },
		Flight = { true, true, false },
		Ultimate = { Name = "Devorador de Planetas", Cooldown = 45, Damage = 90, Ticks = 6, Delay = 1.0, Interval = 0.35, Radius = 30, Range = 28, Pull = true },
		Awakening = { Name = "Singularidade Arcana", Duration = 15, Damage = 1.8, Speed = 1.15, Reduction = 0.15, Heal = 0.2 },
	},
	Archer = {
		DisplayName = "Arqueiro",
		Color = Color3.fromRGB(70, 170, 90),
		BaseHealth = 100,
		BaseDamage = 16,
		MoveSpeed = 17,
		AttackRange = 40,
		AttackCooldown = 0.45,
		Contact = { 0.13, 0.16, 0.21 },
		Flight = { true, true, true },
		Ultimate = { Name = "Chuva de Estrelas", Cooldown = 45, Damage = 30, Ticks = 10, Delay = 0.8, Interval = 0.4, Radius = 32, Range = 24 },
		Awakening = { Name = "Espírito da Tempestade Verde", Duration = 15, Damage = 1.6, Speed = 1.35, Reduction = 0.1, Heal = 0.2 },
	},
	Tank = {
		DisplayName = "Guardião",
		Color = Color3.fromRGB(160, 160, 170),
		BaseHealth = 200,
		BaseDamage = 16,
		MoveSpeed = 14,
		AttackRange = 6,
		AttackCooldown = 0.7,
		Contact = { 0.16, 0.15, 0.19 },
		Ultimate = { Name = "Fúria do Colosso", Cooldown = 45, Damage = 28, Ticks = 6, Delay = 0.6, Interval = 1, Radius = 24, Invulnerable = 6 },
		Awakening = { Name = "Colosso Solar", Duration = 18, Damage = 1.3, Speed = 1.15, Reduction = 0.3, Heal = 0.1 },
	},
}
