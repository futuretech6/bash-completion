# shellcheck shell=bash
# Bash completion for Antigravity CLI (agy).

_agy_complete_words() {
  local prefix="$1" value="$2" words="$3"
  local item
  COMPREPLY=()
  while IFS= read -r item; do
    COMPREPLY+=("${prefix}${item}")
  done < <(compgen -W "$words" -- "$value")
}

_agy_complete_files() {
  local prefix="$1" value="$2"
  local item
  COMPREPLY=()
  while IFS= read -r item; do
    COMPREPLY+=("${prefix}${item}")
  done < <(compgen -f -- "$value")
  if [[ -z "$prefix" ]]; then
    compopt -o filenames 2>/dev/null || true
  fi
}

_agy_complete_dirs() {
  local prefix="$1" value="$2"
  local item
  COMPREPLY=()
  while IFS= read -r item; do
    COMPREPLY+=("${prefix}${item}")
  done < <(compgen -d -- "$value")
  if [[ -z "$prefix" ]]; then
    compopt -o filenames 2>/dev/null || true
  fi
}

_agy_complete_conversations() {
  local prefix="$1" value="$2"
  local -a raw_ids=() raw_titles=()
  local -a ids=() titles=()
  local line id title title_col=-1

  if command -v agy >/dev/null 2>&1; then
    while IFS= read -r line; do
      if ((title_col < 0)); then
        if [[ "$line" == ID[[:space:]]*TITLE* ]]; then
          local before_title="${line%%TITLE*}"
          title_col=${#before_title}
        fi
        continue
      fi
      [[ -n "$line" ]] || continue
      id="${line%%[[:space:]]*}"
      [[ -n "$id" ]] || continue
      title=""
      if ((${#line} > title_col)); then
        title="${line:title_col}"
      fi
      raw_ids+=("$id")
      raw_titles+=("$title")
    done < <(agy conversations list --limit 0 --sort age 2>/dev/null)
  fi

  # Fallback to reading local conversation files when agy cannot run (e.g. sandboxed).
  if ((${#raw_ids[@]} == 0)); then
    local dir="$HOME/.gemini/antigravity-cli/conversations"
    local path name
    if [[ -d "$dir" ]]; then
      while IFS= read -r id; do
        [[ -n "$id" ]] || continue
        raw_ids+=("$id")
        raw_titles+=("")
      done < <(
        for path in "$dir"/*.db "$dir"/*.pb; do
          [[ -e "$path" ]] || continue
          name="${path##*/}"
          name="${name%.db}"
          printf '%s\n' "${name%.pb}"
        done | sort -u
      )
    fi
  fi

  # Reverse so newest conversations appear first (--sort age lists oldest first).
  local i val_lower="${value,,}"
  for ((i = ${#raw_ids[@]} - 1; i >= 0; i--)); do
    id="${raw_ids[i]}"
    if [[ -z "$val_lower" || "${id,,}" == "$val_lower"* ]]; then
      ids+=("$id")
      titles+=("${raw_titles[i]}")
    fi
  done

  COMPREPLY=()
  if ((${#ids[@]} == 0)); then
    return 0
  fi

  # Single match: insert only the clean ID.
  if ((${#ids[@]} == 1)); then
    COMPREPLY=("${prefix}${ids[0]}")
    return 0
  fi

  # Multiple matches: display "id  (title)" (like claude.sh), preserving newest-first order.
  compopt -o nosort 2>/dev/null || true
  for i in "${!ids[@]}"; do
    title="${titles[i]}"
    if [[ -z "$title" ]]; then
      COMPREPLY+=("${prefix}${ids[i]}")
    elif [[ "$title" == \(*\) ]]; then
      COMPREPLY+=("${prefix}${ids[i]}  ${title}")
    else
      COMPREPLY+=("${prefix}${ids[i]}  (${title})")
    fi
  done
}

_agy_list_mcp_servers() {
  local cfg="$HOME/.gemini/config/mcp_config.json"
  [[ -r "$cfg" ]] || return 0
  command -v jq >/dev/null 2>&1 || return 0
  jq -r '.mcpServers // {} | keys[]' "$cfg" 2>/dev/null
}

_agy_complete_mcp_servers() {
  local prefix="$1" value="$2"
  local servers
  servers=$(_agy_list_mcp_servers)
  [[ -n "$servers" ]] || {
    COMPREPLY=()
    return 0
  }
  _agy_complete_words "$prefix" "$value" "$servers"
}

_agy_flag_takes_value() {
  case "$1:$2" in
    :--add-dir | :--agent | :--conversation | :-r | :--resume | \
      :--effort | :--input-format | :--json-schema | :--log-file | :--mode | \
      :--model | :--output-format | :-p | :--print | :--prompt | :--print-timeout | \
      :--project | :-i | :--prompt-interactive | :--settings)
      return 0
      ;;
    acp:--add-dir | acp:--agent | acp:--app-data-dir | acp:--cli_dir_name | \
      acp:--cli_log_file | acp:--cloud_code_endpoint | acp:--gemini-dir | \
      acp:--ide-mcp-port | acp:--log-file)
      return 0
      ;;
    conversations/list:--limit | conversations/list:--sort)
      return 0
      ;;
    conversations/clean:--keep-recent | conversations/clean:--min-size | conversations/clean:--older-than)
      return 0
      ;;
    install:--dir)
      return 0
      ;;
    mcp/add:-e | mcp/add:--env | mcp/add:-H | mcp/add:--header | mcp/add:-t | mcp/add:--type)
      return 0
      ;;
    mic-serve:--addr)
      return 0
      ;;
    remote-control/start:--name)
      return 0
      ;;
    usage:--output-format)
      return 0
      ;;
  esac
  return 1
}

_agy_complete_flag_value() {
  local context="$1" flag="$2" prefix="$3" value="$4"
  case "$context:$flag" in
    :--add-dir | acp:--add-dir | acp:--app-data-dir | acp:--gemini-dir | install:--dir)
      _agy_complete_dirs "$prefix" "$value"
      return 0
      ;;
    :--json-schema | :--log-file | :--settings | acp:--log-file | acp:--cli_log_file)
      _agy_complete_files "$prefix" "$value"
      return 0
      ;;
    :-r | :--resume | :--conversation)
      _agy_complete_conversations "$prefix" "$value"
      return 0
      ;;
    :--effort)
      _agy_complete_words "$prefix" "$value" "none low medium high xhigh max"
      return 0
      ;;
    :--input-format)
      _agy_complete_words "$prefix" "$value" "text stream-json"
      return 0
      ;;
    :--output-format | usage:--output-format)
      _agy_complete_words "$prefix" "$value" "text json stream-json"
      return 0
      ;;
    :--mode)
      _agy_complete_words "$prefix" "$value" "accept-edits auto plan"
      return 0
      ;;
    conversations/list:--sort)
      _agy_complete_words "$prefix" "$value" "size age"
      return 0
      ;;
    mcp/add:-t | mcp/add:--type)
      _agy_complete_words "$prefix" "$value" "stdio http"
      return 0
      ;;
  esac

  if _agy_flag_takes_value "$context" "$flag"; then
    COMPREPLY=()
    return 0
  fi
  return 1
}

