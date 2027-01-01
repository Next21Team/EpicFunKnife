#if defined _efk_ice_included
	#endinput
#endif
#define _efk_ice_included

new const MODEL_ICEBLOCK[] = "models/next21_efk/ice_rise.mdl"

// Body 0..2 follows var_npctype. The last mesh is the player crystal cluster.
#define ICE_BODY_PLAYER 3
#define ICE_RISE_TIME 0.7

stock ice_start(iBlock, iBody)
{
	engfunc(EngFunc_SetModel, iBlock, MODEL_ICEBLOCK)
	set_entvar(iBlock, var_body, iBody)
	set_entvar(iBlock, var_sequence, 0)
	set_entvar(iBlock, var_animtime, get_gametime())
	set_entvar(iBlock, var_framerate, 0.0)
	set_entvar(iBlock, var_frame, 0.0)
}

stock bool:ice_advance(iBlock, Float:fTime)
{
	new Float:fElapsed = fTime - Float:get_entvar(iBlock, var_animtime)
	if (fElapsed >= ICE_RISE_TIME)
	{
		if (Float:get_entvar(iBlock, var_frame) < 255.0)
			set_entvar(iBlock, var_frame, 255.0)
		return false
	}

	set_entvar(iBlock, var_frame, fElapsed * (255.0 / ICE_RISE_TIME))
	return true
}
