{ lib, config, ... }:
let

  # Params to set the kernel to text mode
  textKernelParams = [ "vga=normal" "nomodeset" ];

in
{

  # Alternative boot configuration without the graphical environment
  specialisation = lib.mkIf
    (config.mine.graphics.enable || !config.mine.kernel.text) {
      text.configuration = {
        mine.graphics.enable = lib.mkForce false;
        mine.kernel.text = lib.mkForce true;
        # Naming
        boot.loader.grub.configurationName = "Text";
      };
    };

  # Main boot configuration
  boot = {

    # Disable kernel messages at boot
    consoleLogLevel = 0;

    # Set the kernel package to hardened
    # kernelPackages = pkgs.linuxKernel.packages.linux_hardened;

    # Kernel parameters, including text mode on non-graphical systems
    kernelParams = config.mine.kernel.params
      ++ lib.optionals
        (!config.mine.graphics.enable && config.mine.kernel.text)
        textKernelParams;

  };

}
