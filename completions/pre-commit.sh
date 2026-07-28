_pre_commit_full_completion() {
    local cur prev first_cmd opts
    COMPREPLY=()
    # Get the current word being typed and the previous word
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    # Get the first argument (to determine the subcommand)
    first_cmd="${COMP_WORDS[1]}"

    if [[ "$COMP_CWORD" -eq 1 ]]; then
        # Case 1: Typing the primary subcommand
        # Extract commands from the curly braces in the help text, or fallback to parsing the list
        opts=$(pre-commit --help 2>/dev/null | sed -n 's/.*{\(.*\)}.*/\1/p' | sed 's/,/ /g')
        if [ -z "$opts" ]; then
            opts=$(pre-commit --help 2>/dev/null | grep -E '^  [a-z-]+\s+' | awk '{print $1}')
        fi
    else
        # Case 2: Subcommand already exists; typing flags/options (e.g., --all-files)
        # Dynamically run 'pre-commit <subcommand> --help' to grab options starting with '-'
        opts=$(pre-commit "$first_cmd" --help 2>/dev/null | grep -oE '\s-[a-zA-Z0-9-]+' | tr -d ' ' | sort -u)
    fi

    # Generate completion suggestions based on the matching options
    COMPREPLY=( $(compgen -W "${opts}" -- "${cur}") )
    return 0
}

# Register the completion function for the pre-commit command
complete -F _pre_commit_full_completion pre-commit
