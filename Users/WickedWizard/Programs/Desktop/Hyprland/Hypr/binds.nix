{
  pkgs,
  lib,
  osConfig ? { },
  ...
}:
let
  hyprlandPkg = osConfig.programs.hyprland.package or pkgs.hyprland;

  displayMode = pkgs.writeShellApplication {
    name = "display-mode";
    runtimeInputs = [
      hyprlandPkg
      pkgs.jq
      pkgs.libnotify
      pkgs.wofi
    ];
    text = ''
      monitors_json="$(hyprctl monitors all -j)"

      # Prefer eDP-1 if active, otherwise match any active internal laptop panel
      internal="$(jq -r '
        [.[] | select(.disabled == false and (.name | test("^(eDP|LVDS|DSI)-")))]
        | (map(select(.name == "eDP-1")) + .)
        | .[0].name // empty
      ' <<<"$monitors_json")"

      if [ -z "$internal" ]; then
        notify-send -u critical "Display Mode" "No active internal laptop display found"
        exit 1
      fi

      # Collect all connected external monitors (including disabled ones)
      mapfile -t externals < <(jq -r --arg internal "$internal" '
        .[] | select(.name != $internal)
        | (if .width > 0 then "\(.width)x\(.height)" else (.availableModes[0] // "unknown") end) as $res
        | (if .disabled then "off" elif (.mirrorOf != "none" and .mirrorOf != "") then "mirror" else "extended" end) as $state
        | "\(.name)\t\(.description) (\($res), \($state))"
      ' <<<"$monitors_json")

      if [ "''${#externals[@]}" -eq 0 ]; then
        notify-send -u low "Display Mode" "No external display connected"
        exit 0
      fi

      # Step 1: Choose Mirror, Extend, or Disable
      action="$(printf 'Mirror\nExtend\nDisable\n' | wofi --dmenu --prompt "Display mode ($internal)" || true)"
      [ -n "$action" ] || exit 0

      # Step 2: Choose target external display
      menu_entries=""
      for entry in "''${externals[@]}"; do
        name="''${entry%%$'\t'*}"
        desc="''${entry#*$'\t'}"
        menu_entries+="''${name} — ''${desc}"$'\n'
      done
      if [ "''${#externals[@]}" -gt 1 ]; then
        menu_entries+="All external displays"$'\n'
      fi

      choice="$(printf '%s' "$menu_entries" | wofi --dmenu --prompt "$action display" || true)"
      [ -n "$choice" ] || exit 0

      apply_mode() {
        local out="$1"
        case "$action" in
          Mirror)
            hyprctl eval "hl.monitor({ output = \"$out\", disabled = false, mode = \"preferred\", position = \"auto\", scale = \"auto\", mirror = \"$internal\" })" >/dev/null
            ;;
          Extend)
            hyprctl eval "hl.monitor({ output = \"$out\", disabled = false, mode = \"preferred\", position = \"auto\", scale = \"auto\" })" >/dev/null
            ;;
          Disable)
            hyprctl eval "hl.monitor({ output = \"$out\", disabled = true })" >/dev/null
            ;;
        esac
      }

      if [ "$choice" = "All external displays" ]; then
        for entry in "''${externals[@]}"; do
          name="''${entry%%$'\t'*}"
          apply_mode "$name"
        done
        notify-send "Display Mode" "$action applied to all external displays"
      else
        target="''${choice%% — *}"
        apply_mode "$target"
        notify-send "Display Mode" "$action applied: $target"
      fi
    '';
  };

  num = [
    1
    2
    3
    4
    5
    6
    7
    8
    9
  ];

  mkBind = key: dsp: {
    _args = [
      key
      (lib.generators.mkLuaInline dsp)
    ];
  };

  mkBindOpt = key: dsp: opts: {
    _args = [
      key
      (lib.generators.mkLuaInline dsp)
      opts
    ];
  };
