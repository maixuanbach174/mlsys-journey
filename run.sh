#!/bin/bash
# Sync phase1/ to the Colab session "gpu", build one target with make, and run it.
# Usage: ./run.sh kernels/vector_add [args]
#        ./run.sh matmul/bench 1 1024 2048
# Starts a T4 session if there is none. When done: colab stop -s gpu
set -euo pipefail

if [ $# -lt 1 ]; then
    sed -n '3,5s/^# //p' "$0" >&2
    exit 2
fi
cd "$(dirname "$0")"
target="$1"; shift

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Keep macOS metadata (._* files, xattrs) out of the archive.
COPYFILE_DISABLE=1 tar --no-xattrs -czf "$tmp/phase1.tgz" phase1

# Colab reclaims idle VMs. `sessions` asks the server and drops dead local entries.
sessions=$(colab --auth=oauth2 sessions 2>&1) || { echo "$sessions" >&2; exit 1; }
if ! grep -qF '[gpu] ' <<<"$sessions"; then
    echo "No live 'gpu' session (new or reclaimed VM); starting a T4..."
    colab --auth=oauth2 new -s gpu --gpu T4
fi

colab --auth=oauth2 upload -s gpu "$tmp/phase1.tgz" /content/phase1.tgz
colab --auth=oauth2 exec -s gpu --timeout 600 \
    --env DIR="$(dirname "$target")" --env BIN="$(basename "$target")" --env ARGS="$*" <<'EOF'
import signal, subprocess
cmd = """
set -e
tar xzf /content/phase1.tgz -C /content
cd "/content/phase1/$DIR"
make "$BIN" NVCC=/usr/local/cuda/bin/nvcc ARCH=sm_75
# Line-buffer stdout so printf output survives a crash.
stdbuf -oL "./$BIN" $ARGS
"""
r = subprocess.run(["bash", "-c", cmd], capture_output=True, text=True)
print(r.stdout, r.stderr)
# Killed by a signal: -N from Python, or 128+N if a shell reported it.
rc = r.returncode
sig = -rc if rc < 0 else rc - 128
if sig in {int(s) for s in signal.Signals}:
    print(f"CRASHED: {signal.strsignal(sig)} ({signal.Signals(sig).name})")
print(f"[exit {rc}]")
EOF
