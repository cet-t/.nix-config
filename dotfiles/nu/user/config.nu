export-env {
  $env.config.show_banner = false

  let indicator = if (is-admin) { "# " } else { "$ " };
  $env.PROMPT_INDICATOR = $indicator;
  $env.PROMPT_INDICATOR_VI_INSERT = $"(ansi white)>(ansi reset) "
  $env.PROMPT_INDICATOR_VI_NORMAL = $indicator;
  $env.PROMPT_COMMAND = {||
    let host = (sys host).hostname;
    let user = ($env.USER? | default (whoami | str trim));
    let home = $nu.home-dir;
    let dir = if ($env.PWD | str starts-with $home) {
      $env.PWD | str replace $home "~"
    } else {
      $env.PWD
    };
    
    # [nix_os] cet@cetnix ~>
    let name = (sys host).name | str snake-case
    $"(ansi reset)[(ansi grey)($name)(ansi reset)] (ansi cyan)($user)(ansi reset)@(ansi darkcyan)($host)(ansi reset) (ansi cyan)($dir)(ansi reset)"
  }

  $env.PROMPT_COMMAND_RIGHT = {||
    date now | format date "%Y-%m-%d %H:%M:%S"
  }

  $env.config.datetime_format = {
    normal: "%Y-%m-%d %H:%M:%S"
    table: "%Y-%m-%d %H:%M:%S"
  }

  $env.config.buffer_editor = "nvim"

  $env.config.table.mode = 'psql'
  $env.config.color_config.datetime = {
    |dt| if $dt > ((date now) - 30day) {
      'gray'
    } else {
      'dark_gray'
    }
  }

  $env.config.color_config.filesize = { 
    |x| if $x == 0b { 
       'dark_gray' 
    } else if $x > 1gb {
      '#ff7e53' 
    } else if $x > 1mb {
      '#ffd83b' 
    } else if $x > 1kb {
      '#badf8f' 
    } else if $x > 0b {
      'dark_gray'
    } else {
      '#ff40ff' # material error
    }
  }

  $env.config.edit_mode = "vi"
  $env.config.cursor_shape = {
    vi_normal: "blink_block"
    vi_insert: "block"
  }

  $env.config.history = {
    file_format: sqlite
    max_size: 1_000
    sync_on_enter: true
    isolation: true
  }

  $env.config.completions = {
    algorithm: fuzzy
  }
}

