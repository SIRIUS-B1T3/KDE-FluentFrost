// KDE-FluentFrost — Portable KDE Plasma 6 Panel Layout Template
// Sabit kullanıcı yolları, monitör UUID'leri ve kişisel görev yöneticisi kısayolları içermez.

var panel = new Panel();
panel.location = "bottom";
panel.height = 52;
panel.floating = true;
panel.alignment = "center";
panel.lengthMode = "fit";
panel.hiding = "dodgewindows";

panel.addWidget("org.kde.plasma.kickoff");

try { panel.addWidget("zayron.simple.separator"); } catch (e) {}

panel.addWidget("org.kde.plasma.panelspacer");

var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", []);

panel.addWidget("org.kde.plasma.panelspacer");
panel.addWidget("org.kde.plasma.systemtray");
panel.addWidget("org.kde.plasma.digitalclock");

try { panel.addWidget("luisbocanegra.panel.colorizer"); } catch (e) {}
try { panel.addWidget("org.sirius.kontrolistasyonu"); } catch (e) {}
