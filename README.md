# Gosh
An opinionated script to initialize and configure a new Mac with preferred macOS settings, automatic app installs, and security defaults.

Every option is presented in an interactive checklist so you can uncheck anything you want to skip—and if you'd like different defaults or apps, feel free to fork this repo and customize `settings.yaml` (and `Brewfile`) for your own setup.

![Gosh interactive checklist](assets/preview.gif)

## Installation
In Terminal, run:
```bash
bash <(curl -s https://raw.githubusercontent.com/jonathanstanley/gosh/main/go.sh)
```
Use the arrow keys and `Space` to uncheck anything you want to skip, then press `Enter` to apply. If the lost/found notice or Gravatar user picture is checked, you'll be prompted for your contact info.

To preview the checklist without making any changes:
```bash
bash <(curl -s https://raw.githubusercontent.com/jonathanstanley/gosh/main/go.sh) --dry-run
```

## Update Applications
In Terminal, run:
```bash
bash <(curl -s https://raw.githubusercontent.com/jonathanstanley/gosh/main/bundle.sh)
```
