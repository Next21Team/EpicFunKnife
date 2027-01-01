#include <amxmodx>
#include <fakemeta>
#include <engine>
#include <hamsandwich>
#include <beams>
#include <reapi>
#include <xs>
#include <efk_core>
#include <efk_utils>

new const PLUGIN[] = "EFK: Razor Knife"

#define KNIFE_CLASSNAME "weapon_next21_razor_r02"
#define KNIFE_MENUDESC  "KNIFE_RAZOR_DESC"
#define KNIFE_CHATDESC  "KNIFE_RAZOR_CHAT"

#define HP				90.0
#define GRAVITY			1.0
#define SPEED			270.0
#define MINDAMAGE		5.0
#define MAXDAMAGE		10.0

#define KNIFE_LEVEL     1

#define ABIL1_NAME		"Razor"
#define ABIL1_CHARGE	6.25
#define ABIL1_TYPE		ABIL_TARGET_ENEMY
#define ABIL1_MINDIST	75.0
#define ABIL1_MAXDIST	400.0

#define ABIL2_NAME		"Power Release"
#define ABIL2_CHARGE	25.0

#define ABIL3_NAME		"Power Punch"
#define ABIL3_CHARGE	7.69

#define ABIL2_MIN_POWER_SPEED		0.0
#define ABIL2_MIN_SPEED			10

#define ABIL3_FORCE					650
#define ABIL3_RED_COLOR				{219, 15, 43}
#define ABIL3_GREEN_COLOR			{44, 227, 57}
#define ABIL3_SCREENSHAKE_RADIUS	150.0
#define ABIL3_SCREENSHAKE_VELOCITY	400.0
#define ABIL3_FALLDMGDIVIDER		9.0
#define ABIL3_SLOW_MUL				0.5
#define ABIL3_SLOW_TIME				2.5

#define DAMAGE_RESTORE_HEAL			4
#define DAMAGE_RESTORE_DELAY		1.0
#define DAMAGE_RESTORE_START_TIME	3.0

new const MODEL_V_KNIFE[]		= "models/next21_efk/v_razor_knife_b02.mdl"
new const MODEL_P_KNIFE[]		= "models/next21_efk/p_razor_knife_r2.mdl"

new const MODEL_BEAM[]			= "sprites/next21_efk/razorbeam.spr"

new const MODEL_SPHERE[]			= "sprites/next21_efk/energysphere.spr"
new const MODEL_SPHERE_EXPLOSION[]	= "sprites/next21_efk/sphere_explosion.spr"

new const SOUND_KNIFE_HIT1[]	= "next21_efk/razor_knife_hit1.wav"
new const SOUND_KNIFE_HIT2[]	= "next21_efk/razor_knife_hit2.wav"
new const SOUND_KNIFE_HIT3[]	= "next21_efk/razor_knife_hit3.wav"
new const SOUND_KNIFE_HITWALL[]	= "next21_efk/razor_knife_hitwall1.wav"
new const SOUND_KNIFE_SLASH1[]	= "next21_efk/razor_knife_slash1.wav"
new const SOUND_KNIFE_SLASH2[]	= "next21_efk/razor_knife_slash2.wav"
new const SOUND_KNIFE_DEPLOY[]	= "next21_efk/razor_knife_deploy.wav"

new const SOUND_STEAL_START[]		= "next21_efk/razor_start.wav"
new const SOUND_STEAL_LOOP[]		= "next21_efk/razor_steal.wav"
new const SOUND_STEAL_END[]			= "next21_efk/razor_end.wav"

new const SOUND_PUNCH[]				= "next21_efk/razor_punch.wav"
new const SOUND_JUMP[]				= "next21_efk/razor_jump.wav"

new const SOUND_SPHERE_EXPLOSION[]	= "next21_efk/energy_explosion.wav"

new const CLASSNAME_RAZOR_SPHERE[]	= "next21_razor_sphere"
new const CLASSNAME_SPHERE_SHELL[]	= "next21_razor_sphere_sh"

#define MIN_POWER_SPEED_STEAL		-80.0

#define SPHERE_MAXSPEED				1300.0
#define SPHERE_STEAL_SPEED			12
#define SPHERE_LIFETIME				14.0
#define SPHERE_RADIUS_EXPLOSION		200.0
#define SPHERE_CORRECTION_DELAY		1.25

#define DEATH_STEAL_RADIUS			300.0
#define DEATH_STEAL_CAP				50.0
#define DEATH_STEAL_MAX_ADDITION	20.0
#define DEATH_STEAL_MIN_ADDITION	5.0

#define DRIVE_MIN_POWER_SPEED		20.0
#define TRAIL_MIN_POWER_SPEED		130.0
#define DRIVE_PUNCH_COST			20.0
#define DRIVE_PUNCH_CHARGE			50.0
#define DRIVE_HIT_COST				24.0
#define DRIVE_PUSH_FORCE				350.0
#define DRIVE_PUSH_LIFT				280.0

#define FFADE_MODULATE				0x0004
#define FFADE_STAYOUT				0x0008

#define STATUS_COLOR_R				170
#define STATUS_COLOR_G				0
#define STATUS_COLOR_B				255

#define MAX_ENTITIES_NUM 2048
new Float:g_fNpcSpawn[MAX_ENTITIES_NUM + 1], Float:g_fNpcStolen[MAX_ENTITIES_NUM + 1][MAX_PLAYERS + 1]
new Float:g_fNpcSphereDelay[MAX_ENTITIES_NUM + 1]
new bool:g_bDrivePushPending[MAX_PLAYERS + 1]
new bool:g_bDrivePunchBoost[MAX_PLAYERS + 1]
new Float:g_vDrivePush[MAX_PLAYERS + 1][3]

new const DRIVE_MODE_NAMES[][] =
{
	"Off",
	"On"
}

#define var_sphere_shell			var_iuser3
#define var_sphere_power			var_damage_sphere

new const SZ_DMG_SHOCK[]	= "dmg_shock"
new const SZ_ENV_SPRITE[]	= "env_sprite"

new const SOUNDS_SPHERE_BOUNCE[2][] = {
	"next21_efk/energy_bounce1.wav",
	"next21_efk/energy_bounce2.wav"
}

enum _:ViewSeq
{
	VIEW_SEQ_IDLE,
	VIEW_SEQ_SHOOT
}

enum _:PlayerData
{
	bool:PlrIsAlive,
	PlrKnife,
	PlrTeam,
	PlrStealingTarget,
	Float:PlrStealingSpawn,
	Float:PlrStolenSpeed[MAX_PLAYERS + 1],
	bool:PlrDriveMode,
	bool:PlrPushMarkedBy[MAX_PLAYERS + 1],
	bool:PlrInPush,
	bool:PlrPunchHitEnemy,
	bool:PlrPunchHitWall,
	bool:PlrTrailActive,
	Float:PlrStealDelay,
	Float:PlrCorrectionDelay,
	Float:PlrPushSpeed,
	Float:PlrLastVelocity[3],
	PlrRazorBeam,
	PlrSphereEnt,
	bool:PlrSphereJustExploded,
	PlrFallDamageRestore,
	Float:PlrFallDamageRestoreTime,
	bool:PlrWasPunchFallDamage
}

#define Player[%1][%2]	g_ePlayerData[%1 - 1][%2]

new
	g_iKnifeId,
	g_ePlayerData[MAX_PLAYERS][PlayerData],
	g_pExplosionSpr, g_pBeamSpr, g_pRockGibsMdl,
	g_pKnifeVStr, g_pKnifePMdl

public plugin_precache()
{
	g_pKnifeVStr = engfunc(EngFunc_AllocString, MODEL_V_KNIFE)
	precache_model(MODEL_V_KNIFE)
	g_pKnifePMdl = precache_model(MODEL_P_KNIFE)

	precache_sound(SOUND_KNIFE_HIT1)
	precache_sound(SOUND_KNIFE_HIT2)
	precache_sound(SOUND_KNIFE_HIT3)
	precache_sound(SOUND_KNIFE_HITWALL)
	precache_sound(SOUND_KNIFE_SLASH1)
	precache_sound(SOUND_KNIFE_SLASH2)
	precache_sound(SOUND_KNIFE_DEPLOY)

	precache_sound(SOUND_STEAL_START)
	precache_sound(SOUND_STEAL_LOOP)
	precache_sound(SOUND_STEAL_END)

	g_pBeamSpr = precache_model(MODEL_BEAM)
	g_pRockGibsMdl = precache_model("models/rockgibs.mdl")
	g_pExplosionSpr = precache_model(MODEL_SPHERE_EXPLOSION)

	for (new i; i < sizeof SOUNDS_SPHERE_BOUNCE; i++)
		precache_sound(SOUNDS_SPHERE_BOUNCE[i])

	precache_sound(SOUND_PUNCH)
	precache_sound(SOUND_JUMP)

	precache_model(MODEL_SPHERE)
	precache_sound(SOUND_SPHERE_EXPLOSION)

	precache_generic(fmt("sprites/%s.txt", KNIFE_CLASSNAME))
}

