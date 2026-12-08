# ShakhzodOS: start the graphical session on tty1 only.
# If X or the Java shell crashes you land back in this shell; other consoles
# (Ctrl+Alt+F2..F6) are always plain Linux logins. Create ~/.shakhzodos-no-x to disable autostart.
if [ -z "${DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ] && [ ! -e "$HOME/.shakhzodos-no-x" ]; then
    startx -- -nolisten tcp
    echo "Graphical session ended. Type 'startx' to start it again."
fi
[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"
