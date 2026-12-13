import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const DEBUG_PORT = process.env.CDP_PORT || '9223';
const BASE_URL = process.env.APP_URL || 'http://127.0.0.1:8766';
const OUT_DIR = process.env.OUT_DIR || join(ROOT, 'store_assets', 'screenshots');

// 457 x 812 CSS px at this scale factor renders 1080 x 1919 device pixels.
// The capture is padded by one row below to reach the Play Store size.
const VIEWPORT = { width: 457, height: 812, scale: 2.3632 };

const shots = [
  { file: 'phone_01_role_selection.png', route: '/' },
  { file: 'phone_02_patient_login.png', route: '/#/patient/login' },
  { file: 'phone_03_admin_login.png', route: '/#/admin/login' },
];

mkdirSync(OUT_DIR, { recursive: true });

const version = await (
  await fetch(`http://127.0.0.1:${DEBUG_PORT}/json/version`)
).json();
console.log(`Using ${version.Browser}`);

const target = await (
  await fetch(
    `http://127.0.0.1:${DEBUG_PORT}/json/new?${encodeURIComponent('about:blank')}`,
    { method: 'PUT' },
  )
).json();

const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((resolve, reject) => {
  ws.addEventListener('open', resolve, { once: true });
  ws.addEventListener('error', reject, { once: true });
});

let nextId = 1;
const pending = new Map();

ws.addEventListener('message', (event) => {
  const message = JSON.parse(event.data);
  if (!message.id || !pending.has(message.id)) return;
  const { resolve, reject } = pending.get(message.id);
  pending.delete(message.id);
  if (message.error) {
    reject(new Error(`${message.error.code}: ${message.error.message}`));
  } else {
    resolve(message.result);
  }
});

function send(method, params = {}) {
  const id = nextId++;
  ws.send(JSON.stringify({ id, method, params }));
  return new Promise((resolve, reject) => pending.set(id, { resolve, reject }));
}

async function evaluate(expression) {
  const result = await send('Runtime.evaluate', {
    expression,
    returnByValue: true,
    awaitPromise: true,
  });
  if (result.exceptionDetails) {
    throw new Error(result.exceptionDetails.text || 'evaluation failed');
  }
  return result.result?.value;
}

async function waitForApp() {
  const deadline = Date.now() + 45_000;
  while (Date.now() < deadline) {
    try {
      const state = await evaluate(
        "({ title: document.title, splash: !!document.getElementById('parcha-splash'), flutter: !!document.querySelector('flutter-view') })",
      );
      if (state && state.flutter && !state.splash) return state;
    } catch (_) {
      // Navigation may still be replacing the execution context.
    }
    await new Promise((resolve) => setTimeout(resolve, 250));
  }
  throw new Error('app did not finish booting before timeout');
}

function padToStoreSize(source, destination) {
  if (process.platform !== 'win32') {
    writeFileSync(destination, source);
    console.warn(
      `warning: ${destination} is not padded to 1080x1920 (only supported on Windows)`,
    );
    return;
  }

  const script = `
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile($env:PAD_SRC)
try {
  $dst = New-Object System.Drawing.Bitmap(1080, 1920, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  try {
    $g = [System.Drawing.Graphics]::FromImage($dst)
    try {
      $g.DrawImage($src, 0, 0, 1080, 1919)
      $row = New-Object System.Drawing.Rectangle(0, 1918, 1080, 1)
      $g.DrawImage($src, $row, $row, [System.Drawing.GraphicsUnit]::Pixel)
    } finally { $g.Dispose() }
    $dst.Save($env:PAD_DST, [System.Drawing.Imaging.ImageFormat]::Png)
  } finally { $dst.Dispose() }
} finally { $src.Dispose() }
`;

  execFileSync('powershell.exe', ['-NoProfile', '-Command', script], {
    env: { ...process.env, PAD_SRC: source, PAD_DST: destination },
    stdio: 'inherit',
  });
}

try {
  await send('Page.enable');
  await send('Runtime.enable');
  await send('Emulation.setDeviceMetricsOverride', {
    width: VIEWPORT.width,
    height: VIEWPORT.height,
    deviceScaleFactor: VIEWPORT.scale,
    mobile: true,
    screenWidth: VIEWPORT.width,
    screenHeight: VIEWPORT.height,
  });

  for (const shot of shots) {
    await send('Page.navigate', { url: `${BASE_URL}${shot.route}` });
    const state = await waitForApp();
    await new Promise((resolve) => setTimeout(resolve, 1500));

    const { data } = await send('Page.captureScreenshot', {
      format: 'png',
      fromSurface: true,
      captureBeyondViewport: false,
    });

    const destination = join(OUT_DIR, shot.file);
    const raw = `${destination}.raw.png`;
    writeFileSync(raw, Buffer.from(data, 'base64'));
    padToStoreSize(raw, destination);
    rmSync(raw, { force: true });
    console.log(`${shot.file}: ${state.title}`);
  }
} finally {
  await fetch(`http://127.0.0.1:${DEBUG_PORT}/json/close/${target.id}`);
  ws.close();
}
