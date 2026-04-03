#!/bin/bash
# WireMock management script
# Usage: ./wiremock.sh start | stop | status | clean

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

case "$1" in
  start)
    echo "Starting WireMock + file watcher..."
    docker compose up -d --build
    echo "WireMock running at http://localhost:8080"
    echo "File watcher active — drop mapping files into mappings/ and WireMock will auto-reload."
    ;;

  stop)
    echo "Stopping WireMock..."
    docker compose down
    ;;

  status)
    echo "=== WireMock Status ==="
    curl -s http://localhost:8080/__admin/ | python3 -m json.tool 2>/dev/null || echo "WireMock is not running"
    echo ""
    echo "=== Mapping Files ==="
    MAPPING_COUNT=$(find mappings/ -name "*.json" 2>/dev/null | wc -l)
    echo "  ${MAPPING_COUNT} mapping file(s) in mappings/"
    echo ""
    echo "=== Response Body Files ==="
    BODY_COUNT=$(find __files/ -type f 2>/dev/null | wc -l)
    echo "  ${BODY_COUNT} response body file(s) in __files/"
    echo ""
    echo "=== Docker Services ==="
    docker compose ps 2>/dev/null
    ;;

  clean)
    echo "Removing all mapping and response body files..."
    find mappings/ -name "*.json" -exec rm -v {} \; 2>/dev/null
    find __files/ -type f ! -name ".gitkeep" -exec rm -v {} \; 2>/dev/null
    echo "Done. Watcher will auto-reload WireMock."
    ;;

  *)
    echo "Usage: $0 {start|stop|status|clean}"
    echo ""
    echo "  start   Start WireMock + file watcher (auto-reload on file changes)"
    echo "  stop    Stop WireMock and file watcher"
    echo "  status  Show WireMock status and mapping counts"
    echo "  clean   Remove all mapping and response body files"
    exit 1
    ;;
esac
