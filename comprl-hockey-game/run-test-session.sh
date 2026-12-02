#!/usr/bin/env bash
# Start the comprl hockey server and two agents in a tmux session.
#
# Each pane runs a regular shell into which the command is typed, so when a process
# terminates (or is stopped with Ctrl-C), the shell stays open and the command can be
# restarted with Up + Enter.
#
# Detach with `Ctrl-b d` (run the script again to reattach), stop everything with
# `tmux kill-session -t comprl`.
set -euo pipefail

SESSION=comprl
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT_DELAY=3  # seconds to wait for the server before starting the agents

SERVER_CMD=". ../.venv/bin/activate; python3 -m comprl.server --config ./config.toml"
AGENT1_CMD=". ../.venv/bin/activate; python3 ./run_client.py --server-url localhost --server-port 65335 --token token1 --args --agent=weak"
AGENT2_CMD=". ../.venv/bin/activate; python3 ./run_client.py --server-url localhost --server-port 65335 --token token2 --args --agent=strong"

# If the session already exists, just reattach.
if tmux has-session -t "$SESSION" 2>/dev/null; then
    exec tmux attach -t "$SESSION"
fi

# Layout: server on the left, the two agents stacked on the right.
server=$(tmux new-session -d -s "$SESSION" -c "$ROOT/comprl-hockey-game" -P -F '#{pane_id}')
agent1=$(tmux split-window -v -t "$server" -c "$ROOT/comprl-hockey-agent" -P -F '#{pane_id}')
agent2=$(tmux split-window -v -t "$agent1" -c "$ROOT/comprl-hockey-agent" -P -F '#{pane_id}')
tmux set -t "$SESSION" mouse on  # click to focus panes, scroll with the wheel

tmux send-keys -t "$server" "$SERVER_CMD" Enter
(
    sleep "$AGENT_DELAY"
    tmux send-keys -t "$agent1" "$AGENT1_CMD" Enter
    tmux send-keys -t "$agent2" "$AGENT2_CMD" Enter
) &

tmux select-pane -t "$server"
tmux attach -t "$SESSION"