public plugin_init()
{
	register_plugin(PLUGIN, EFK_VERSION, "Next21 Team")

	g_iKnifeId = kc_register_knife(KNIFE_CLASSNAME, KNIFE_MENUDESC, KNIFE_CHATDESC,
		g_pKnifeVStr, engfunc(EngFunc_AllocString, MODEL_P_KNIFE),
		g_pKnifePMdl, HP, GRAVITY, SPEED, MINDAMAGE, MAXDAMAGE)

	if (g_iKnifeId < 0)
		set_fail_state("[%s] error registration", PLUGIN)

	kc_register_ability1(g_iKnifeId, ABIL1_NAME, ABIL1_CHARGE, ABIL1_TYPE, ABIL1_MINDIST, ABIL1_MAXDIST)
	kc_register_ability2(g_iKnifeId, ABIL2_NAME, ABIL2_CHARGE)
	kc_register_ability3(g_iKnifeId, ABIL3_NAME, ABIL3_CHARGE)

	kc_knife_set_anim_ext(g_iKnifeId, ANIM_EXT_DUAL_KNIVES)
	kc_knife_set_level(g_iKnifeId, KNIFE_LEVEL)
	kc_knife_set_flags(g_iKnifeId, KNFF_ABIL1_TOGGLEABLE)

	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit1.wav", SOUND_KNIFE_HIT1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit2.wav", SOUND_KNIFE_HIT2)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit3.wav", SOUND_KNIFE_HIT3)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit4.wav", SOUND_KNIFE_HIT1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hitwall1.wav", SOUND_KNIFE_HITWALL)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_slash1.wav", SOUND_KNIFE_SLASH1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_slash2.wav", SOUND_KNIFE_SLASH2)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_deploy1.wav", SOUND_KNIFE_DEPLOY)

	RegisterHookChain(RG_CSGameRules_CleanUpMap, "RG_CSGameRules_CleanUpMap_Post", true)
	RegisterHookChain(RG_CBasePlayer_Spawn, "RG_CBasePlayer_Spawn_Post", true)
	RegisterHookChain(RG_CBasePlayer_PreThink, "RG_CBasePlayer_PreThink_Post", true)
	RegisterHookChain(RG_CBasePlayer_Killed, "RG_CBasePlayer_Killed_Pre")
	RegisterHookChain(RG_CBasePlayer_TraceAttack, "RG_CBasePlayer_TraceAttack_Pre")

	RegisterHam(Ham_TraceAttack, "player", "Ham_PlayerTraceAttack_Pre")
	RegisterHam(Ham_TakeDamage, "player", "Ham_PlayerTakeDamage_Pre")
	RegisterHam(Ham_TakeDamage, "player", "Ham_PlayerTakeDamage_Post", 1)
	RegisterHam(Ham_TakeDamage, "env_explosion", "Ham_EnvExplosionTakeDamage_Post", true)

	register_impulse(100, "fw_PlayerFlashlight")
}

public client_putinserver(iPlayer)
{
	Player[iPlayer][PlrIsAlive] = false
}

public client_disconnected(iPlayer)
{
	razor_return_minions(iPlayer)
	if (Player[iPlayer][PlrStealingTarget])
		out_stealing(iPlayer, Player[iPlayer][PlrStealingTarget])

	for (new iTarget = 1; iTarget <= MaxClients; iTarget++)
	{
		if (Player[iTarget][PlrStealingTarget] == iPlayer)
			out_stealing(iTarget, iPlayer)

		return_stolen_speed(iPlayer, iTarget)
	}

	Player[iPlayer][PlrIsAlive] = false
	Player[iPlayer][PlrTeam] = 0

	if (Player[iPlayer][PlrDriveMode])
	{
		Player[iPlayer][PlrDriveMode] = false
		kc_player_unset_game_flag(iPlayer, PLGF_IN_POWERSPEED_DRIVE)
	}

	razor_punch_end(iPlayer)

	new iSphereEnt = Player[iPlayer][PlrSphereEnt]
	if (iSphereEnt && get_entvar(iSphereEnt, var_owner) == iPlayer)
		sphere_remove(iSphereEnt)
}

public RG_CSGameRules_CleanUpMap_Post()
{
	new iSphereEnt = NULLENT
	while ((iSphereEnt = rg_find_ent_by_class(iSphereEnt, CLASSNAME_RAZOR_SPHERE)))
		sphere_remove(iSphereEnt)
}

public RG_CBasePlayer_Spawn_Post(iPlayer)
{
	if (is_user_alive(iPlayer))
	{
		if (Player[iPlayer][PlrStealingTarget])
		{
			out_stealing(iPlayer, Player[iPlayer][PlrStealingTarget])
		}
		else
		{
			new iStealer = get_stealer(iPlayer)
			if (iStealer)
				out_stealing(iStealer, iPlayer)
		}

		Player[iPlayer][PlrIsAlive] = true
		Player[iPlayer][PlrFallDamageRestore] = 0
		Player[iPlayer][PlrWasPunchFallDamage] = false

		if (Player[iPlayer][PlrDriveMode])
			razor_set_drive(iPlayer, false)

		for (new i; i <= MaxClients; i++)
			Player[iPlayer][PlrPushMarkedBy][i] = false

		razor_punch_end(iPlayer)
	}
}

public RG_CBasePlayer_PreThink_Post(iPlayer)
{
	new Float:fGameTime = get_gametime()

	if (Player[iPlayer][PlrDriveMode] && kc_player_get_powerspeed(iPlayer) < DRIVE_MIN_POWER_SPEED)
		razor_set_drive(iPlayer, false)

	new iStealingTarget = Player[iPlayer][PlrStealingTarget]

	if (iStealingTarget && Player[iPlayer][PlrStealDelay] <= fGameTime)
	{
		if (!is_entity_player(iStealingTarget) && !razor_same_minion(iPlayer, iStealingTarget))
			out_stealing(iPlayer, iStealingTarget)
		else if ((get_entvar(iPlayer, var_flags) & FL_INWATER) || (get_entvar(iStealingTarget, var_flags) & FL_INWATER)
			|| rg_entity_range(iPlayer, iStealingTarget) > ABIL1_MAXDIST + 40.0
			|| kc_player_in_silence(iPlayer)
			|| (is_entity_player(iStealingTarget) && kc_player_check_game_flag(iStealingTarget, PLGF_IN_UNABILITY))
			|| razor_power(iStealingTarget) < MIN_POWER_SPEED_STEAL)
		{
			out_stealing(iPlayer, iStealingTarget)
		}
		else
		{
			if (is_entity_player(iStealingTarget) && kc_player_in_reflection(iStealingTarget))
			{
				steal_speed(iStealingTarget, iPlayer, 6.0, 6.0)
			}
			else
			{
				if (is_entity_player(iStealingTarget))
					Player[iPlayer][PlrStolenSpeed][iStealingTarget] += 4.0
				steal_speed(iPlayer, iStealingTarget, 5.0, 4.0, true)
			}

			Player[iPlayer][PlrStealDelay] += 0.5
		}
	}

	new iSphereExplodeButton
	if (fGameTime < kc_player_get_swap(iPlayer))
		iSphereExplodeButton = IN_RELOAD
	else
		iSphereExplodeButton = IN_USE

	new iSphereEnt = Player[iPlayer][PlrSphereEnt]
	if (iSphereEnt)
	{
		if (get_entvar(iSphereEnt, var_owner) != iPlayer)
			Player[iPlayer][PlrSphereEnt] = 0
		else if ((get_entvar(iPlayer, var_button) & iSphereExplodeButton) && !(get_entvar(iPlayer, var_oldbuttons) & iSphereExplodeButton))
		{
			sphere_think(iSphereEnt)
			Player[iPlayer][PlrSphereJustExploded] = true
		}
	}

	if (Player[iPlayer][PlrSphereJustExploded] && !(get_entvar(iPlayer, var_button) & IN_USE))
		Player[iPlayer][PlrSphereJustExploded] = false

	if (Player[iPlayer][PlrInPush])
	{
		static Float:vVelocity[3]
		get_entvar(iPlayer, var_velocity, vVelocity)
		vVelocity[2] = 0.0

		new bool:bOnGround = bool:(get_entvar(iPlayer, var_flags) & FL_ONGROUND)

		if (!Player[iPlayer][PlrPunchHitEnemy] && !Player[iPlayer][PlrPunchHitWall]
			&& !bOnGround && xs_vec_len(Player[iPlayer][PlrLastVelocity]) - xs_vec_len(vVelocity) > 100.0)
		{
			if (razor_punch_try_hit_enemy(iPlayer))
				Player[iPlayer][PlrPunchHitEnemy] = true
			else if (razor_punch_try_hit_wall(iPlayer))
				Player[iPlayer][PlrPunchHitWall] = true
		}

		if (bOnGround)
			razor_punch_explosion(iPlayer)

		xs_vec_copy(vVelocity, Player[iPlayer][PlrLastVelocity])
	}

	if (Player[iPlayer][PlrKnife] == g_iKnifeId)
	{
		new Float:vRunSpeed[3]
		get_entvar(iPlayer, var_velocity, vRunSpeed)
		vRunSpeed[2] = 0.0

		if (Player[iPlayer][PlrInPush]
			|| (kc_player_get_powerspeed(iPlayer) >= TRAIL_MIN_POWER_SPEED && xs_vec_len(vRunSpeed) > 10.0))
		{
			razor_trail_start(iPlayer)
		}
		else
		{
			razor_trail_stop(iPlayer)
		}
	}
	else if (Player[iPlayer][PlrTrailActive])
	{
		razor_trail_stop(iPlayer)
	}

	if (Player[iPlayer][PlrFallDamageRestore]
		&& Player[iPlayer][PlrFallDamageRestoreTime] <= fGameTime
		&& !kc_player_in_burn(iPlayer))
	{
		new Float:fMaxHealth = kc_player_get_maxhealth(iPlayer)
		new Float:fHealth = Float:get_entvar(iPlayer, var_health)
		new iRest = min(Player[iPlayer][PlrFallDamageRestore], DAMAGE_RESTORE_HEAL)

		if (fHealth + float(iRest) >= fMaxHealth)
		{
			if (fHealth < fMaxHealth)
				set_entvar(iPlayer, var_health, fMaxHealth)
			Player[iPlayer][PlrFallDamageRestore] = 0
		}
		else
		{
			set_entvar(iPlayer, var_health, fHealth + float(iRest))
			Player[iPlayer][PlrFallDamageRestore] -= iRest
			Player[iPlayer][PlrFallDamageRestoreTime] = fGameTime + DAMAGE_RESTORE_DELAY
		}
	}
}

