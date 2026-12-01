#!/usr/bin/env bash
# Push Live Activity updates to NotchFlow from any build script, CLI task, or AI agent.
# Usage:
#   ./Scripts/notchflow-live.sh "Swift Build" "Compiling..." 0.65 running
#   ./Scripts/notchflow-live.sh "Swift Build" "Completed" 1.0 success
#   ./Scripts/notchflow-live.sh "" "" 0 clear
set -euo pipefail

TITLE="${1:-Task Running}"
SUBTITLE="${2:-}"
PROGRESS="${3:-}"
STATE="${4:-running}"
ICON="${5:-hammer.fill}"

/usr/bin/osascript -l JavaScript - "$TITLE" "$SUBTITLE" "$PROGRESS" "$STATE" "$ICON" <<'JXA'
ObjC.import('Foundation');
function run(argv) {
    const info = $.NSMutableDictionary.alloc.init;
    info.setObjectForKey(argv[0] || '', 'title');
    info.setObjectForKey(argv[1] || '', 'subtitle');
    if (argv[2] && argv[2].length > 0) {
        info.setObjectForKey(argv[2], 'progress');
    }
    info.setObjectForKey(argv[3] || 'running', 'state');
    info.setObjectForKey(argv[4] || 'hammer.fill', 'icon');
    $.NSDistributedNotificationCenter.defaultCenter.postNotificationNameObjectUserInfoDeliverImmediately(
        'dev.notchflow.liveActivity',
        null,
        info,
        true
    );
}
JXA
