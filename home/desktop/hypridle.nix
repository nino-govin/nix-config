{
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'; brightnessctl -r";
        ignore_dbus_inhibit = false;
        lock_cmd = "qs ipc call lockscreen lock";
        before_sleep_cmd = "loginctl lock-session";
      };

      listener = [
        {
          timeout = 110;
          on-timeout = "qs ipc call idle warn 10";
          on-resume = "qs ipc call idle cancel";
        }
        {
          timeout = 120;
          on-timeout = "brightnessctl -s set 0";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 130;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"disable\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'";
        }
        {
          timeout = 180;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 600;
          on-timeout = "systemctl suspend";
        }
      ];
    };
  };
}