_agy_completion() {
  local cur="${COMP_WORDS[COMP_CWORD]}"
  local prev=""
  if ((COMP_CWORD > 0)); then
    prev="${COMP_WORDS[COMP_CWORD - 1]}"
  fi

  local top_subcommands="acp agent agents changelog conversations help install login logout mcp mic-serve models plugin plugins remote-control update usage"
  local top_flags="-c --continue -r --resume --conversation -p --print --prompt -i --prompt-interactive --add-dir --agent --dangerously-skip-permissions --disable-slash-commands --effort --input-format --json-schema --log-file --mode --model --new-project --output-format --print-timeout --project --remote-agent --remote-control --sandbox --settings -h --help"

  local subcmd="" subsubcmd="" context=""
  local after_dd=0
  local i=1 word
  while ((i < COMP_CWORD)); do
    word="${COMP_WORDS[i]}"
    if [[ "$word" == "--" ]]; then
      after_dd=1
      break
    fi

    if [[ -z "$subcmd" ]]; then
      if [[ "$word" == -* ]]; then
        if [[ "$word" != *=* ]] && _agy_flag_takes_value "" "$word"; then
          if ((i + 1 < COMP_CWORD)) && [[ "${COMP_WORDS[i + 1]}" == "=" ]]; then
            ((i += 3))
          else
            ((i += 2))
          fi
          continue
        fi
        ((i += 1))
        continue
      fi
      subcmd="$word"
      ((i += 1))
      continue
    fi

    case "$subcmd" in
      conversations | mcp | plugin | plugins | remote-control)
        if [[ -z "$subsubcmd" ]]; then
          if [[ "$word" == -* ]]; then
            ((i += 1))
            continue
          fi
          subsubcmd="$word"
        fi
        ;;
    esac
    ((i += 1))
  done

  local norm_subcmd="$subcmd"
  if [[ "$norm_subcmd" == "plugins" ]]; then
    norm_subcmd="plugin"
  elif [[ "$norm_subcmd" == "agents" ]]; then
    norm_subcmd="agent"
  fi

  if [[ -n "$norm_subcmd" && -n "$subsubcmd" ]]; then
    context="${norm_subcmd}/${subsubcmd}"
  else
    context="$norm_subcmd"
  fi

  # Handle --flag=value completions (both with and without '=' in COMP_WORDBREAKS).
  if ((after_dd == 0)); then
    if [[ "$cur" == -*=* ]]; then
      local opt="${cur%%=*}"
      local val="${cur#*=}"
      if _agy_complete_flag_value "$context" "$opt" "${opt}=" "$val"; then
        return 0
      fi
    elif [[ "$cur" == "=" && "$prev" == -* ]]; then
      if _agy_complete_flag_value "$context" "$prev" "" ""; then
        return 0
      fi
    elif [[ "$prev" == "=" ]] && ((COMP_CWORD >= 2)); then
      local opt="${COMP_WORDS[COMP_CWORD - 2]}"
      if _agy_complete_flag_value "$context" "$opt" "" "$cur"; then
        return 0
      fi
    elif [[ "$prev" == -* ]]; then
      if _agy_complete_flag_value "$context" "$prev" "" "$cur"; then
        return 0
      fi
    fi
  fi

  case "$context" in
    "")
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "$top_flags"
      else
        _agy_complete_words "" "$cur" "$top_subcommands"
      fi
      ;;
    acp)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--add-dir --agent --app-data-dir --cli_dir_name --cli_log_file --cloud_code_endpoint --dangerously-skip-permissions --disable-telemetry --gemini-dir --ide-mcp-port --include-default-customizations --log-file --login --process-per-session --sandbox --stdio -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    agent | changelog | logout | models | update)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        COMPREPLY=()
      fi
      ;;
    conversations)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        _agy_complete_words "" "$cur" "list clean compact"
      fi
      ;;
    conversations/list)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--limit --sort -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    conversations/clean)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--dry-run --keep-recent --min-size --older-than -y --yes -h --help"
      else
        _agy_complete_conversations "" "$cur"
      fi
      ;;
    conversations/compact)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--delete-backups --dry-run --undo -y --yes -h --help"
      else
        _agy_complete_conversations "" "$cur"
      fi
      ;;
    help)
      _agy_complete_words "" "$cur" "acp agent agents changelog conversations install login logout mcp mic-serve models plugin plugins remote-control update usage"
      ;;
    install)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--dir --skip-aliases --skip-path -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    login)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--no-browser --status -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    mcp)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        _agy_complete_words "" "$cur" "add remove list enable disable"
      fi
      ;;
    mcp/add)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-e --env -H --header -t --type -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    mcp/remove | mcp/enable | mcp/disable)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        _agy_complete_mcp_servers "" "$cur"
      fi
      ;;
    mcp/list)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        COMPREPLY=()
      fi
      ;;
    mic-serve)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--addr -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    plugin)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        _agy_complete_words "" "$cur" "list import install uninstall enable disable validate link help"
      fi
      ;;
    plugin/list)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--json"
      else
        COMPREPLY=()
      fi
      ;;
    plugin/import)
      local sources
      sources=$(compgen -W "gemini claude" -- "$cur" || true)
      _agy_complete_files "" "$cur"
      if [[ -n "$sources" ]]; then
        local item
        while IFS= read -r item; do
          COMPREPLY+=("$item")
        done <<< "$sources"
      fi
      ;;
    plugin/install)
      _agy_complete_files "" "$cur"
      ;;
    plugin/validate)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--strict --json -h --help"
      else
        _agy_complete_files "" "$cur"
      fi
      ;;
    plugin/*)
      COMPREPLY=()
      ;;
    remote-control)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        _agy_complete_words "" "$cur" "start status stop"
      fi
      ;;
    remote-control/start)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--name --session -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    remote-control/status | remote-control/stop)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "-h --help"
      else
        COMPREPLY=()
      fi
      ;;
    usage)
      if ((after_dd == 0)) && [[ "$cur" == -* ]]; then
        _agy_complete_words "" "$cur" "--json --output-format -h --help"
      else
        COMPREPLY=()
      fi
      ;;
    *)
      COMPREPLY=()
      ;;
  esac
}

complete -F _agy_completion agy
