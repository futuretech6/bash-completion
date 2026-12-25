# Bash Completion Scripts

A collection of bash auto-completion scripts for various CLI tools.

## Available Completions

| Tool | Description |
|------|-------------|
| [agy](completions/agy.sh) | [Antigravity](https://antigravity.google/) CLI |
| [claude](completions/claude.sh) | [Claude Code](https://claude.ai/code) CLI |
| [pre-commit](completions/pre-commit.sh) | [pre-commit](https://pre-commit.com/) hooks framework |

## Installation

```bash
# Clone the repo
git clone https://github.com/futuretech6/bash-completion.git ~/.bash_completion.d/bash-completion

# Source all scripts in your .bashrc
echo 'for f in ~/.bash_completion.d/bash-completion/completions/*.sh; do source "$f"; done' >> ~/.bashrc

# Reload
source ~/.bashrc
```

## Adding a New Completion

1. Create `completions/<tool>.sh`
2. Define `_<tool>_completion` and register with `complete -F`
3. Update the table above

## License

[MIT License](/LICENSE)