public RG_CBasePlayer_Killed_Pre(iVictim, iAttacker)
{
	razor_return_minions(iVictim)
	new iTarget

	if (Player[iVictim][PlrStealingTarget])
		out_stealing(iVictim, Player[iVictim][PlrStealingTarget])

	for (iTarget = 1; iTarget <= MaxClients; iTarget++)
	{
		if (Player[iTarget][PlrStealingTarget] == iVictim)
			out_stealing(iTarget, iVictim)

		return_stolen_speed(iVictim, iTarget)
	}

	new Float:vOrigin[3]
	get_entvar(iVictim, var_origin, vOrigin)
	new Float:fGameTime = get_gametime()

	iTarget = NULLENT
	while ((iTarget = engfunc(EngFunc_FindEntityInSphere, iTarget, vOrigin, DEATH_STEAL_RADIUS)))
	{
		if (iTarget > MaxClients)
			break

		if (iTarget == iVictim || !Player[iTarget][PlrIsAlive] || Player[iTarget][PlrKnife] != g_iKnifeId)
			continue

		if (Player[iVictim][PlrPushMarkedBy][iTarget] && !Player[iTarget][PlrDriveMode])
			continue

		new Float:fPowerSpeed = kc_player_get_powerspeed(iTarget)
		if (fPowerSpeed >= DEATH_STEAL_CAP)
			fPowerSpeed += DEATH_STEAL_MIN_ADDITION
		else
			fPowerSpeed += DEATH_STEAL_MAX_ADDITION
		kc_player_set_powerspeed(iTarget, fPowerSpeed)

		if (Player[iTarget][PlrStealDelay] <= fGameTime)
			Player[iTarget][PlrStealDelay] = fGameTime + 0.5

		send_msg_TE_BEAMENTPOINT(iTarget, vOrigin, g_pBeamSpr, 0, 0, 5, 30, 30, {0, 0, 255}, 255, 15)
	}

	Player[iVictim][PlrIsAlive] = false
	razor_punch_end(iVictim)
}

public fw_PlayerFlashlight(iPlayer)
{
	if (Player[iPlayer][PlrKnife] != g_iKnifeId || !Player[iPlayer][PlrIsAlive])
		return PLUGIN_CONTINUE

	new iSphereEnt = Player[iPlayer][PlrSphereEnt]
	if (iSphereEnt && Player[iPlayer][PlrCorrectionDelay] <= get_gametime())
	{
		new Float:vOrigin[3], Float:vEndOrigin[3]
		get_entvar(iPlayer, var_origin, vOrigin)
		get_entvar(iPlayer, var_view_ofs, vEndOrigin)
		xs_vec_add(vOrigin, vEndOrigin, vOrigin)

		get_entvar(iPlayer, var_v_angle, vEndOrigin)
		engfunc(EngFunc_MakeVectors, vEndOrigin)
		global_get(glb_v_forward, vEndOrigin)

		xs_vec_mul_scalar(vEndOrigin, 8192.0, vEndOrigin)
		xs_vec_add(vOrigin, vEndOrigin, vEndOrigin)
		engfunc(EngFunc_TraceLine, vOrigin, vEndOrigin, DONT_IGNORE_MONSTERS, iPlayer, 0)
		get_tr2(0, TR_vecEndPos, vEndOrigin)
		get_entvar(iSphereEnt, var_origin, vOrigin)

		xs_vec_sub(vEndOrigin, vOrigin, vOrigin)
		xs_vec_normalize(vOrigin, vOrigin)
		xs_vec_mul_scalar(vOrigin, SPHERE_MAXSPEED, vEndOrigin)

		set_entvar(iSphereEnt, var_velocity, vEndOrigin)

		Player[iPlayer][PlrCorrectionDelay] = get_gametime() + SPHERE_CORRECTION_DELAY
	}

	return PLUGIN_HANDLED
}

public Ham_PlayerTraceAttack_Pre(iVictim, iAttacker, Float:fDamage, Float:vDir[3], iTraceId, iFlags)
{
	if (!(iFlags & DMG_BULLET))
		return HAM_IGNORED

	if (Player[iAttacker][PlrTeam] == Player[iVictim][PlrTeam])
		return HAM_IGNORED

	if (kc_player_check_game_flag(iVictim, PLGF_IN_UNABILITY))
		return HAM_IGNORED

	if (get_tr2(iTraceId, TR_iHitgroup) == HIT_SHIELD)
		return HAM_IGNORED

	if (Player[iAttacker][PlrKnife] == g_iKnifeId && Player[iVictim][PlrKnife] != g_iKnifeId)
	{
		if (!Player[iAttacker][PlrDriveMode])
		{
			Player[iAttacker][PlrStolenSpeed][iVictim] += 4.0

			kc_player_set_powerspeed(iAttacker, kc_player_get_powerspeed(iAttacker) + 4.0)
			kc_player_set_powerspeed(iVictim, kc_player_get_powerspeed(iVictim) - 4.0)
		}

		new Float:fGameTime = get_gametime()

		if (Player[iAttacker][PlrStealDelay] <= fGameTime)
			Player[iAttacker][PlrStealDelay] = fGameTime + 0.5

		if (Player[iVictim][PlrStealDelay] <= fGameTime)
			Player[iVictim][PlrStealDelay] = fGameTime + 0.5
	}
	else if (Player[iAttacker][PlrKnife] != g_iKnifeId && Player[iVictim][PlrKnife] == g_iKnifeId)
	{
		Player[iVictim][PlrStolenSpeed][iAttacker] += 4.0

		kc_player_set_powerspeed(iAttacker, kc_player_get_powerspeed(iAttacker) - 4.0)
		kc_player_set_powerspeed(iVictim, kc_player_get_powerspeed(iVictim) + 4.0)

		new Float:fGameTime = get_gametime()

		if (Player[iAttacker][PlrStealDelay] <= fGameTime)
			Player[iAttacker][PlrStealDelay] = fGameTime + 0.5

		if (Player[iVictim][PlrStealDelay] <= fGameTime)
			Player[iVictim][PlrStealDelay] = fGameTime + 0.5
	}

	return HAM_IGNORED
}

public RG_CBasePlayer_TraceAttack_Pre(iVictim, iAttacker, Float:fDamage, Float:vDirection[3], iTraceId)
{
	if (!is_entity_player(iAttacker))
		return HC_CONTINUE

	if (Player[iAttacker][PlrKnife] != g_iKnifeId || !Player[iAttacker][PlrDriveMode] || get_user_weapon(iAttacker) != CSW_KNIFE)
		return HC_CONTINUE

	if (Player[iVictim][PlrKnife] == g_iKnifeId || Player[iAttacker][PlrTeam] == Player[iVictim][PlrTeam])
		return HC_CONTINUE

	if (kc_player_check_game_flag(iVictim, PLGF_IN_UNABILITY))
		return HC_CONTINUE
	if (get_tr2(iTraceId, TR_iHitgroup) == HIT_SHIELD)
		return HC_CONTINUE


	new CaptureType:iCaptureType = kc_player_get_capture(iVictim)
	if (iCaptureType == CAPTURE_NORMAL || iCaptureType == CAPTURE_STRONG)
		return HC_CONTINUE

	new Float:vVictimOrigin[3], Float:vAttackerOrigin[3]
	get_entvar(iVictim, var_origin, vVictimOrigin)
	get_entvar(iAttacker, var_origin, vAttackerOrigin)

	if (get_distance_f(vVictimOrigin, vAttackerOrigin) > 100)
		return HC_CONTINUE

	kc_player_set_powerspeed(iAttacker, floatmax(0.0, kc_player_get_powerspeed(iAttacker) - DRIVE_HIT_COST))
	Player[iVictim][PlrPushMarkedBy][iAttacker] = true

	new Float:vPush[3]
	xs_vec_copy(vDirection, vPush)
	vPush[2] = 0.0
	xs_vec_normalize(vPush, vPush)
	xs_vec_mul_scalar(vPush, DRIVE_PUSH_FORCE, vPush)

	new bool:bInDucking = get_entvar(iVictim, var_flags) & (FL_DUCKING | FL_ONGROUND) == (FL_DUCKING | FL_ONGROUND)
	if (bInDucking)
		xs_vec_mul_scalar(vPush, 0.5, vPush)

	vPush[2] = DRIVE_PUSH_LIFT

	g_bDrivePushPending[iVictim] = true
	xs_vec_copy(vPush, g_vDrivePush[iVictim])

	drive_apply_push(iVictim)

	return HC_CONTINUE
}