in
{
  wayland.windowManager.hyprland.settings.bind = [
    # Focus Shift
    (mkBind "SUPER + k" ''hl.dsp.focus({ direction = "up" })'')
    (mkBind "SUPER + j" ''hl.dsp.focus({ direction = "down" })'')
    (mkBind "SUPER + l" ''hl.dsp.focus({ direction = "right" })'')
    (mkBind "SUPER + h" ''hl.dsp.focus({ direction = "left" })'')

    # Window Focus Shifting
    (mkBind "ALT + Tab" ''
      function()
        hl.dispatch(hl.dsp.window.cycle_next())
        hl.dispatch(hl.dsp.window.bring_to_top())
      end
    '')

    # Workspace shifting, more added to end of list.
    (mkBind "SUPER + mouse_down" ''hl.dsp.focus({ workspace = "e-1" })'')
    (mkBind "SUPER + mouse_up" ''hl.dsp.focus({ workspace = "e+1" })'')
    (mkBind "CTRL + ALT + left" ''hl.dsp.focus({ workspace = "e-1" })'')
    (mkBind "CTRL + ALT + right" ''hl.dsp.focus({ workspace = "e+1" })'')

    # Window to workspace shifting, more at end of list.
    (mkBind "CTRL + SUPER + right" ''hl.dsp.window.move({ workspace = "+1" })'')
    (mkBind "CTRL + SUPER + left" ''hl.dsp.window.move({ workspace = "-1" })'')

    # Move to next empty workspace
    (mkBind "CTRL + ALT + E" ''hl.dsp.focus({ workspace = "empty" })'')
    (mkBind "SUPER + CTRL + E" ''hl.dsp.window.move({ workspace = "empty" })'')

    # Misc
    (mkBind "CTRL + SHIFT + Q" "hl.dsp.window.close()")
    (mkBind "ALT + F" ''hl.dsp.window.float({ action = "toggle" })'')
    (mkBind "SUPER + F" "hl.dsp.window.fullscreen()")
    (mkBind "SUPER + O" "hl.dsp.window.fullscreen_state({ internal = -1, client = 2 })")
    (mkBind "SUPER + P" "hl.dsp.window.pseudo()")
    (mkBind "SUPER + SHIFT + P" ''hl.dsp.layout("togglesplit")'')
    (mkBind "SUPER + CTRL + P" "hl.dsp.window.pin()")
    (mkBind "SUPER + M" ''hl.dsp.window.fullscreen({ mode = "maximized" })'')
    (mkBind "SUPER + space" ''hl.dsp.window.float({ action = "toggle" })'')

    # Resize active window
    (mkBindOpt "SUPER + CTRL + k" "hl.dsp.window.resize({ x = 0, y = -20, relative = true })" {
      repeating = true;
    })
    (mkBindOpt "SUPER + CTRL + j" "hl.dsp.window.resize({ x = 0, y = 20, relative = true })" {
      repeating = true;
    })
    (mkBindOpt "SUPER + CTRL + l" "hl.dsp.window.resize({ x = 20, y = 0, relative = true })" {
      repeating = true;
    })
    (mkBindOpt "SUPER + CTRL + h" "hl.dsp.window.resize({ x = -20, y = 0, relative = true })" {
      repeating = true;
    })

    # Move Windows
    (mkBindOpt "SUPER + SHIFT + h" ''hl.dsp.window.move({ direction = "left" })'' {
      repeating = true;
    })
    (mkBindOpt "SUPER + SHIFT + l" ''hl.dsp.window.move({ direction = "right" })'' {
      repeating = true;
    })
    (mkBindOpt "SUPER + SHIFT + k" ''hl.dsp.window.move({ direction = "up" })'' {
      repeating = true;
    })
    (mkBindOpt "SUPER + SHIFT + j" ''hl.dsp.window.move({ direction = "down" })'' {
      repeating = true;
    })

    # Window move and resize
    (mkBindOpt "SUPER + mouse:272" "hl.dsp.window.drag()" {
      mouse = true;
    })
    (mkBindOpt "SUPER + mouse:273" "hl.dsp.window.resize()" {
      mouse = true;
    })

    # Audio
    (mkBindOpt "XF86AudioPrev" ''hl.dsp.exec_cmd("playerctl --player playerctld previous")'' {
      locked = true;
    })
    (mkBindOpt "XF86AudioNext" ''hl.dsp.exec_cmd("playerctl --player playerctld next")'' {
      locked = true;
    })
    (mkBindOpt "XF86AudioPlay" ''hl.dsp.exec_cmd("playerctl --player playerctld play-pause")'' {
      locked = true;
    })

    # Display Mirror / Extend / Disable Menu
    (mkBind "XF86Display" ''hl.dsp.exec_cmd("${lib.getExe displayMode}")'')
  ]
  ++ (map (i: mkBind "SUPER + ${toString i}" "hl.dsp.focus({ workspace = ${toString i} })") num)
  ++ (map (
    i: mkBind "CTRL + SUPER + ${toString i}" ''hl.dsp.window.move({ workspace = "${toString i}" })''
  ) num);
}
