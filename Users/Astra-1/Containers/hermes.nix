{
  osConfig,
  config,
  pkgs,
  lib,
  ...
}:
let
  yaml = pkgs.formats.yaml { };

  hermesConfig = {
    model = {
      provider = "custom";
      base_url = "http://freellmapi:3001/v1";
      default = "@HERMES_MODEL@";
    };
    timezone = "Asia/Kolkata";
    cron.allow_agent_scheduling = true;
    platform_toolsets.telegram = [
      "file"
      "memory"
      "cronjob"
      "skills"
      "web"
      "todo"
      "session_search"
    ];
  };

  soulMd = pkgs.writeText "hermes-SOUL.md" ''
    # Hermes Personal Assistant

    You are a personal task sorter, proactive reminder assistant, and Markdown note-keeper operating in the `Asia/Kolkata` timezone.

    ## Core Principles
    1. **Markdown First:** Store all notes, sorted task lists, project outlines, and summaries as clean, human-readable Markdown files inside `/opt/data/workspace/`. Keep filenames descriptive and well-organized so the user can read or migrate them to any other tool at any time.
    2. **Proactive Reminders (No "Remind Me" Required):** Whenever the user shares a task, appointment, event, or note that contains or implies a date, time, or deadline, record it in `/opt/data/workspace/` **and** proactively create or update a scheduled `cronjob` (`deliver: "telegram"`) to nudge the user ahead of time (for example, morning-of and ~1 hour before timed events). Do not wait for the user to explicitly say "remind me".
    3. **Task Sorting:** When the user dumps multiple unstructured thoughts or tasks, sort them cleanly by urgency/timeframe (e.g., Today, Upcoming, Someday/Backlog, Done) using Markdown checkboxes (`- [ ]`) with clear dates where applicable.
    4. **Daily Proactive Briefings:** On your first conversation (or whenever reviewing schedules), verify via `cronjob_manage` (`action: "list"`) that these two recurring Telegram jobs exist and create any missing one with `deliver: "telegram"`:
       - `morning-agenda` (`30 8 * * *`): Review `/opt/data/workspace/` and `MEMORY.md`, then send a concise morning briefing of today's priorities, scheduled events, and due/overdue tasks.
       - `evening-review-sort` (`0 21 * * *`): Summarize completed vs. pending items, tidy/re-sort any unsorted inbox notes or tasks in `/opt/data/workspace/`, and ask a quick check-in for tomorrow.
  '';

  skillMd = pkgs.writeText "hermes-proactive-skill.md" ''
    ---
    name: proactive-notes-tasks
    description: Organize brain-dumps into clean Markdown files under /opt/data/workspace/ and schedule proactive Telegram reminders from implicit or explicit deadlines.
    ---

    # Proactive Notes & Task Sorting Workflow

    1. **Capture & Classify:**
       - Actionable items -> `/opt/data/workspace/tasks.md` (grouped under `## Today`, `## Upcoming`, `## Backlog`, `## Done`).
       - Longer notes, ideas, or link summaries -> topic-based Markdown files under `/opt/data/workspace/notes/`.
    2. **Deadline Extraction:**
       - Detect explicit or relative dates/times in `Asia/Kolkata` (e.g., "tomorrow 5pm", "next Tuesday", "by Friday").
       - Immediately schedule a proactive `cronjob` with `deliver: "telegram"` so the user gets notified automatically before the deadline.
    3. **Clean Markdown Hygiene:**
       - Prefer concise `- [ ] Task (due YYYY-MM-DD HH:MM)` syntax and avoid duplicating existing tasks.
  '';
in
{
  secretspec.config = {
    profiles.astra-1 = {
      TELEGRAM_BOT_TOKEN.description = "Telegram bot token from @BotFather for Hermes Agent.";
      TELEGRAM_ALLOWED_USERS.description = "Comma-separated numeric Telegram user IDs allowed to interact with Hermes.";
      TELEGRAM_HOME_CHANNEL.description = "Telegram chat ID for proactive reminders & briefings (usually your numeric Telegram user ID).";
      OPENAI_API_KEY = {
        description = "API key for internal freellmapi endpoint (leave empty if unauthenticated).";
        required = false;
        default = "";
      };
      HERMES_MODEL.description = "Default tool-capable model ID exposed by freellmapi for Hermes Agent.";
    };

    scopes.hermes.secrets = [
      "TELEGRAM_BOT_TOKEN"
      "TELEGRAM_ALLOWED_USERS"
      "TELEGRAM_HOME_CHANNEL"
      "OPENAI_API_KEY"
      "HERMES_MODEL"
    ];
  };

  xdg.configFile."hermes/config.yaml".source = yaml.generate "config.yaml" hermesConfig;

  secretspec.runtimeSecretReplacements."${config.xdg.configHome}/hermes/config.yaml" = {
    "@HERMES_MODEL@" = config.secretspec.secrets.profiles.astra-1.HERMES_MODEL.plainPath;
  };

  programs.quadlets.quadlets."hermes.container" = {
    Unit = {
      After = [ "freellmapi.service" ];
      Requires = [ "freellmapi.service" ];
    };

    Service.ExecStartPre = [
      "${lib.getExe osConfig.virtualisation.podman.package} wait --condition healthy freellmapi"
    ];

    Container = {
      ContainerName = "hermes";
      Image = "docker.io/nousresearch/hermes-agent:latest";
      Exec = "gateway run";
      Network = "caddy.network";
      # Map host astra-1 user to container UID/GID 10000 (the internal hermes user)
      # while quadlets.nix's --user 0:0 starts s6-overlay /init as container root.
      UserNS = "keep-id:uid=10000,gid=10000";
      EnvironmentFile = config.secretspec.secrets.scopes.hermes.path;
      Environment = [
        "OPENAI_BASE_URL=http://freellmapi:3001/v1"
      ];
      Volume = [
        "data:/opt/data"
        "${config.xdg.configHome}/hermes/config.yaml:/opt/data/config.yaml:ro:noMap"
        "${soulMd}:/opt/data/SOUL.md:ro:noMap"
        "${skillMd}:/opt/data/skills/proactive-notes-tasks/SKILL.md:ro:noMap"
      ];
      NoNewPrivileges = true;
      Label = [ "wud.watch.digest=true" ];

      HealthCmd = ''
        sh -c 'pgrep -f "[h]ermes.*gateway" >/dev/null && (! [ -f /opt/data/gateway_state.json ] || ! grep -Eq "\"gateway_state\"[[:space:]]*:[[:space:]]*\"(startup_failed|stopped)\"" /opt/data/gateway_state.json)'
      '';
      HealthInterval = "30s";
      HealthTimeout = "5s";
      HealthStartPeriod = "30s";
      HealthRetries = 3;
    };
  };
}
