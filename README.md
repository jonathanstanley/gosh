# Gosh
An opinionated script to initialize and configure a new Mac with preferred macOS settings, automatic app installs, and security defaults.

Running `go.sh` opens the full list of commands in TextEdit (or `$EDITOR`) so you can review everything, fill in your lost/found contact info, and edit, add, comment out (`#`), or delete any commands before applying. Feel free to fork this repo and customize `go.sh` and `Brewfile` for your own setup.

![Gosh editable setup plan](assets/preview.png)

## Installation
In Terminal, run:
```bash
bash <(curl -s https://raw.githubusercontent.com/jonathanstanley/gosh/main/go.sh)
```
Edit, add, comment out (`#`), or delete any lines you like, save (`Cmd+S`), close TextEdit, and confirm `y` in Terminal to apply.

To preview without making any changes:
```bash
bash <(curl -s https://raw.githubusercontent.com/jonathanstanley/gosh/main/go.sh) --dry-run
```

## Update Applications
In Terminal, run:
```bash
bash <(curl -s https://raw.githubusercontent.com/jonathanstanley/gosh/main/bundle.sh)
```
