#!/bin/bash

set -e

# Default values
SCHEME="http"
WORDLIST="/home/doom/volume/work/red/common.txt"
THREADS=40

# Parse arguments
for arg in "$@"; do
    if [ "$arg" == "-https" ]; then
        SCHEME="https"
    else
        DOMAIN="$arg"
    fi
done

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Banner
echo -e "${GREEN}"
cat << "EOF"
 ___     ___
|  _|   |  _|
  | |     | |_
  |  \    |  _|
  | |__/  | |_|
  |__|    \___/
  Fast Fuzzer for Reconnaissance
EOF
echo -e "${NC}"

# Validation
if [ -z "$DOMAIN" ]; then
    echo -e "${RED}[!] Usage: $0 <domain> [-https]${NC}"
    exit 1
fi

if [ ! -f "$WORDLIST" ]; then
    echo -e "${RED}[!] Error: Wordlist not found at $WORDLIST${NC}"
    exit 1
fi

if ! command -v ffuf &> /dev/null; then
    echo -e "${RED}[!] Error: ffuf not found in PATH${NC}"
    exit 1
fi

if ! command -v tmux &> /dev/null; then
    echo -e "${RED}[!] Error: tmux not found in PATH${NC}"
    exit 1
fi

echo -e "${YELLOW}[*] Target: $DOMAIN${NC}"
echo -e "${YELLOW}[*] Scheme: $SCHEME${NC}"
echo -e "${YELLOW}[*] Wordlist: $WORDLIST${NC}"
echo -e "${YELLOW}[*] Threads: $THREADS${NC}"

# Kill old session
tmux kill-session -t fuzz 2>/dev/null || true

# Create session
tmux new-session -d -s fuzz -x 200 -y 50
tmux rename-window -t fuzz "path-fuzz"

# Pane 1: Path fuzzing
echo -e "${GREEN}[+] Starting path fuzzing${NC}"
tmux send-keys -t fuzz \
"ffuf -u \"$SCHEME://$DOMAIN/FUZZ\" -w \"$WORDLIST\" -ac -c -t $THREADS" C-m

sleep 1
tmux split-window -h -t fuzz

# Pane 2: Subdomain fuzzing
echo -e "${GREEN}[+] Starting subdomain fuzzing${NC}"
tmux send-keys -t fuzz \
"ffuf -u \"$SCHEME://$DOMAIN\" -H \"Host: FUZZ.$DOMAIN\" -w \"$WORDLIST\" -ac -c -t $THREADS" C-m

# Attach
echo -e "${GREEN}[+] Attaching to tmux session...${NC}"
tmux attach -t fuzz