// The push is applied twice: right on the hit and again after the damage was taken, because the
// stock knife damage handling runs in between and overwrites the velocity/ground state.
drive_apply_push(iVictim)
{
	kc_player_unfreeze(iVictim)
	set_member(iVictim, m_flVelocityModifier, 1.0)
	set_entvar(iVictim, var_flags, get_entvar(iVictim, var_flags) & ~FL_ONGROUND)
	set_entvar(iVictim, var_velocity, g_vDrivePush[iVictim])
}

public Ham_PlayerTakeDamage_Pre(iVictim, iInflictor, iAttacker, Float:fDamage, iFlags)
{
	if (GetHamReturnStatus() == HAM_SUPERCEDE)
		return HAM_SUPERCEDE

	if (Player[iVictim][PlrInPush] && (iFlags & DMG_FALL))
	{
		Player[iVictim][PlrWasPunchFallDamage] = true

		SetHamParamFloat(4, fDamage / ABIL3_FALLDMGDIVIDER)
		return HAM_OVERRIDE
	}

	if (Player[iVictim][PlrKnife] == g_iKnifeId && Player[iVictim][PlrStealingTarget]
		&& fDamage >= 1.0 && !(iFlags & DMG_BURN))
	{
		discharge_stealer(iVictim)
	}

	return HAM_IGNORED
}

public Ham_PlayerTakeDamage_Post(iVictim, iInflictor, iAttacker, Float:fDamage, iFlags)
{
	if (g_bDrivePushPending[iVictim])
	{
		g_bDrivePushPending[iVictim] = false

		if (is_user_alive(iVictim))
			drive_apply_push(iVictim)
	}

	if (GetHamReturnStatus() == HAM_SUPERCEDE)
		return HAM_SUPERCEDE

	if (!Player[iVictim][PlrIsAlive])
		return HAM_IGNORED

	if ((iFlags & DMG_FALL) && Player[iVictim][PlrWasPunchFallDamage])
	{
		Player[iVictim][PlrWasPunchFallDamage] = false

		if (!Player[iVictim][PlrFallDamageRestore])
			Player[iVictim][PlrFallDamageRestoreTime] = get_gametime() + DAMAGE_RESTORE_START_TIME

		Player[iVictim][PlrFallDamageRestore] += floatround(fDamage, floatround_floor)
	}

	return HAM_IGNORED
}

bool:razor_minion(iPlayer, iTarget)
{
	return bool:(iTarget > MaxClients && iTarget <= MAX_ENTITIES_NUM && is_entity(iTarget)
		&& get_entvar(iTarget, var_impulse) == IMPULSE_MINION && get_entvar(iTarget, var_solid) != SOLID_NOT
		&& !(get_entvar(iTarget, var_flags) & FL_KILLME) && get_entvar(iTarget, var_npccapture) <= 0
		&& get_entvar(iTarget, var_skin) + 1 != Player[iPlayer][PlrTeam])
}

bool:razor_same_minion(iPlayer, iTarget)
{
	return bool:(razor_minion(iPlayer, iTarget)
		&& Player[iPlayer][PlrStealingSpawn] == Float:get_entvar(iTarget, var_npcspawntime))
}

Float:razor_power(iTarget)
{
	if (is_entity_player(iTarget))
		return kc_player_get_powerspeed(iTarget)

	new Float:vState[NpcRazorState]
	get_entvar(iTarget, var_npcrazor, vState)
	return vState[NpcPowerSpeed]
}

razor_drain_minion(iPlayer, iTarget, Float:fAmount, bool:bReturn=true)
{
	new Float:fSpawn = get_entvar(iTarget, var_npcspawntime)
	if (g_fNpcSpawn[iTarget] != fSpawn)
	{
		g_fNpcSpawn[iTarget] = fSpawn
		arrayset(g_fNpcStolen[iTarget], 0.0, MAX_PLAYERS + 1)
	}

	new Float:vState[NpcRazorState]
	get_entvar(iTarget, var_npcrazor, vState)
	vState[NpcPowerSpeed] -= fAmount
	vState[NpcRecoverAt] = get_gametime() + 0.5
	set_entvar(iTarget, var_npcrazor, vState)
	if (bReturn)
		g_fNpcStolen[iTarget][iPlayer] += fAmount
}

razor_return_minions(iPlayer)
{
	new iTarget = NULLENT
	while ((iTarget = rg_find_ent_by_class(iTarget, CLASSNAME_MINION)))
	{
		if (iTarget > MAX_ENTITIES_NUM || g_fNpcStolen[iTarget][iPlayer] <= 0.0
			|| g_fNpcSpawn[iTarget] != Float:get_entvar(iTarget, var_npcspawntime))
			continue

		new Float:vState[NpcRazorState]
		get_entvar(iTarget, var_npcrazor, vState)
		vState[NpcPowerSpeed] = floatmin(0.0, vState[NpcPowerSpeed] + g_fNpcStolen[iTarget][iPlayer])
		set_entvar(iTarget, var_npcrazor, vState)
		g_fNpcStolen[iTarget][iPlayer] = 0.0
	}
}

razor_push_minion(iPlayer, iTarget, const Float:vVelocity[3], bool:bSlow)
{
	ExecuteHamB(Ham_TakeDamage, iTarget, iPlayer, iPlayer, 0.35, DMG_NPC_PUSH)
	if (bSlow)
	{
		new Float:vState[NpcRazorState]
		get_entvar(iTarget, var_npcrazor, vState)
		vState[NpcPunchSlowUntil] = get_gametime() + ABIL3_SLOW_TIME
		set_entvar(iTarget, var_npcrazor, vState)
	}
	set_entvar(iTarget, var_flags, get_entvar(iTarget, var_flags) & ~FL_ONGROUND)
	set_entvar(iTarget, var_velocity, vVelocity)
}

public Ham_EnvExplosionTakeDamage_Post(iEnt, iInflictor, iPlayer, Float:fDamage, iFlags)
{
	if (!is_entity_player(iPlayer))
		return HAM_IGNORED

	if (!(iFlags & DMG_BULLET))
		return HAM_IGNORED

	if (Player[iPlayer][PlrKnife] != g_iKnifeId)
		return HAM_IGNORED

	if (get_entvar(iEnt, var_impulse) == IMPULSE_MINION)
	{
		if (Player[iPlayer][PlrTeam] == get_entvar(iEnt, var_skin) + 1)
			return HAM_IGNORED

		new Float:fHealth = Float:get_entvar(iEnt, var_health)
		if (fHealth <= 0.0)
			kc_player_set_powerspeed(iPlayer, kc_player_get_powerspeed(iPlayer) + 9.0)
		else if (GetHamReturnStatus() != HAM_SUPERCEDE && iInflictor == iPlayer && fDamage > 0.0 && razor_minion(iPlayer, iEnt))
		{
			if (!Player[iPlayer][PlrDriveMode])
			{
				steal_speed(iPlayer, iEnt, 4.0, 4.0, true)
				Player[iPlayer][PlrStealDelay] = floatmax(Player[iPlayer][PlrStealDelay], get_gametime() + 0.5)
			}
			else if (get_user_weapon(iPlayer) == CSW_KNIFE && rg_entity_range(iPlayer, iEnt) <= 100.0)
			{
				new Float:vPush[3], Float:vOrigin[3]
				get_entvar(iEnt, var_origin, vPush)
				get_entvar(iPlayer, var_origin, vOrigin)
				xs_vec_sub(vPush, vOrigin, vPush)
				vPush[2] = 0.0
				xs_vec_normalize(vPush, vPush)
				xs_vec_mul_scalar(vPush, DRIVE_PUSH_FORCE, vPush)
				vPush[2] = DRIVE_PUSH_LIFT
				kc_player_set_powerspeed(iPlayer, floatmax(0.0, kc_player_get_powerspeed(iPlayer) - DRIVE_HIT_COST))
				razor_push_minion(iPlayer, iEnt, vPush, false)
			}
		}
	}

	return HAM_IGNORED
}

