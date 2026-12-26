{
  inputs,
  pkgs,
  ...
}:

{

  imports = [
    # Include the results of the hardware scan.
    ../base
    ./hardware-configuration.nix
  ];

  boot = {
    initrd.kernelModules = [ "amdgpu" ];
    kernelPackages = pkgs.linuxPackages_latest;
  };

  services.xserver.videoDrivers = [ "amdgpu" ];

  environment.systemPackages = [
    pkgs.openrgb
    pkgs.ethtool
  ];

  services.hardware.openrgb = {
    enable = true;
    package = pkgs.openrgb-with-all-plugins;
  };

  hardware.bluetooth = {
    settings.General = {
      Privacy = "device";
      JustWorksRepairing = "always";
      Class = "0x000100";
      FastConnectable = true;
    };
  };

  hardware.graphics.enable32Bit = true;

  networking = {
    hostName = "wedge";
    interfaces.enp10s0 = {
      wakeOnLan.enable = true;
    };
    networkmanager.settings.connection."ethernet.wake-on-lan" = "magic";
  };

  # Ensure PCI/ACPI wakeup stays enabled on the RTL8126 Ethernet NIC for future WoL use.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="net", KERNEL=="enp10s0", ATTR{device/power/wakeup}="enabled"
  '';

  # Scheduled daily wake from suspend via motherboard RTC (system timezone is
  # America/New_York; 10:00 ET = 08:00 MT in Colorado). Once awake, hold a sleep
  # inhibitor for 15h (until 01:00 ET / 23:00 MT) so Noctalia's 30m idle timer
  # doesn't put wedge right back to sleep with no local Wayland input.
  systemd.timers.scheduled-wake = {
    description = "Wake wedge on a daily schedule via RTC";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 10:00:00";
      WakeSystem = true;
      Persistent = false;
    };
  };

  systemd.services.scheduled-wake = {
    description = "Keep wedge awake during the scheduled remote work window";
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=sleep:idle --who=scheduled-wake --why='Scheduled remote work window' ${pkgs.coreutils}/bin/sleep 54000";
    };
  };

  users.users.mark = {
    isNormalUser = true;
    linger = true;
    extraGroups = [ "wheel" ];
    packages = with pkgs; [
      tree
    ];
    shell = pkgs.zsh;
  };

  users.users.sofia = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    packages = with pkgs; [
      tree
    ];
    shell = pkgs.zsh;
  };

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
  };

  system.stateVersion = "25.11";
}
