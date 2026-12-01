#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BIN="$ROOT_DIR/dist/NotchFlow.app/Contents/MacOS/NotchFlow"
OUT_DIR="${1:-$ROOT_DIR/dist/acceptance}"

if [[ ! -x "$APP_BIN" ]]; then
    echo "Error: $APP_BIN not found. Run ./Scripts/bundle-app.sh first." >&2
    exit 1
fi

mkdir -p "$OUT_DIR"

capture_state() {
    local out_name="$1"
    local state_name="$2"
    local pointer_arg="${3:-}"
    local diag_file="$OUT_DIR/${out_name}.json"
    local png_file="$OUT_DIR/${out_name}.png"
    local args=(--acceptance-state "$state_name" --acceptance-diagnostics "$diag_file" --acceptance-snapshot "$png_file")

    if [[ "$state_name" != "idle" ]]; then
        args=(--acceptance-populate "${args[@]}")
    fi
    if [[ -n "$pointer_arg" ]]; then
        args+=(--acceptance-pointer "$pointer_arg")
    fi

    "$APP_BIN" "${args[@]}" &
    local pid=$!

    # Wait for SwiftUI layout, spring animation & snapshot capture
    sleep 1.6

    # For idle state, measure CPU and RSS memory footprint over 5 seconds
    if [[ "$out_name" == "idle" ]]; then
        sleep 5
        ps -p "$pid" -o pid=,%cpu=,rss= > "$OUT_DIR/idle_perf.txt" || true
    fi

    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
}

for st in idle ambient expanded-media expanded-shelf expanded-mirror expanded-focus expanded-tools expanded-clipboard expanded-calendar peek-battery dropzone; do
    echo "==> Capturing & verifying state: ${st}"
    capture_state "$st" "$st"
done

echo "==> Capturing & verifying all 7 tabs balanced across both wings: all-7-tabs"
"$APP_BIN" --acceptance-populate --acceptance-all-tabs --acceptance-state expanded-media --acceptance-diagnostics "$OUT_DIR/all-7-tabs.json" --acceptance-snapshot "$OUT_DIR/all-7-tabs.png" &
P7=$!; sleep 1.6; kill "$P7" 2>/dev/null || true; wait "$P7" 2>/dev/null || true

echo "==> Capturing & verifying first-launch onboarding walkthrough: onboarding"
"$APP_BIN" --acceptance-onboarding --acceptance-state idle --acceptance-diagnostics "$OUT_DIR/onboarding.json" --acceptance-snapshot "$OUT_DIR/onboarding.png" &
PO=$!; sleep 1.6; kill "$PO" 2>/dev/null || true; wait "$PO" 2>/dev/null || true

echo "==> Capturing & verifying elastic state: elastic-bottom-left"
capture_state "elastic-bottom-left" "expanded-media" "-0.98,0.96"

echo "==> Capturing & verifying elastic state: elastic-bottom-right"
capture_state "elastic-bottom-right" "expanded-media" "0.98,0.96"

echo "==> Acceptance artifacts written to: ${OUT_DIR}"
ls -lh "$OUT_DIR"

echo ""
echo "==> Diagnostics Summary:"
python3 - "$OUT_DIR" <<'PY'
import glob, json, os, sys
out_dir = sys.argv[1]
for path in sorted(glob.glob(os.path.join(out_dir, "*.json"))):
    name = os.path.basename(path).replace(".json", "")
    with open(path) as f:
        d = json.load(f)
    print(f"  [{name:17s}] notch={d['notchWidth']}x{d['notchHeight']} visible={d['panelVisible']} canKey={d['panelCanBecomeKey']} ignoresMouse={d['panelIgnoresMouseEvents']} accessory={d['activationPolicyAccessory']} cam={d['isCameraMirrorActive']} frontmost={d['frontmostBundleID']}")
perf_path = os.path.join(out_dir, "idle_perf.txt")
if os.path.exists(perf_path):
    print("  [idle_perf        ]", open(perf_path).read().strip())
PY