public sphere_think(iSphereEnt)
{
	new Float:vOrigin[3], iOwner = get_entvar(iSphereEnt, var_owner)
	get_entvar(iSphereEnt, var_origin, vOrigin)

	new Float:fRaidusKoef = floatmin(floatmax(get_entvar(iSphereEnt, var_sphere_power) / 60.0, 1.0), 2.5)
	new iSphereInitialSpeed = get_entvar(iSphereEnt, var_sphere_power)

	send_msg_TE_EXPLOSION(vOrigin, g_pExplosionSpr, 7 * floatround(fRaidusKoef), 12, TE_EXPLFLAG_NOSOUND)

	engfunc(EngFunc_EmitSound, iSphereEnt, CHAN_AUTO, SOUND_SPHERE_EXPLOSION, 1.0, ATTN_NORM, 0, PITCH_NORM)

	new iTarget = NULLENT, iTargets[MAX_PLAYERS * 3], iTargetsNum
	while ((iTarget = engfunc(EngFunc_FindEntityInSphere, iTarget, vOrigin, fRaidusKoef * SPHERE_RADIUS_EXPLOSION)) && iTargetsNum < sizeof iTargets)
	{
		if (is_user_alive(iTarget))
		{
			if (!kc_player_check_game_flag(iTarget, PLGF_IN_UNABILITY))
				iTargets[iTargetsNum++] = iTarget
		}
		else
		{
			switch (get_entvar(iTarget, var_impulse))
			{
				case IMPULSE_GHOST:
				{
					if (iSphereInitialSpeed >= 10 && Player[iOwner][PlrTeam] != get_entvar(iTarget, var_team))
						kc_player_set_capture(get_entvar(iTarget, var_owner), CAPTURE_NONE)
				}
				case IMPULSE_MINION:
				{
					if (razor_minion(iOwner, iTarget))
						iTargets[iTargetsNum++] = iTarget
				}
			}
		}
	}

	if (iTargetsNum)
	{
		new iSpeed = floatround((float(get_entvar(iSphereEnt, var_sphere_power))) / iTargetsNum)

		for (new i; i < iTargetsNum; i++)
		{
			iTarget = iTargets[i]
			if (is_user_alive(iTarget))
			{
				if (Player[iOwner][PlrTeam] == Player[iTarget][PlrTeam])
				{
					kc_player_set_powerspeed(iTarget, kc_player_get_powerspeed(iTarget) + iSpeed)
				}
				else
				{
					if (kc_player_in_reflection(iTarget))
					{
						kc_player_set_powerspeed(iTarget, kc_player_get_powerspeed(iTarget) + iSpeed)
					}
					else
					{
						kc_player_set_powerspeed(iTarget, kc_player_get_powerspeed(iTarget) - iSpeed)

						kc_player_set_death_reason(iTarget, "DEATH_REASON_ENERGY_WAVE")
						set_member(iTarget, m_LastHitGroup, HIT_GENERIC)
						ExecuteHamB(Ham_TakeDamage, iTarget, iSphereEnt, iOwner, 0.0, DMG_ENERGYBEAM | DMG_ALWAYSGIB)

						if (Player[iTarget][PlrStealingTarget])
							discharge_stealer(iTarget)
					}
				}
			}
			else if (iSpeed > 0)
			{
				razor_drain_minion(iOwner, iTarget, float(iSpeed), false)
				ExecuteHamB(Ham_TakeDamage, iTarget, iSphereEnt, iOwner, float(iSpeed), DMG_ENERGYBEAM | DMG_ALWAYSGIB)
			}
		}
	}

	sphere_remove(iSphereEnt)
}

public sphere_touch(iSphereEnt, iOther)
{
	if (!is_entity(iSphereEnt))
		return HC_CONTINUE

	if (is_entity_player(iOther))
	{
		static Float:fDelay[MAX_PLAYERS + 1]

		new iSpeedSphere = get_entvar(iSphereEnt, var_sphere_power)
		if (iSpeedSphere <= 0)
			return HC_CONTINUE

		new Float:fGameTime = get_gametime()
		if (fDelay[iOther] > fGameTime)
			return HC_CONTINUE

		new iOwner = get_entvar(iSphereEnt, var_owner)
		if (!Player[iOther][PlrIsAlive] || Player[iOwner][PlrTeam] == Player[iOther][PlrTeam] || kc_player_check_game_flag(iOther, PLGF_IN_UNABILITY))
			return HC_CONTINUE

		if (kc_player_in_reflection(iOther))
		{
			kc_player_set_powerspeed(iOther, kc_player_get_powerspeed(iOther) + SPHERE_STEAL_SPEED)
			set_entvar(iSphereEnt, var_sphere_power, max(0, iSpeedSphere - SPHERE_STEAL_SPEED))
		}
		else
		{
			Player[iOwner][PlrStolenSpeed][iOther] += SPHERE_STEAL_SPEED
			kc_player_set_powerspeed(iOther, kc_player_get_powerspeed(iOther) - SPHERE_STEAL_SPEED)
			set_entvar(iSphereEnt, var_sphere_power, iSpeedSphere + SPHERE_STEAL_SPEED)
		}

		fDelay[iOther] = fGameTime + 0.5
	}
	else
	{
		new iOwner = get_entvar(iSphereEnt, var_owner)
		if (razor_minion(iOwner, iOther) && get_entvar(iSphereEnt, var_sphere_power) > 0
			&& (g_fNpcSpawn[iOther] != Float:get_entvar(iOther, var_npcspawntime) || g_fNpcSphereDelay[iOther] <= get_gametime()))
		{
			razor_drain_minion(iOwner, iOther, float(SPHERE_STEAL_SPEED))
			g_fNpcSphereDelay[iOther] = get_gametime() + 0.5
			set_entvar(iSphereEnt, var_sphere_power, get_entvar(iSphereEnt, var_sphere_power) + SPHERE_STEAL_SPEED)
		}

		if (get_entvar(iOther, var_solid) > SOLID_TRIGGER)
		{
			engfunc(EngFunc_EmitSound, iSphereEnt, CHAN_AUTO,
				SOUNDS_SPHERE_BOUNCE[random(sizeof SOUNDS_SPHERE_BOUNCE)], 1.0, ATTN_NORM, 0, PITCH_NORM)
		}
	}

	return HC_CONTINUE
}

sphere_remove(iSphereEnt)
{
	new iShellEnt = get_entvar(iSphereEnt, var_sphere_shell)
	if (!is_nullent(iShellEnt))
		rg_remove_entity(iShellEnt)

	rg_remove_entity(iSphereEnt)

	new iOwner = get_entvar(iSphereEnt, var_owner)
	if (is_entity_player(iOwner))
		Player[iOwner][PlrSphereEnt] = 0
}

public efk_status_draw(iPlayer, iSubject, iKnifeId)
{
	if (iKnifeId != g_iKnifeId)
		return PLUGIN_CONTINUE

	new iSphereEnt = Player[iSubject][PlrSphereEnt]

	set_hudmessage(255, 255, 255, 0.01, -0.69, 0, 0.0, 0.4, 0.0, 0.0, HUDCHANNEL_STATUS)

	if (iSphereEnt)
	{
		show_hudmessage(iPlayer, "Blow Up (E): %i power^nCorrection (F)^nDrive (T): %s",
			get_entvar(iSphereEnt, var_sphere_power),
			DRIVE_MODE_NAMES[_:Player[iSubject][PlrDriveMode]])
	}
	else
	{
		show_hudmessage(iPlayer, "Drive (T): %s", DRIVE_MODE_NAMES[_:Player[iSubject][PlrDriveMode]])
	}

	return PLUGIN_CONTINUE
}

public efk_player_change_team(iPlayer, iTeam)
{
	Player[iPlayer][PlrTeam] = iTeam
}

public efk_change_knife_core_post(iPlayer, iKnifeId)
{
	if (Player[iPlayer][PlrKnife] == g_iKnifeId && iKnifeId != g_iKnifeId)
		razor_return_minions(iPlayer)
	Player[iPlayer][PlrKnife] = iKnifeId

	if (g_iKnifeId != iKnifeId)
	{
		if (Player[iPlayer][PlrStealingTarget])
			out_stealing(iPlayer, Player[iPlayer][PlrStealingTarget])

		for (new iTarget = 1; iTarget <= MaxClients; iTarget++)
			return_stolen_speed(iPlayer, iTarget)

		if (kc_player_get_powerspeed(iPlayer) > 0.0)
			kc_player_set_powerspeed(iPlayer, 0.0)

		if (Player[iPlayer][PlrDriveMode])
			razor_set_drive(iPlayer, false)

		Player[iPlayer][PlrFallDamageRestore] = 0
		Player[iPlayer][PlrWasPunchFallDamage] = false
		razor_punch_end(iPlayer)
	}
	else
	{
		new iStealer = get_stealer(iPlayer)
		if (iStealer)
			out_stealing(iStealer, iPlayer)
	}
}

