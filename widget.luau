--!nonstrict
-- Optional bar widget to open Edzer from the top/bottom bar.

barWidget.setGlyph("sparkles")
barWidget.setText("")
barWidget.setTooltip("Edzer AI Writing Assistant")

function onClick()
	noctalia.togglePanel("edzer/edzer:panel")
end

function onRightClick()
	noctalia.openSettings()
end
