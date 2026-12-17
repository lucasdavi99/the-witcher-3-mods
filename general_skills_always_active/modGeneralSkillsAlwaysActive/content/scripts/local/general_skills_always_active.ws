// General Skills Always Active
// Skills da arvore General (S_Perk_*) ficam ativas assim que aprendidas, sem ocupar slot.
// Combate, Sinais e Pocoes continuam exigindo slot.
//
// Como funciona: a skill General "aprendida" conta como equipada (IsSkillEquipped) e os efeitos
// de equipar (OnSkillEquip) sao aplicados uma unica vez. O estado aplicado fica salvo em facts
// ("gsaa_applied_<skill>"), porque as abilities adicionadas ao personagem persistem no save.

@addField(W3PlayerAbilityManager)
var gsaaBusy : bool;

@addField(W3PlayerWitcher)
var gsaaSyncDone : bool;

@addField(W3PlayerWitcher)
var gsaaSyncTimer : float;

@addMethod(W3PlayerAbilityManager)
function GSAA_IsAutoSkill( skill : ESkill ) : bool
{
	var idx : int;

	idx = (int)skill;
	if ( idx <= 0 || idx >= skills.Size() )
		return false;

	return skills[idx].skillPath == ESP_Perks && !skills[idx].isCoreSkill;
}

@addMethod(W3PlayerAbilityManager)
function GSAA_IsLearned( skill : ESkill ) : bool
{
	return skills[(int)skill].level > 0 && !skills[(int)skill].isTemporary;
}

@addMethod(W3PlayerAbilityManager)
function GSAA_Fact( skill : ESkill ) : string
{
	return "gsaa_applied_" + NameToString( SkillEnumToName( skill ) );
}

@addMethod(W3PlayerAbilityManager)
function GSAA_IsApplied( skill : ESkill ) : bool
{
	return FactsQuerySum( GSAA_Fact( skill ) ) > 0;
}

@addMethod(W3PlayerAbilityManager)
function GSAA_Apply( skill : ESkill )
{
	if ( GSAA_IsApplied( skill ) )
		return;

	FactsSet( GSAA_Fact( skill ), 1 );
	OnSkillEquip( skill );
}

@addMethod(W3PlayerAbilityManager)
function GSAA_Unapply( skill : ESkill )
{
	if ( !GSAA_IsApplied( skill ) )
		return;

	OnSkillUnequip( skill );
	FactsRemove( GSAA_Fact( skill ) );
}

@addMethod(W3PlayerAbilityManager)
function GSAA_UnapplyAll()
{
	var i : int;

	for ( i = 0; i < skills.Size(); i += 1 )
	{
		if ( GSAA_IsAutoSkill( skills[i].skillType ) )
			GSAA_Unapply( skills[i].skillType );
	}
}

// Idempotente: aplica o que esta aprendido e ainda nao aplicado (saves antigos / skills que
// estavam em slot) e limpa marcas orfas.
@addMethod(W3PlayerAbilityManager)
function GSAA_SyncAll()
{
	var i, slotID : int;
	var skill : ESkill;

	for ( i = 0; i < skills.Size(); i += 1 )
	{
		skill = skills[i].skillType;
		if ( !GSAA_IsAutoSkill( skill ) )
			continue;

		if ( GSAA_IsLearned( skill ) )
		{
			if ( !GSAA_IsApplied( skill ) )
			{
				slotID = GetSkillSlotID( skill );
				if ( slotID > 0 )
					UnequipSkill( slotID );

				GSAA_Apply( skill );
			}
		}
		else if ( GSAA_IsApplied( skill ) )
		{
			FactsRemove( GSAA_Fact( skill ) );
		}
	}
}

@wrapMethod(W3PlayerAbilityManager)
function IsSkillEquipped( skill : ESkill ) : bool
{
	if ( wrappedMethod( skill ) )
		return true;

	if ( gsaaBusy || !GSAA_IsAutoSkill( skill ) )
		return false;

	return GSAA_IsLearned( skill );
}

// Skills General nao vao para slot: o jogo ja as trata como ativas.
@wrapMethod(W3PlayerAbilityManager)
function EquipSkill( skill : ESkill, slotID : int ) : bool
{
	if ( GSAA_IsAutoSkill( skill ) )
		return false;

	return wrappedMethod( skill, slotID );
}

// Compra/nivel: desfaz o efeito no nivel antigo, sobe o nivel, refaz no nivel novo
// (o mesmo que o menu faz com unequip -> AddSkill -> equip).
@wrapMethod(W3PlayerAbilityManager)
function AddSkillInternal( skill : ESkill, spendPoints : bool, isTemporary : bool, optional skipTutorialMessages : bool ) : bool
{
	var ret, isAuto : bool;

	isAuto = !isTemporary && GSAA_IsAutoSkill( skill );
	if ( isAuto )
	{
		GSAA_Unapply( skill );
		gsaaBusy = true;
	}

	ret = wrappedMethod( skill, spendPoints, isTemporary, skipTutorialMessages );

	if ( isAuto )
	{
		gsaaBusy = false;
		if ( GSAA_IsLearned( skill ) )
			GSAA_Apply( skill );
	}

	return ret;
}

// Respec: remove os efeitos enquanto o nivel ainda esta registrado.
@wrapMethod(W3PlayerAbilityManager)
function ResetCharacterDev()
{
	GSAA_UnapplyAll();
	wrappedMethod();
}

@wrapMethod(W3PlayerAbilityManager)
function NGEFixSkillPoints()
{
	GSAA_UnapplyAll();
	wrappedMethod();
}

// Comando de console para quem nao consegue resetar pela pocao: gsaaReset()
// Remove os bonus General e executa o reset normal de skills (devolve os pontos).
exec function gsaaReset()
{
	var pam : W3PlayerAbilityManager;

	pam = (W3PlayerAbilityManager)GetWitcherPlayer().abilityManager;
	if ( !pam )
	{
		LogChannel( 'GSAA', "gsaaReset: ability manager indisponivel" );
		return;
	}

	pam.GSAA_UnapplyAll();
	pam.ResetCharacterDev();
	LogChannel( 'GSAA', "gsaaReset: skills resetadas" );
}

@wrapMethod(W3PlayerWitcher)
function OnSpawned( spawnData : SEntitySpawnData )
{
	wrappedMethod( spawnData );
	gsaaSyncDone = false;
	gsaaSyncTimer = 0;
}

// A sincronizacao roda alguns segundos depois do spawn, quando inventario e HUD ja estao prontos.
@wrapMethod(W3PlayerWitcher)
function OnPlayerTickTimer( deltaTime : float )
{
	var pam : W3PlayerAbilityManager;

	wrappedMethod( deltaTime );

	if ( !gsaaSyncDone )
	{
		gsaaSyncTimer += deltaTime;
		if ( gsaaSyncTimer >= 2.0 && abilityManager && abilityManager.IsInitialized() )
		{
			pam = (W3PlayerAbilityManager)abilityManager;
			if ( pam )
			{
				gsaaSyncDone = true;
				pam.GSAA_SyncAll();
			}
		}
	}
}