public efk_crosshair_draw_pre(iPlayer, iTarget, &AbilityType:iAbilType, bool:bDistanceAllowed)
{
	if (Player[iPlayer][PlrKnife] != g_iKnifeId)
		return PLUGIN_CONTINUE

	if (razor_minion(iPlayer, iTarget))
	{
		kc_player_set_crosshair(iPlayer, !bDistanceAllowed ? CROSSHAIR_FAR : (razor_can_steal(iPlayer, iTarget) ? CROSSHAIR_OK : CROSSHAIR_CANNOT))
		return PLUGIN_HANDLED
	}
	if (is_entity_player(iTarget) && !razor_can_steal(iPlayer, iTarget))
		return _:CROSSHAIR_CANNOT

	return PLUGIN_CONTINUE
}

bool:razor_can_steal(iPlayer, iTarget)
{
	if (get_stealer(iTarget))
		return false

	return bool:(!Player[iPlayer][PlrStealingTarget] && (!is_entity_player(iTarget) || Player[iTarget][PlrKnife] != g_iKnifeId)
		&& !(get_entvar(iPlayer, var_flags) & FL_INWATER) && !(get_entvar(iTarget, var_flags) & FL_INWATER)
		&& razor_power(iTarget) >= MIN_POWER_SPEED_STEAL)
}

public efk_ability_pre(iPlayer, iTarget)
{
	if (Player[iPlayer][PlrKnife] != g_iKnifeId || !razor_minion(iPlayer, iTarget))
		return PLUGIN_CONTINUE

	if (efk_ability(iPlayer, iTarget) == PLUGIN_CONTINUE)
		kc_player_set_abil1_charge(iPlayer, -1.0)
	return PLUGIN_HANDLED
}

public efk_ability(iPlayer, iTarget)
{
	return start_stealing(iPlayer, iTarget) ? PLUGIN_CONTINUE : PLUGIN_HANDLED
}

public efk_ability2(iPlayer)
{
	if (Player[iPlayer][PlrSphereEnt])
		return PLUGIN_HANDLED

	if (Player[iPlayer][PlrSphereJustExploded])
		return PLUGIN_HANDLED

	new Float:fPowerSpeed = kc_player_get_powerspeed(iPlayer)

	if (fPowerSpeed < ABIL2_MIN_POWER_SPEED)
		return PLUGIN_HANDLED

	if (pev(iPlayer, pev_viewmodel) != g_pKnifeVStr)
		return PLUGIN_HANDLED

	new iSphereEnt = rg_create_entity(SZ_ENV_SPRITE)
	if (is_nullent(iSphereEnt))
		return PLUGIN_HANDLED

	new Float:vOrigin[3], Float:vVelocity[3]
	get_entvar(iPlayer, var_origin, vOrigin)
	get_entvar(iPlayer, var_view_ofs, vVelocity)
	xs_vec_add(vOrigin, vVelocity, vOrigin)

	get_entvar(iPlayer, var_v_angle, vVelocity)
	engfunc(EngFunc_MakeVectors, vVelocity)
	global_get(glb_v_forward, vVelocity)
	xs_vec_mul_scalar(vVelocity, SPHERE_MAXSPEED, vVelocity)

	engfunc(EngFunc_SetOrigin, iSphereEnt, vOrigin)
	engfunc(EngFunc_SetModel, iSphereEnt, "models/rpgrocket.mdl")
	engfunc(EngFunc_SetSize, iSphereEnt, Float:{-4.0, -4.0, -4.0}, Float:{4.0, 4.0, 4.0})

	new iSphereSpeed = fPowerSpeed > 0.0 ? max(1, floatround(fPowerSpeed / 2.0)) : 0

	kc_player_set_powerspeed(iPlayer, fPowerSpeed - float(iSphereSpeed))

	set_entvar(iSphereEnt, var_origin, vOrigin)
	set_entvar(iSphereEnt, var_velocity, vVelocity)
	set_entvar(iSphereEnt, var_movetype, MOVETYPE_BOUNCE)
	set_entvar(iSphereEnt, var_solid, SOLID_TRIGGER)
	set_entvar(iSphereEnt, var_owner, iPlayer)
	set_entvar(iSphereEnt, var_sphere_power, iSphereSpeed)
	set_entvar(iSphereEnt, var_classname, CLASSNAME_RAZOR_SPHERE)
	set_entvar(iSphereEnt, var_impulse, IMPULSE_RAZOR_SPHERE)
	set_entvar(iSphereEnt, var_gravity, 0.000001)
	set_entvar(iSphereEnt, var_renderamt, 0.0)
	set_entvar(iSphereEnt, var_rendermode, kRenderTransAdd)
	set_entvar(iSphereEnt, var_nextthink, get_gametime() + SPHERE_LIFETIME)

	SetThink(iSphereEnt, "sphere_think")
	SetTouch(iSphereEnt, "sphere_touch")

	new iShellEnt = rg_create_entity(SZ_ENV_SPRITE)
	if (is_nullent(iShellEnt))
	{
		rg_remove_entity(iSphereEnt)
		return PLUGIN_HANDLED
	}

	engfunc(EngFunc_SetModel, iShellEnt, MODEL_SPHERE)

	set_entvar(iShellEnt, var_movetype, MOVETYPE_FOLLOW)
	set_entvar(iShellEnt, var_aiment, iSphereEnt)
	set_entvar(iShellEnt, var_scale, 0.3)
	set_entvar(iShellEnt, var_classname, CLASSNAME_SPHERE_SHELL)

	set_entvar(iShellEnt, var_renderfx, kRenderFxNone)
	set_entvar(iShellEnt, var_rendercolor, Float:{255.0, 255.0, 255.0})
	set_entvar(iShellEnt, var_rendermode, kRenderTransAdd)
	set_entvar(iShellEnt, var_renderamt, 255.0)

	set_entvar(iSphereEnt, var_sphere_shell, iShellEnt)

	set_entvar(iShellEnt, var_framerate, 10.0)
	set_entvar(iShellEnt, var_spawnflags, SF_SPRITE_STARTON)
	dllfunc(DLLFunc_Spawn, iShellEnt)

	kc_player_set_view_anim(iPlayer, VIEW_SEQ_SHOOT)

	engfunc(EngFunc_EmitSound, iSphereEnt, CHAN_AUTO,
		SOUNDS_SPHERE_BOUNCE[random(sizeof SOUNDS_SPHERE_BOUNCE)], 1.0, ATTN_NORM, 0, PITCH_NORM)

	new iItem = get_member(iPlayer, m_pActiveItem)
	if (!is_nullent(iItem))
	{
		set_member(iItem, m_Weapon_flNextPrimaryAttack, 1.0)
		set_member(iItem, m_Weapon_flNextSecondaryAttack, 1.0)
		set_member(iItem, m_Weapon_flTimeWeaponIdle, 1.0)
	}

	set_entvar(iPlayer, var_oldbuttons, get_entvar(iPlayer, var_oldbuttons) | IN_USE | IN_RELOAD)

	Player[iPlayer][PlrSphereEnt] = iSphereEnt

	return PLUGIN_CONTINUE
}

public efk_ability3(iPlayer)
{
	if (!(get_entvar(iPlayer, var_flags) & FL_ONGROUND) && get_entvar(iPlayer, var_movetype) != MOVETYPE_FLY)
		return PLUGIN_HANDLED

	if (Player[iPlayer][PlrDriveMode] && kc_player_get_powerspeed(iPlayer) >= DRIVE_PUNCH_COST)
	{
		kc_player_set_powerspeed(iPlayer, kc_player_get_powerspeed(iPlayer) - DRIVE_PUNCH_COST)
		g_bDrivePunchBoost[iPlayer] = true
	}

	kc_player_unfreeze(iPlayer)
	kc_player_set_bair(iPlayer, FL_BAIR_CLIMB)

	Player[iPlayer][PlrInPush] = true
	Player[iPlayer][PlrPunchHitEnemy] = false
	Player[iPlayer][PlrPunchHitWall] = false

	new Float:fPunchSpeed = kc_player_get_powerspeed(iPlayer) * 0.25
	if (fPunchSpeed > 0.0)
	{
		Player[iPlayer][PlrPushSpeed] = fPunchSpeed
	}
	else
	{
		Player[iPlayer][PlrPushSpeed] = 0.0
	}

	new Float:vVelocity[3]
	velocity_by_aim(iPlayer, ABIL3_FORCE, vVelocity)
	fix_velocity(vVelocity)
	set_entvar(iPlayer, var_velocity, vVelocity)
	set_entvar(iPlayer, var_flags, get_entvar(iPlayer, var_flags) & ~FL_ONGROUND)

	vVelocity[2] = 0.0
	xs_vec_copy(vVelocity, Player[iPlayer][PlrLastVelocity])

	emit_sound(iPlayer, CHAN_BODY, SOUND_JUMP, VOL_NORM, ATTN_NORM, 0, 90)
	razor_trail_start(iPlayer)

	return PLUGIN_CONTINUE
}

public efk_ability3_post(iPlayer)
{
	if (!g_bDrivePunchBoost[iPlayer])
		return

	g_bDrivePunchBoost[iPlayer] = false

	if (Player[iPlayer][PlrKnife] == g_iKnifeId)
		kc_player_set_abil3_charge(iPlayer, DRIVE_PUNCH_CHARGE)
}

