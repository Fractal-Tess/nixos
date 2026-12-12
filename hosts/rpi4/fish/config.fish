# Prefer tools from Home Manager and keep local tools available as a fallback.
fish_add_path --path --prepend --move "$HOME/.local/bin"
fish_add_path --path --prepend --move "$HOME/.nix-profile/bin"

if status is-interactive
    set fish_greeting

    abbr -a pcuptime "uptime | awk '{print \$3}' | sed 's/,//'"
    abbr -a cat bat
    abbr -a vi nvim
    abbr -a vim nvim
    abbr -a ll 'eza -l --git --group-directories-first --header'
    abbr -a ls 'eza --git --group-directories-first'
    abbr -a apt-update 'sudo apt update && sudo apt full-upgrade'

    if command -q zoxide
        zoxide init fish | source
    end

    if command -q direnv
        direnv hook fish | source
    end

    if test -f ~/.secrets.fish
        source ~/.secrets.fish
    end
end
