final: prev: {
  sublime-music = prev.sublime-music.overrideAttrs (old: {
    version = "0.12.0";
    src = prev.fetchFromGitHub {
      owner = "sublime-music";
      repo = "sublime-music";
      rev = "bad2b56d50b5960119d5632721ad2fdf9250bf89";
      sha256 = "1z5l5a1bn1pb0qxi2sn4jd1dx4s1q75j3kwfpxwx8lmrnsrw3ydi";
    };
    propagatedBuildInputs = with prev.python3Packages; prev.sublime-music.propagatedBuildInputs ++ [ flit-core thefuzz ];
    installCheckPhase = "";
  });
}
