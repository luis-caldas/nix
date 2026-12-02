{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  autoPatchelfHook,
  udev,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "elrs-joystick-control";
  version = "0.2.1";

  src = fetchurl {
    url = "https://github.com/kaack/elrs-joystick-control/releases/download/v${finalAttrs.version}/elrs-joystick-control-v${finalAttrs.version}-linux-amd64.zip";
    hash = "sha256-cF5HWSnT/nv3oL02jMvog/ltZyeVxNIGZ2+ryW8UptY=";
  };

  nativeBuildInputs = [
    unzip
    autoPatchelfHook
  ];

  # The bundled SDL loads libudev at runtime for joystick discovery.
  runtimeDependencies = [ (lib.getLib udev) ];

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 elrs-joystick-control -t "$out/bin"
    install -Dm644 LICENSE* -t "$out/share/licenses/elrs-joystick-control"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/elrs-joystick-control" -help
    runHook postInstallCheck
  '';

  meta = {
    description = "Control an ExpressLRS transmitter using USB joysticks";
    homepage = "https://github.com/kaack/elrs-joystick-control";
    license = lib.licenses.gpl3Plus;
    mainProgram = "elrs-joystick-control";
    platforms = [ "x86_64-linux" ];
  };
})