public efk_disenergy(iPlayer)
{
	if (Player[iPlayer][PlrStealingTarget])
		discharge_stealer(iPlayer)
}

public efk_swap(iPlayer, iTarget, bool:bFriendly)
{
	if (bFriendly)
	{
		new iStealer = get_stealer(iPlayer)
		if (iStealer)
		{
			out_stealing(iStealer, iTarget)
			start_stealing(iStealer, iPlayer)
		}
	}
}

public efk_ability_toggle(iPlayer)
{
	if (Player[iPlayer][PlrKnife] != g_iKnifeId)
		return PLUGIN_CONTINUE

	if (!Player[iPlayer][PlrDriveMode])
	{
		if (kc_player_get_powerspeed(iPlayer) < DRIVE_MIN_POWER_SPEED)
			return PLUGIN_HANDLED

		razor_set_drive(iPlayer, true)
	}
	else
	{
		razor_set_drive(iPlayer, false)
	}

	return PLUGIN_HANDLED
}

razor_set_drive(iPlayer, bool:bEnable)
{
	Player[iPlayer][PlrDriveMode] = bEnable

	if (bEnable)
	{
		kc_player_set_game_flag(iPlayer, PLGF_IN_POWERSPEED_DRIVE)
		send_msg_ScreenFade((1<<12), 0, FFADE_MODULATE | FFADE_STAYOUT, {STATUS_COLOR_R, STATUS_COLOR_G, STATUS_COLOR_B}, 22, MSG_ONE, _, iPlayer)
	}
	else
	{
		kc_player_unset_game_flag(iPlayer, PLGF_IN_POWERSPEED_DRIVE)
		send_msg_ScreenFade((1<<10), 0, FFADE_MODULATE, {STATUS_COLOR_R, STATUS_COLOR_G, STATUS_COLOR_B}, 0, MSG_ONE, _, iPlayer)
	}
}

steal_speed(iPlayer, iTarget, Float:fAdd, Float:fSub, bool:bReturn=false)
{
	kc_player_set_powerspeed(iPlayer, kc_player_get_powerspeed(iPlayer) + fAdd)
	if (is_entity_player(iTarget))
		kc_player_set_powerspeed(iTarget, kc_player_get_powerspeed(iTarget) - fSub)
	else
		razor_drain_minion(iPlayer, iTarget, fSub, bReturn)
}

bool:razor_punch_try_hit_enemy(iPlayer)
{
	new iPushedPlayers[MAX_PLAYERS * 3], iPushedPlayersNum, Float:vVec[3]

	get_ahead_origin(iPlayer, Player[iPlayer][PlrLastVelocity], 35.0, vVec)
	new iTarget = NULLENT
	while ((iTarget = engfunc(EngFunc_FindEntityInSphere, iTarget, vVec, 45.0)) && iPushedPlayersNum < sizeof iPushedPlayers)
	{
		if (!is_entity_player(iTarget))
		{
			if (razor_minion(iPlayer, iTarget))
				iPushedPlayers[iPushedPlayersNum++] = iTarget
			continue
		}

		if (iTarget == iPlayer || !Player[iTarget][PlrIsAlive])
			continue

		if (Player[iTarget][PlrTeam] != Player[iPlayer][PlrTeam] && !kc_player_check_game_flag(iTarget, PLGF_IN_UNABILITY))
			iPushedPlayers[iPushedPlayersNum++] = iTarget
	}

	if (!iPushedPlayersNum)
		return false

	xs_vec_copy(Player[iPlayer][PlrLastVelocity], vVec)
	fix_velocity(vVec)

	for (new i; i < iPushedPlayersNum; i++)
	{
		iTarget = iPushedPlayers[i]
		if (!is_entity_player(iTarget))
		{
			razor_push_minion(iPlayer, iTarget, vVec, true)
			steal_speed(iPlayer, iTarget, 20.0, 20.0)
			continue
		}

		kc_player_unfreeze(iTarget)

		kc_player_slow(iTarget, ABIL3_SLOW_MUL, ABIL3_SLOW_TIME)
		steal_speed(iPlayer, iTarget, 20.0, 20.0)

		set_member(iTarget, m_flVelocityModifier, 1.0)
		set_entvar(iTarget, var_velocity, vVec)
	}

	xs_vec_neg(Player[iPlayer][PlrLastVelocity], vVec)
	xs_vec_mul_scalar(vVec, 0.5, vVec)
	set_entvar(iPlayer, var_velocity, vVec)
	emit_sound(iPlayer, CHAN_STATIC, SOUND_PUNCH, VOL_NORM, ATTN_NORM, 0, 90)

	return true
}

bool:razor_punch_try_hit_wall(iPlayer)
{
	new Float:vVec[3], Float:vVecEnd[3]
	xs_vec_copy(Player[iPlayer][PlrLastVelocity], vVecEnd)
	get_entvar(iPlayer, var_origin, vVec)

	new iHit
	xs_vec_add(vVecEnd, vVec, vVecEnd)
	engfunc(EngFunc_TraceLine, vVec, vVecEnd, IGNORE_MONSTERS, iPlayer, 0)
	get_tr2(0, TR_vecEndPos, vVecEnd)

	if (get_distance_f(vVec, vVecEnd) > 32.0)
	{
		if (~get_entvar(iPlayer, var_flags) & FL_ONGROUND)
			return false

		vVecEnd = vVec
		vVecEnd[2] -= 8192.0
		engfunc(EngFunc_TraceLine, vVec, vVecEnd, IGNORE_MONSTERS, iPlayer, 0)
		get_tr2(0, TR_vecEndPos, vVecEnd)
	}

	iHit = (iHit = get_tr2(0, TR_pHit)) == -1 ? 0 : iHit

	if (!iHit
		|| (!is_nullent(iHit) && (~get_entvar(iHit, var_flags) & FL_KILLME) && (get_entvar(iHit, var_solid) == SOLID_BSP || get_entvar(iHit, var_movetype) == MOVETYPE_PUSHSTEP)))
	{
		write_decal_break(vVecEnd, iHit)
		write_decal_break(vVecEnd, iHit)
		draw_rocks(vVecEnd)

		new Float:vAxis[3]
		vAxis[0] = vVecEnd[0]
		vAxis[1] = vVecEnd[1]
		vAxis[2] = vVecEnd[2] + 32.0 + 100 * 2
		send_msg_TE_BEAMCYLINDER(vVecEnd, vAxis, g_pBeamSpr,
			0, 0, 2, 25, 0, {255, 255, 255}, 50, 0, MSG_PVS, vVecEnd)

		emit_sound(iPlayer, CHAN_STATIC, SOUND_PUNCH, VOL_NORM, ATTN_NORM, 0, 90)

		new Float:vNormal[3], Float:vTargetOrigin[3], Float:vTargetVelocity[3]
		get_tr2(0, TR_vecPlaneNormal, vNormal)
		vNormal[0] = -vNormal[0]
		vNormal[1] = -vNormal[1]

		new iTarget = NULLENT
		while ((iTarget = engfunc(EngFunc_FindEntityInSphere, iTarget, vVecEnd, ABIL3_SCREENSHAKE_RADIUS)))
		{
			new bool:bMinion = !is_entity_player(iTarget)
			if (bMinion && !razor_minion(iPlayer, iTarget))
				continue

			if (iTarget == iPlayer)
			{
				send_msg_ScreenShake((1<<14), (1<<14), (1<<14), MSG_ONE, _, iTarget)
				continue
			}

			if (!bMinion && (!Player[iTarget][PlrIsAlive] || kc_player_check_game_flag(iTarget, PLGF_IN_UNABILITY)))
				continue

			get_entvar(iTarget, var_origin, vTargetOrigin)
			xs_vec_sub(vTargetOrigin, vVecEnd, vTargetVelocity)
			xs_vec_normalize(vTargetVelocity, vTargetVelocity)

			if (-0.3 < vNormal[2] < 0.3)
			{
				if (xs_vec_dot(vNormal, vTargetVelocity) < -0.2)
					continue

				xs_vec_normalize(vTargetVelocity, vTargetVelocity)
				vTargetVelocity[2] = 0.5
			}
			else
			{
				xs_vec_normalize(vTargetVelocity, vTargetVelocity)
				vTargetVelocity[2] = 0.8
			}

			if (bMinion)
			{
				xs_vec_mul_scalar(vTargetVelocity, ABIL3_SCREENSHAKE_VELOCITY, vTargetVelocity)
				razor_push_minion(iPlayer, iTarget, vTargetVelocity, true)
				continue
			}

			send_msg_ScreenShake((1<<14), (1<<14), (1<<14), MSG_ONE, _, iTarget)
			if (Player[iTarget][PlrTeam] == Player[iPlayer][PlrTeam])
				continue

			kc_player_unfreeze(iTarget)
			set_member(iTarget, m_flVelocityModifier, 0.0)
			set_entvar(iTarget, var_flags, get_entvar(iTarget, var_flags) & ~FL_ONGROUND)

			xs_vec_mul_scalar(vTargetVelocity, ABIL3_SCREENSHAKE_VELOCITY, vTargetVelocity)
			set_entvar(iTarget, var_velocity, vTargetVelocity)
			kc_player_slow(iTarget, ABIL3_SLOW_MUL, ABIL3_SLOW_TIME)
		}
	}

	return true
}

