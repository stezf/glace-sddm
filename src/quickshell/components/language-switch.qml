import QtQuick

Item {
	id: keyLangBtn

	property string language: "es"
	property string label: language === "es" ? "ESP" : "ENG"
	property int textPixelSize: 20
	property color textColor: "#efefef"
	property bool busy: false

	/// issued when the user changes the keyboard language.
	///   consumers (e.g. Main.qml) can use it to apply the layout
	///     via SDDM/XKB or to persist the chosen preference.
	signal keyboardLanguageChanged(string language)

	implicitWidth: 54
	implicitHeight: 30

	FontLoader {
		id: googleSansFlex
		// GoogleSansFlex defaults to Thin/Regular; use the static bold face for this label.
		source: Qt.resolvedUrl("../../fonts/compact/GoogleSansFlex24pt-M.ttf")
	}

	function toggleLanguage() {
		if (busy)
			return;

		var nextLanguage = language === "es" ? "en" : "es";
		language = nextLanguage;
		label = language === "es" ? "ESP" : "ENG";
		labelFade.restart();
		keyboardLanguageChanged(nextLanguage);
	}

	Text {
		id: languageLabel
		anchors.fill: parent
		text: keyLangBtn.label
		color: keyLangBtn.textColor
		font.family: googleSansFlex.name
		font.pixelSize: keyLangBtn.textPixelSize
		font.weight: Font.Bold
		horizontalAlignment: Text.AlignHCenter
		verticalAlignment: Text.AlignVCenter
		renderType: Text.NativeRendering
		opacity: 0.77

		Behavior on scale {
			NumberAnimation {
				duration: 100
				easing.type: Easing.OutCubic
			}
		}
	}

	SequentialAnimation {
		id: labelFade

		NumberAnimation {
			target: languageLabel
			property: "opacity"
			to: 0
			duration: 10
			easing.type: Easing.InCubic
		}

		NumberAnimation {
			target: languageLabel
			property: "opacity"
			to: 1
			duration: 10
			easing.type: Easing.OutCubic
		}
	}

	MouseArea {
		anchors.fill: parent
		hoverEnabled: true

		onPressed: languageLabel.scale = 0.9
		onReleased: languageLabel.scale = 1
		onCanceled: languageLabel.scale = 1
		onClicked: keyLangBtn.toggleLanguage()
	}

}
