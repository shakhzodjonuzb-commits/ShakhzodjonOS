#!/bin/sh
# Phase 1 scaffolding session: openbox is only a temporary window manager until
# the ShakhzodOS Java shell (Phase 3) replaces it.
setxkbmap -layout us,uz -option grp:alt_shift_toggle 2>/dev/null
xsetroot -solid '#0f1420' 2>/dev/null
( /usr/local/bin/shakhzodos-welcome || xterm -geometry 110x32 ) &
exec openbox-session