bool:razor_punch_explosion(iPlayer)
{
	if (Player[iPlayer][PlrPunchHitEnemy] || Player[iPlayer][PlrPunchHitWall] || razor_punch_try_hit_enemy(iPlayer))
	{
		razor_punch_end(iPlayer)
		return true
	}

	if (Player[iPlayer][PlrPushSpeed] == 0.0)
	{
		razor_punch_end(iPlayer)
		return false
	}

	razor_punch_try_hit_wall(iPlayer)

	razor_punch_end(iPlayer)
	return true
}

discharge_stealer(const iPlayer)
{
	out_stealing(iPlayer, Player[iPlayer][PlrStealingTarget])
}

get_stealer(const iPlayer)
{
	for (new iStealer = 1; iStealer <= MaxClients; iStealer++)
		if (Player[iStealer][PlrStealingTarget] == iPlayer)
			return iStealer
	return 0
}

bool:start_stealing(const iPlayer, const iTarget)
{
	if (!razor_can_steal(iPlayer, iTarget))
		return false

	new iBeamEnt = Beam_Create(MODEL_BEAM, 30.0)
	if (is_nullent(iBeamEnt))
	{
		Player[iPlayer][PlrRazorBeam] = 0
		return false
	}

	Beam_EntsInit(iBeamEnt, iPlayer, iTarget)
	Beam_SetColor(iBeamEnt, {0.0, 0.0, 255.0})
	Beam_SetNoise(iBeamEnt, 30)
	set_entvar(iBeamEnt, var_impulse, IMPULSE_RAZOR_BEAM)

	Player[iPlayer][PlrRazorBeam] = iBeamEnt

	engfunc(EngFunc_EmitSound, iPlayer, CHAN_STATIC, SOUND_STEAL_START, 1.0, ATTN_NORM, 0, PITCH_NORM)
	engfunc(EngFunc_EmitSound, iPlayer, CHAN_STREAM, SOUND_STEAL_LOOP, 1.0, ATTN_NORM, 0, PITCH_NORM)

	set_stealing_icon(iPlayer)
	if (is_entity_player(iTarget))
		set_stealing_icon(iTarget)
	else
		Player[iPlayer][PlrStealingSpawn] = get_entvar(iTarget, var_npcspawntime)

	Player[iPlayer][PlrStealingTarget] = iTarget
	Player[iPlayer][PlrStealDelay] = get_gametime() + 0.5

	kc_player_set_game_flag(iPlayer, PLGF_IN_LOCK_POWER_SPEED | PLGF_IN_MARKED_VISIBILITY)
	if (is_entity_player(iTarget))
		kc_player_set_game_flag(iTarget, PLGF_IN_LOCK_POWER_SPEED | PLGF_IN_MARKED_VISIBILITY)

	return true
}

out_stealing(const iPlayer, const iTarget)
{
	if (!is_nullent(Player[iPlayer][PlrRazorBeam]))
		rg_remove_entity(Player[iPlayer][PlrRazorBeam])
	Player[iPlayer][PlrRazorBeam] = 0

	engfunc(EngFunc_EmitSound, iPlayer, CHAN_STREAM, SOUND_STEAL_LOOP, 1.0, ATTN_NORM, SND_STOP, PITCH_NORM)
	if (is_entity_player(iTarget))
		engfunc(EngFunc_EmitSound, iTarget, CHAN_STREAM, SOUND_STEAL_LOOP, 1.0, ATTN_NORM, SND_STOP, PITCH_NORM)

	engfunc(EngFunc_EmitSound, iPlayer, CHAN_STREAM, SOUND_STEAL_END, 1.0, ATTN_NORM, 0, PITCH_NORM)
	if (is_entity_player(iTarget))
		engfunc(EngFunc_EmitSound, iTarget, CHAN_STREAM, SOUND_STEAL_END, 1.0, ATTN_NORM, 0, PITCH_NORM)

	remove_stealing_icon(iPlayer)
	if (is_entity_player(iTarget))
		remove_stealing_icon(iTarget)

	kc_player_unset_game_flag(iPlayer, PLGF_IN_LOCK_POWER_SPEED | PLGF_IN_MARKED_VISIBILITY)
	if (is_entity_player(iTarget))
		kc_player_unset_game_flag(iTarget, PLGF_IN_LOCK_POWER_SPEED | PLGF_IN_MARKED_VISIBILITY)

	Player[iPlayer][PlrStealingTarget] = 0
}

return_stolen_speed(const iPlayer, const iTarget)
{
	new Float:fStolenSpeed = Player[iPlayer][PlrStolenSpeed][iTarget]
	if (fStolenSpeed <= 0.0)
		return

	new Float:fCurrSpeed = kc_player_get_powerspeed(iTarget)
	if (fCurrSpeed < 0.0)
	{
		new Float:fTotalSpeed = floatmin(fCurrSpeed + fStolenSpeed, 0.0)
		kc_player_set_powerspeed(iTarget, fTotalSpeed)
	}

	Player[iPlayer][PlrStolenSpeed][iTarget] = 0.0
}

razor_punch_end(iPlayer)
{
	if (Player[iPlayer][PlrInPush])
	{
		Player[iPlayer][PlrInPush] = false
		Player[iPlayer][PlrPunchHitEnemy] = false
		Player[iPlayer][PlrPunchHitWall] = false

		razor_trail_stop(iPlayer)
	}
}

razor_trail_start(iPlayer)
{
	if (Player[iPlayer][PlrTrailActive])
		return

	Player[iPlayer][PlrTrailActive] = true
	send_msg_TE_BEAMFOLLOW(iPlayer | 0x1000, g_pBeamSpr, 5, 2, ABIL3_GREEN_COLOR, 150)
	send_msg_TE_BEAMFOLLOW(iPlayer | 0x2000, g_pBeamSpr, 5, 2, ABIL3_RED_COLOR, 150)
}

razor_trail_stop(iPlayer)
{
	if (!Player[iPlayer][PlrTrailActive])
		return

	Player[iPlayer][PlrTrailActive] = false
	send_msg_TE_KILLBEAM(iPlayer | 0x1000, MSG_ALL)
	send_msg_TE_KILLBEAM(iPlayer | 0x2000, MSG_ALL)
}

set_stealing_icon(const iPlayer)
{
	send_msg_StatusIcon(true, SZ_DMG_SHOCK, {0, 125, 255}, MSG_ONE, _, iPlayer)
}

remove_stealing_icon(const iPlayer)
{
	send_msg_StatusIcon(false, SZ_DMG_SHOCK, _, MSG_ONE, _, iPlayer)
}

fix_velocity(Float:vVelocity[3])
{
	if (vVelocity[2] < 0.0)
		vVelocity[2] = 250.0
	else
		vVelocity[2] += 250.0
}

write_decal_break(Float:vOrigin[3], iHit)
{
	if (iHit)
		send_msg_TE_DECAL(vOrigin, random_num(138, 141), iHit, MSG_PAS, vOrigin)
	else
		send_msg_TE_WORLDDECAL(vOrigin, random_num(138, 141), MSG_PAS, vOrigin)
}

draw_rocks(Float:vOrigin[3])
{
	new aPlayers[MAX_PLAYERS], iPlayerNum
	get_players(aPlayers, iPlayerNum, "c")

	for (new i, iPlayer; i < iPlayerNum; i++)
	{
		iPlayer = aPlayers[i]
		if (kc_player_get_options(iPlayer) & OPTION_DISABLE_PARTICLES)
			continue

		send_msg_TE_BREAKMODEL(vOrigin, Float:{16.0, 16.0, 16.0}, Float:{0.0, 0.0, 0.0}, 20, g_pRockGibsMdl, 125, 30, 0, MSG_ONE_UNRELIABLE, _, iPlayer)
	}
}

get_ahead_origin(iPlayer, const Float:vDir[], Float:fLen, Float:vOriginPosition[3])
{
	new Float:vViewOffset[3], Float:vOrigin[3]
	get_entvar(iPlayer, var_view_ofs, vViewOffset)
	get_entvar(iPlayer, var_origin, vOrigin)
	xs_vec_add(vOrigin, vViewOffset, vOrigin)
	xs_vec_normalize(vDir, vViewOffset)
	xs_vec_mul_scalar(vViewOffset, fLen, vViewOffset)
	xs_vec_add(vOrigin, vViewOffset, vOriginPosition)
}

Float:rg_entity_range(iEnt1, iEnt2)
{
	static Float:vOrigin1[3], Float:vOrigin2[3]
	get_entvar(iEnt1, var_origin, vOrigin1)
	get_entvar(iEnt2, var_origin, vOrigin2)

	return get_distance_f(vOrigin1, vOrigin2)
}