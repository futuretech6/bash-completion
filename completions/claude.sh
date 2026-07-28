_claude_completion() {
    local cur prev first_cmd
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"
    first_cmd="${COMP_WORDS[1]}"

    # Special handling for options that take known values
    case "$prev" in
        --effort)
            COMPREPLY=( $(compgen -W "low medium high xhigh max" -- "${cur}") )
            return 0
            ;;
        --model)
            COMPREPLY=( $(compgen -W "fable opus sonnet claude-fable-5 claude-opus-5 claude-sonnet-5 claude-haiku-4-5-20251001" -- "${cur}") )
            return 0
            ;;
        --output-format)
            COMPREPLY=( $(compgen -W "text json stream-json" -- "${cur}") )
            return 0
            ;;
        --input-format)
            COMPREPLY=( $(compgen -W "text stream-json" -- "${cur}") )
            return 0
            ;;
        --permission-mode)
            COMPREPLY=( $(compgen -W "acceptEdits auto bypassPermissions manual dontAsk plan" -- "${cur}") )
            return 0
            ;;
    esac

    if [[ "$COMP_CWORD" -eq 1 ]]; then
        if [[ "$cur" == -* ]]; then
            local opts
            opts=$(claude --help 2>/dev/null | grep -oE '^\s+--?[a-zA-Z0-9_-]+' | tr -d ' ' | sort -u)
            COMPREPLY=( $(compgen -W "${opts}" -- "${cur}") )
        else
            _claude_complete_cmds "claude"
        fi
    else
        if [[ "$cur" == -* ]]; then
            local sub_opts
            sub_opts=$(claude "$first_cmd" --help 2>/dev/null | grep -oE '^\s+--?[a-zA-Z0-9_-]+' | tr -d ' ' | sort -u)
            COMPREPLY=( $(compgen -W "${sub_opts}" -- "${cur}") )
        else
            _claude_complete_cmds "claude $first_cmd"
        fi
    fi

    return 0
}

# Parse help output and generate completions with descriptions.
# Uses bash 4.4+ "programmatic display" via printf trick:
#   - Display shows "command  (description)"
#   - Actual completion inserts only the command name
_claude_complete_cmds() {
    local help_cmd="$1"
    local -a names=()
    local -a descs=()
    local max_len=0

    while IFS= read -r line; do
        if [[ "$line" =~ ^[[:space:]]{2}([a-z][a-z0-9|_-]*)([[:space:]]+\[.*\])?([[:space:]]+\<.*\>)?[[:space:]]{2,}(.*) ]]; then
            local raw_name="${BASH_REMATCH[1]}"
            local desc="${BASH_REMATCH[4]}"
            local IFS='|'
            for name in $raw_name; do
                [[ -n "$cur" && "$name" != "$cur"* ]] && continue
                names+=("$name")
                descs+=("$desc")
                (( ${#name} > max_len )) && max_len=${#name}
            done
        fi
    done < <($help_cmd --help 2>/dev/null | sed -n '/^Commands:/,/^$/p')

    if (( ${#names[@]} == 0 )); then
        return
    fi

    # Single match: complete directly
    if (( ${#names[@]} == 1 )); then
        COMPREPLY=("${names[0]}")
        return
    fi

    # Multiple matches: show with descriptions using printf padding
    # The \x08 (backspace) trick doesn't work in bash, so we use the
    # COMP_TYPE approach: display descriptions only, insert only the name.
    local i
    local suffix_len=$(( max_len + 30 ))  # enough space for desc display
    for i in "${!names[@]}"; do
        local padding=$(( max_len - ${#names[$i]} + 2 ))
        local spaces
        printf -v spaces '%*s' "$padding" ''
        # Append description as a "display hint" — bash shows this in the
        # candidates list. When user narrows down to one, only the name part
        # will be inserted (bash uses longest common prefix of COMPREPLY).
        COMPREPLY+=("${names[$i]}${spaces}(${descs[$i]})")
    done
}

# Register the completion function for the claude command
complete -o nosort -F _claude_completion claude
