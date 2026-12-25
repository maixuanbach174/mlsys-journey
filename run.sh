#!/bin/bash
set -e
colab --auth=oauth2 upload -s gpu "$1" /content/main.cu
colab --auth=oauth2 exec -s gpu --timeout 600 <<'EOF'
import subprocess
cmd = "/usr/local/cuda/bin/nvcc /content/main.cu -o /content/main && /content/main"
r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
print(r.stdout, r.stderr)
EOF
