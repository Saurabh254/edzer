--!nonstrict
-- Control Center quick shortcut tile for Edzer.

shortcut.setLabel("Edzer AI")
shortcut.setIcon("sparkles")
shortcut.setActive(false)
shortcut.setEnabled(true)

function onClick()
	noctalia.togglePanel("edzer/edzer:panel")
end

function onRightClick()
	noctalia.openSettings()
end
