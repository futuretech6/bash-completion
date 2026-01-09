# pre-commit Bash Completion

Bash auto-completion for [pre-commit](https://pre-commit.com/) commands.

## Features

- Auto-complete pre-commit subcommands (e.g., `install`, `run`, `update`)
- Auto-complete command options and flags (e.g., `--all-files`, `--verbose`)
- Dynamically fetches available commands and options for up-to-date completions

## Installation

```bash
# Create completion directory and download the script
mkdir -p ~/.bash_completion.d && \
curl -o ~/.bash_completion.d/pre-commit.sh https://raw.githubusercontent.com/futuretech6/pre-commit-bash-completion/master/pre-commit.sh

# Add to your .bashrc or .bash_profile
echo 'source ~/.bash_completion.d/pre-commit.sh' >> ~/.bashrc

# Reload your bash configuration
source ~/.bashrc
```

## Usage

After installation, use Tab to auto-complete pre-commit commands:

```bash
pre-commit <Tab>          # Show all available subcommands
pre-commit install <Tab>  # Show options for install command
pre-commit run --<Tab>    # Show options starting with --
```

## Requirements

- bash 4.0+
- pre-commit installed on your system

## License

[MIT License](/LICENSE)
