// KDE-FluentFrost — Plasma 6 Panel Dizilim ve Şekillendirme Betiği
// Paneli FluentFrost dizilimine ve geometrisine geçirir; kullanıcının mevcut
// görev yöneticisi sabitlenmiş uygulamalarını (launchers) ve araç verilerini korur.

var savedLaunchers = null;
var existingPanels = panels();

// 1. Mevcut panellerden kullanıcının araç içi verilerini (sabitlenmiş uygulamalar vb.) kurtar
for (var i = 0; i < existingPanels.length; i++) {
    var oldWidgets = existingPanels[i].widgets();
    for (var j = 0; j < oldWidgets.length; j++) {
        var w = oldWidgets[j];
        if (w.type === "org.kde.plasma.icontasks" || w.type === "org.kde.plasma.taskmanager") {
            w.currentConfigGroup = ["General"];
            var l = w.readConfig("launchers", "");
            if (l && l.length > 0 && savedLaunchers === null) {
                savedLaunchers = l;
            }
        }
    }
}

// 2. Eski panelleri temizle
for (var i = 0; i < existingPanels.length; i++) {
    existingPanels[i].remove();
}

// 3. Yeni FluentFrost alt yüzer panelini oluştur
var panel = new Panel();
panel.location = "bottom";
panel.height = 52;
panel.floating = true;
panel.alignment = "center";
panel.lengthMode = "fit";
panel.hiding = "dodgewindows";

// 4. FluentFrost panel araç dizilimini sırasıyla uygula
panel.addWidget("org.kde.plasma.kickoff");

try {
    panel.addWidget("zayron.simple.separator");
} catch (e) {}

panel.addWidget("org.kde.plasma.panelspacer");

var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
if (savedLaunchers !== null) {
    tasks.writeConfig("launchers", savedLaunchers);
} else {
    tasks.writeConfig("launchers", []);
}

panel.addWidget("org.kde.plasma.panelspacer");
panel.addWidget("org.kde.plasma.systemtray");
panel.addWidget("org.kde.plasma.digitalclock");

try {
    var pc = panel.addWidget("luisbocanegra.panel.colorizer");
    pc.currentConfigGroup = ["General"];
    pc.writeConfig("hideWidget", true);
    pc.writeConfig("islandsEnabled", true);
    pc.writeConfig("islandSeparatorWidget", "zayron.simple.separator");
    pc.writeConfig("lastPreset", __PRESET_DIR_JSON__);
    pc.writeConfig("globalSettings", __GLOBAL_SETTINGS_JSON__);
    pc.writeConfig("configurationOverrides", __OVERRIDES_JSON__);
} catch (e) {}

try {
    panel.addWidget("org.sirius.kontrolistasyonu");
} catch (e) {}
