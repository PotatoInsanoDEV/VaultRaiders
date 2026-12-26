-- List of every RemoteEvent/RemoteFunction the game uses.
-- Server (Bootstrap.server.lua) creates real Instances from this list at startup.
-- Client and server modules both read from this list so names can never typo-mismatch.

return {
	Events = {
		"RequestAttack",
		"RequestAbility", -- (aim, second)
		"RequestUltimate", -- (aim)
		"RequestAwaken",
		"RequestBuyItem",
		"RequestSellItem",
		"RequestEquipItem",
		"RequestCraftItem",
		"RequestSwapSkill", -- (weaponId, weaponId, second)
		"RequestLearnPassive",
		"RequestResetPassives",
		"RequestLevelWeapon",
		"RequestRefineWeapon",
		"RequestCreateGuild",
		"RequestJoinGuild",
		"RequestLeaveGuild",
		"RequestChooseClass",
		"UpdateHUD",
		"UpdateInventory",
		"WaveStatus",
		"Notify",
		"GuildUpdate",
		"PlayDamageEffect",
		"PlayVFX",
		"WheelSpin",
		"WeaponDrop", -- (player, weaponId, position, "equipped" | "level" | "kept")
	},
	Functions = {
		"GetPlayerData",
		"GetGuildData",
		"GetSpinState",
		"RequestSpin",
		"RequestSummon",
	},
}
