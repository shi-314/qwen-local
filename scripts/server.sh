#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
pidfile=.server.pid
url=http://127.0.0.1:${PORT:-8080}

# Never signal a recycled PID or another copy of llama-server.
running() {
    [ -s "$pidfile" ] || return 1
    pid=$(cat "$pidfile")
    case "$pid" in ''|*[!0-9]*|0|1) return 1 ;; esac
    command_line=$(ps -ww -p "$pid" -o command= 2>/dev/null) || return 1
    case "$command_line" in
        *llama-server*" -m $PWD/models/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf "*) return 0 ;;
        *) return 1 ;;
    esac
}

start() {
    if running; then
        echo "Qwen4 is already running (PID $pid). Use make restart to change settings."
        return
    fi
    if curl --noproxy '*' -s --max-time 2 -o /dev/null "$url/health"; then
        echo "Port ${PORT:-8080} is in use. Try make start PORT=8081." >&2
        exit 1
    fi
    nohup ./start-qwen4.sh </dev/null >server.log 2>&1 &
    pid=$!
    echo "$pid" > "$pidfile"
    echo "Starting Qwen4 with ${CTX:-131072} tokens"
    for i in $(seq 1 120); do
        if ! kill -0 "$pid" 2>/dev/null; then
            tail -20 server.log >&2
            rm -f "$pidfile"
            exit 1
        fi
        if curl --noproxy '*' -fs --max-time 2 -o /dev/null "$url/health"; then
            echo "Ready at $url (PID $pid)"
            return
        fi
        sleep 1
    done
    echo "Health check timed out. Check make logs or use make stop." >&2
    exit 1
}

stop() {
    if ! running; then echo "No managed Qwen4 server found."; return; fi
    kill "$pid"
    for i in $(seq 1 30); do
        if ! running; then
            rm -f "$pidfile"
            echo "Stopped Qwen4"
            return
        fi
        sleep 0.5
    done
    echo "Server still running. Check make logs." >&2
    exit 1
}

case "$1" in
    start) start ;;
    stop) stop ;;
    restart) stop; start ;;
    status)
        if running; then
            echo "Running (PID $pid)"
            ps -p "$pid" -o rss= | awk '{printf "Resident memory: %.1f GiB\n", $1/1048576}'
            grep -E 'n_ctx_slot|listening on' server.log | tail -2 || true
        else
            echo "No managed Qwen4 server found."
        fi ;;
    *) exit 2 ;;
esac
