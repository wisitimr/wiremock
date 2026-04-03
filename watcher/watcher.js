const chokidar = require('chokidar');
const http = require('http');
const path = require('path');

const WIREMOCK_HOST = process.env.WIREMOCK_HOST || 'localhost';
const WIREMOCK_PORT = process.env.WIREMOCK_PORT || '8080';
const WATCH_DIR = process.env.WATCH_DIR || '/watch/mappings';
const DEBOUNCE_MS = parseInt(process.env.DEBOUNCE_MS || '2000', 10);

let reloadTimer = null;

function reloadWireMock() {
  return new Promise((resolve, reject) => {
    const req = http.request(
      {
        hostname: WIREMOCK_HOST,
        port: WIREMOCK_PORT,
        path: '/__admin/mappings/reset',
        method: 'POST',
      },
      (res) => {
        let data = '';
        res.on('data', (chunk) => (data += chunk));
        res.on('end', () => {
          if (res.statusCode === 200) {
            console.log(`[watcher] WireMock reloaded successfully`);
            resolve();
          } else {
            console.error(`[watcher] Reload failed: ${res.statusCode} ${data}`);
            reject(new Error(`Reload failed: ${res.statusCode}`));
          }
        });
      }
    );
    req.on('error', (err) => {
      console.error(`[watcher] Cannot reach WireMock: ${err.message}`);
      reject(err);
    });
    req.end();
  });
}

function scheduleReload() {
  if (reloadTimer) clearTimeout(reloadTimer);
  reloadTimer = setTimeout(async () => {
    try {
      await reloadWireMock();
    } catch (_) {
      // already logged
    }
  }, DEBOUNCE_MS);
}

// Wait for WireMock to be ready before starting watcher
function waitForWireMock(retries = 30, interval = 2000) {
  return new Promise((resolve, reject) => {
    let attempt = 0;
    const check = () => {
      attempt++;
      const req = http.request(
        {
          hostname: WIREMOCK_HOST,
          port: WIREMOCK_PORT,
          path: '/__admin/',
          method: 'GET',
        },
        (res) => {
          if (res.statusCode === 200) {
            res.resume();
            console.log(`[watcher] WireMock is ready`);
            resolve();
          } else {
            res.resume();
            retry();
          }
        }
      );
      req.on('error', () => retry());
      req.end();
    };

    const retry = () => {
      if (attempt >= retries) {
        reject(new Error('WireMock not ready after max retries'));
        return;
      }
      console.log(`[watcher] Waiting for WireMock... (${attempt}/${retries})`);
      setTimeout(check, interval);
    };

    check();
  });
}

async function main() {
  console.log(`[watcher] Watching: ${WATCH_DIR}`);
  console.log(`[watcher] WireMock: ${WIREMOCK_HOST}:${WIREMOCK_PORT}`);
  console.log(`[watcher] Debounce: ${DEBOUNCE_MS}ms`);

  await waitForWireMock();

  const watcher = chokidar.watch(WATCH_DIR, {
    persistent: true,
    ignoreInitial: true,
    awaitWriteFinish: {
      stabilityThreshold: 1000,
      pollInterval: 200,
    },
  });

  watcher
    .on('add', (filePath) => {
      console.log(`[watcher] File added: ${path.basename(filePath)}`);
      scheduleReload();
    })
    .on('change', (filePath) => {
      console.log(`[watcher] File changed: ${path.basename(filePath)}`);
      scheduleReload();
    })
    .on('unlink', (filePath) => {
      console.log(`[watcher] File removed: ${path.basename(filePath)}`);
      scheduleReload();
    })
    .on('error', (err) => {
      console.error(`[watcher] Error: ${err.message}`);
    });

  console.log(`[watcher] Watching for file changes...`);
}

main().catch((err) => {
  console.error(`[watcher] Fatal: ${err.message}`);
  process.exit(1);
});
