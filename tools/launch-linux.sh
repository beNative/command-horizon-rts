#!/usr/bin/env bash
# Keep the normal system loader unless a driver update left NVIDIA's
# installed OpenGL libraries out of sync with the running kernel module.
set -eu
game_dir=$(cd -- "$(dirname -- "$0")" && pwd)
if [[ -r /sys/module/nvidia/version && -z ${LIBGL_ALWAYS_SOFTWARE:-} && -z ${CH_SYSTEM_GL:-} ]]; then
    read -r driver < /sys/module/nvidia/version
    system_gl=$(readlink -f /usr/lib/x86_64-linux-gnu/libGLX_nvidia.so.0 || true)
    if [[ $driver =~ ^[0-9]+(\.[0-9]+)+$ && $system_gl == */libGLX_nvidia.so.[0-9]* && $system_gl != */libGLX_nvidia.so."$driver" ]]; then
        for root in "${XDG_DATA_HOME:-$HOME/.local/share}/flatpak" "$HOME/.local/share/flatpak" /var/lib/flatpak; do
            for lib in "$root/runtime/org.freedesktop.Platform.GL.nvidia-${driver//./-}/x86_64/"*/active/files/lib; do
                if [[ -r "$lib/libGLX_nvidia.so.$driver" && -r "$lib/libnvidia-glcore.so.$driver" && -r "$lib/libGLX_nvidia.so.0" ]]; then
                    printf 'Command Horizon: using matching NVIDIA %s libraries for this launch only.\n' "$driver" >&2
                    export LD_LIBRARY_PATH="$lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
                    break 2
                fi
            done
        done
    fi
fi
exec "$game_dir/CommandHorizon.bin" "$@"
