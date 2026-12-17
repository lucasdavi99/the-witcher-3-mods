/***********************************************************************/
/** modStashFromGlossary - adds a "Stash" tab to the Glossary hub that
/** opens the player stash from anywhere, no need to walk to the chest.
/**
/** The glossary hub builds its tabs in DefineMenuStructure. We append a
/** fake tab 'ModStashMenu' and intercept it in OnRequestMenu: the menu is
/** closed, then a short timer on the player sets the vanilla "stashMode"
/** fact and opens InventoryMenu exactly like W3Stash.OnInteraction does.
/** (The fact has to be added after the close, because CommonMenu removes
/** it in OnClosingMenu.)
/***********************************************************************/

@wrapMethod(CR4GlossaryMainMenu) function DefineMenuStructure() : void
{
	wrappedMethod();
	DefineMenuItem( 'ModStashMenu', "panel_title_stash" );
}

// "<label>_desc" has no localization key for our tab; leave the tooltip empty.
@wrapMethod(CR4GlossaryMainMenu) function GetGFxMenuItem( MenuItemData : SMenuTab, out GFxObjectData : CScriptedFlashObject ) : void
{
	wrappedMethod( MenuItemData, GFxObjectData );
	if ( MenuItemData.MenuName == 'ModStashMenu' )
	{
		GFxObjectData.SetMemberFlashString( "tabDesc", "" );
	}
}

@wrapMethod(CR4GlossaryMainMenu) function OnRequestMenu( MenuName : name, MenuState : string )
{
	var commonMenu : CR4CommonMenu;

	if ( MenuName != 'ModStashMenu' )
	{
		return wrappedMethod( MenuName, MenuState );
	}

	// Same restrictions as vanilla: no chest while fighting or as Ciri.
	if ( thePlayer.IsInCombat() || thePlayer.IsCiri() || !thePlayer.IsActionAllowed( EIAB_OpenInventory ) )
	{
		theGame.GetGuiManager().ShowNotification( GetLocStringByKeyExt( "panel_hud_message_actionnotallowed" ) );
		theSound.SoundEvent( "gui_global_denied" );
		return false;
	}

	thePlayer.ModStash_Schedule();

	// Close the whole hub (glossary + CommonMenu).
	commonMenu = (CR4CommonMenu)m_parentMenu;
	if ( commonMenu )
	{
		commonMenu.OnCloseMenu();
	}
	else
	{
		OnCloseMenu();
	}
	return true;
}

@addMethod(CR4Player) function ModStash_Schedule()
{
	AddTimer( 'ModStash_Open', 0.4, false );
}

// No saved fields are added to the player: everything is timer based.
@addMethod(CR4Player) timer function ModStash_Open( dt : float, id : int )
{
	// Hub still fading out: give it one more second, then open anyway.
	if ( theGame.GetGuiManager().IsAnyMenu() )
	{
		AddTimer( 'ModStash_OpenLate', 1.0, false );
		return;
	}
	ModStash_DoOpen();
}

@addMethod(CR4Player) timer function ModStash_OpenLate( dt : float, id : int )
{
	ModStash_DoOpen();
}

@addMethod(CR4Player) function ModStash_DoOpen()
{
	// CommonMenu only enters stash mode when the fact sums to exactly 1.
	theGame.GameplayFactsRemove( "stashMode" );
	theGame.GameplayFactsAdd( "stashMode", 1 );
	theGame.RequestMenuWithBackground( 'InventoryMenu', 'CommonMenu' );
}
