#!/bin/bash
# WireMock management script
# Usage: ./wiremock.sh start | stop | status | clean

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

case "$1" in
  start)
    echo "Starting WireMock (auto-record enabled)..."
    docker compose up -d
    echo "WireMock running at http://localhost:8080"
    echo "First requests will be proxied and recorded. Subsequent identical requests served from cache."
    ;;

  stop)
    echo "Stopping WireMock..."
    docker compose down
    ;;

  status)
    echo "=== WireMock Status ==="
    curl -s http://localhost:8080/__admin/ | python3 -m json.tool 2>/dev/null || echo "WireMock is not running"
    echo ""
    echo "=== Proxy Stubs ==="
    ls mappings/_proxy-* 2>/dev/null | wc -l | xargs -I{} echo "  {} proxy files"
    echo ""
    echo "=== Manual Mocks ==="
    ls mappings/test-* 2>/dev/null | wc -l | xargs -I{} echo "  {} manual mock files"
    echo ""
    echo "=== Recorded Mappings ==="
    find mappings/ -name "*.json" ! -name "_proxy-*" ! -name "test-*" 2>/dev/null | wc -l | xargs -I{} echo "  {} recorded mapping files"
    echo ""
    echo "=== Recorded Response Files ==="
    find __files/ -name "body-*" 2>/dev/null | wc -l | xargs -I{} echo "  {} recorded response files"
    ;;

  clean)
    echo "Removing recorded mappings (keeping proxy stubs and manual mocks)..."
    find mappings/ -name "*.json" ! -name "_proxy-*" ! -name "test-*" -exec rm -v {} \; 2>/dev/null
    find __files/ -name "body-*" -exec rm -v {} \; 2>/dev/null
    echo "Done. Next run will re-record from real backends."
    ;;

  *)
    echo "Usage: $0 {start|stop|status|clean}"
    echo ""
    echo "  start   Start WireMock with auto-recording"
    echo "  stop    Stop WireMock"
    echo "  status  Show mapping counts and WireMock status"
    echo "  clean   Remove recorded data (forces re-recording on next run)"
    exit 1
    ;;
esac
