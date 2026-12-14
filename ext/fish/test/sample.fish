#!/usr/bin/env fish
# a comment with a "quote" and a 'tick'
set -gx EDITOR nvim   # a comment after code
set -g fish_greeting
set -l limit 1_000
set -l mask (math "0xFF + 2" x 1.5e-3)
fish_add_path --prepend $HOME/.local/bin ~/go/bin

abbr --add gco git checkout
abbr --add gsw git switch
alias ll 'ls -la --color=auto'

function backup --description "copy a file beside itself, as it's \"named\"" --argument-names file suffix
    if not test -f "$file"
        echo "no such file: $file, status $status" >&2
        return 1
    else if test -z "$suffix"; or string match -rq '^\d+$' -- $suffix
        set suffix (date +%Y%m%d)
    end
    cp -- $file $file-old.$suffix
    and echo 'single quotes take \'this\' and a \\ but no $variable'
    echo issue#12 is no comment, nor is a#b
end

function on-exit --on-event fish_exit
    set_color --bold yellow; echo bye; set_color normal
end

for dir in $argv[2..-1] {$HOME,/tmp}/cache
    switch (path basename $dir)
        case '.*' node_modules
            continue
        case '*'
            set -a seen $dir
            set total (math (count $seen) + 0x1E - 1)
    end
    while test (count $seen) -gt $limit
        set -e seen[1]
        break
    end
end

begin
    set -l IFS :
    echo "a string that is left open at the end of its line
    goes on in fish, but is read here as code with a stray quote"
    command git status --short | string replace -ra '\s+' ' ' | read -l first rest
    builtin test $pipestatus[1] -eq 0; or exit 2
end

if status is-interactive; and not set -q TMUX
    bind \cg 'commandline -f repaint'
    time exec tmux new-session -A -s main
end
true
