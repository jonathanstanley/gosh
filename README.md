# Gosh
Programmatically initialize / setup a new Mac with preferred settings, automatic app install, and proper security settings for macOS.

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
