// Adds a new argument to special_democharge, blocks using shield charge if there's not enough rage

#pragma semicolon 1
#pragma newdecls required

static int ShieldRef[MAXTF2PLAYERS] = {INVALID_ENT_REFERENCE, ...};
static int BlockedShield[MAXTF2PLAYERS] = {INVALID_ENT_REFERENCE, ...};
static float BlockedShieldRate[MAXTF2PLAYERS];

void Demopan_BossCreated(int client, BossData cfg)
{
	AbilityData ability = cfg.GetAbility("special_democharge");
	if(ability && ability.GetBool("arclight"))
	{
		SDKUnhook(client, SDKHook_PreThinkPost, DemopanPreThinkPost);
		SDKHook(client, SDKHook_PreThinkPost, DemopanPreThinkPost);
	}
}

void Demopan_BossRemoved(int client)
{
	SDKUnhook(client, SDKHook_PreThinkPost, DemopanPreThinkPost);
	UnblockShield(client);
	ShieldRef[client] = INVALID_ENT_REFERENCE;
}

static void DemopanPreThinkPost(int client)
{
	BossData boss = FF2R_GetBossData(client);
	AbilityData ability;
	if(!boss || !(ability = boss.GetAbility("special_democharge")))
	{
		UnblockShield(client);
		return;
	}

	if(!IsPlayerAlive(client))
		return;

	int shield = GetShield(client);
	if(shield == -1)
		return;

	char slot[8];
	ability.GetString("slot", slot, sizeof(slot), "0");
	float charge = GetBossCharge(boss, slot);

	int alive = TotalPlayersAliveEnemy(CvarFriendlyFire.BoolValue ? -1 : GetClientTeam(client));

	float required = GetFormula(ability, "minimum", alive, 10.0) + GetFormula(ability, "rage", alive, 1.0);
	if(charge < required)
	{
		BlockShield(client, shield);

		if(!TF2_IsPlayerInCondition(client, TFCond_Charging) && GetEntPropFloat(client, Prop_Send, "m_flChargeMeter") > 0.0)
			SetEntPropFloat(client, Prop_Send, "m_flChargeMeter", 0.0);
	}
	else
	{
		UnblockShield(client);
	}
}

static int GetShield(int client)
{
	int entity = EntRefToEntIndex(ShieldRef[client]);
	if(entity != -1 && GetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity") == client)
		return entity;

	entity = -1;
	while((entity = FindEntityByClassname(entity, "tf_wearable_demoshield")) != -1)
	{
		if(GetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity") == client && !GetEntProp(entity, Prop_Send, "m_bDisguiseWearable"))
		{
			ShieldRef[client] = EntIndexToEntRef(entity);
			return entity;
		}
	}

	ShieldRef[client] = INVALID_ENT_REFERENCE;
	return -1;
}

static void BlockShield(int client, int shield)
{
	int ref = EntIndexToEntRef(shield);
	if(BlockedShield[client] == ref)
		return;

	UnblockShield(client);

	float rate;
	if(!Attrib_Get(shield, "charge recharge rate increased", _, rate))
		rate = 1.0;

	BlockedShield[client] = ref;
	BlockedShieldRate[client] = rate;
	Attrib_Set(shield, "charge recharge rate increased", _, 0.1);
}

static void UnblockShield(int client)
{
	if(BlockedShield[client] == INVALID_ENT_REFERENCE)
		return;

	int shield = EntRefToEntIndex(BlockedShield[client]);
	BlockedShield[client] = INVALID_ENT_REFERENCE;

	if(shield != -1)
		Attrib_Set(shield, "charge recharge rate increased", _, BlockedShieldRate[client]);
}
