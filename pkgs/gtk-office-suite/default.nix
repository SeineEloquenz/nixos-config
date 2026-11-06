{ lib
, rustPlatform
, fetchFromGitHub
, pkg-config
, glib
, wrapGAppsHook4
, cairo
, gsettings-desktop-schemas
, gtk4
, libadwaita
, pango
, hunspellDicts
}:

rustPlatform.buildRustPackage {
  pname = "gtk-office-suite";
  version = "0-unstable-2026-11-06";

  src = fetchFromGitHub {
    owner = "tuna-os";
    repo = "gtk-office-suite";
    rev = "4d58441e1ab109f606fee6252f55dc7deada7e8d";
    hash = "sha256-VziDVC+kqCv4EJPTjtMewM+N5wziL2/pnD9OoV4p+t8=";
  };

  cargoHash = "sha256-Bll+KJRGWxZ/YXY9YKrxV/SxVVRy7KzmKZ/5cJaRx58=";

  postPatch = ''
    substituteInPlace letters/src/spell.rs \
      --replace-fail '"/app/share/hunspell/en_US"' '"${hunspellDicts.en_US}/share/hunspell/en_US"'
  '';

  nativeBuildInputs = [
    glib
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    cairo
    glib
    gsettings-desktop-schemas
    gtk4
    libadwaita
    pango
  ];

  cargoBuildFlags = [ "-p" "letters" "-p" "tables" "-p" "decks" ];

  doCheck = false;

  postInstall = ''
    install -Dm644 flatpak/org.tunaos.*.gschema.xml -t $out/share/glib-2.0/schemas
    glib-compile-schemas $out/share/glib-2.0/schemas
    install -Dm644 flatpak/org.tunaos.*.desktop -t $out/share/applications
    install -Dm644 flatpak/org.tunaos.*.metainfo.xml -t $out/share/metainfo
    install -Dm644 flatpak/icons/org.tunaos.*.svg -t $out/share/icons/hicolor/scalable/apps
  '';

  meta = with lib; {
    description = "GNOME office suite with Letters, Tables and Decks";
    homepage = "https://github.com/tuna-os/gtk-office-suite";
    license = licenses.gpl3Plus;
    platforms = platforms.linux;
    mainProgram = "letters";
  };
}
