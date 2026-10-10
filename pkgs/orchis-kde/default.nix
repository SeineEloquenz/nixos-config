{ stdenv
, lib
, fetchFromGitHub
, gitUpdater
}:

stdenv.mkDerivation rec {
  pname = "orchis-kde";
  version = "eb586a2f45b861996790de221599aff837629ed2";

  src = fetchFromGitHub {
    owner = "vinceliuice";
    repo = pname;
    rev = version;
    hash = "sha256-P+INJRbs7jraVOzl7rDP9nQbeLrd9m9OQwaGGywO/yw=";
  };

  postPatch = ''
    patchShebangs install.sh
    substituteInPlace install.sh \
      --replace-fail '$HOME/.local' $out \
      --replace-fail '$HOME/.config' $out/share
  '';

  installPhase = ''
    runHook preInstall
    name= ./install.sh --dest $out/share/themes
    mkdir -p $out/share/sddm/themes
    cp -a sddm/Orchis* $out/share/sddm/themes/
    runHook postInstall
  '';

  passthru.updateScript = gitUpdater { };

  meta = with lib; {
    description = "A flat Design theme for KDE Plasma desktop";
    homepage = "https://github.com/vinceliuice/Orchis-kde";
    license = licenses.gpl3Only;
    platforms = platforms.all;
  };
}
