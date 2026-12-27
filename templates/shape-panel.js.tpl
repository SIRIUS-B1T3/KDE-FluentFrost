// KDE-FluentFrost — Mevcut Paneli Şekillendirme Betiği (Plasma 6)
// Panel araçlarının (widget) konumunu ve kişisel ayarlarını DEĞİŞTİRMEZ;
// yalnızca panelin kendi geometrisini/görünümünü ve Panel Colorizer preset'ini uygular.

var existingPanels = panels();
if (existingPanels.length === 0) {
    var created = new Panel();
    existingPanels = [created];
}

for (var i = 0; i < existingPanels.length; i++) {
    var p = existingPanels[i];
    p.location = "bottom";
    p.height = 52;
    p.floating = true;
    p.alignment = "center";
    p.lengthMode = "fit";
    p.hiding = "dodgewindows";

    var hasColorizer = false;
    var widgets = p.widgets();
    for (var j = 0; j < widgets.length; j++) {
        if (widgets[j].type === "luisbocanegra.panel.colorizer") {
            hasColorizer = true;
            widgets[j].currentConfigGroup = ["General"];
            widgets[j].writeConfig("lastPreset", "__PRESET_DIR__");
            widgets[j].writeConfig("isEnabled", true);
        }
    }

    if (!hasColorizer) {
        try {
            var pc = p.addWidget("luisbocanegra.panel.colorizer");
            pc.currentConfigGroup = ["General"];
            pc.writeConfig("lastPreset", "__PRESET_DIR__");
            pc.writeConfig("isEnabled", true);
        } catch (e) {}
    }
}
