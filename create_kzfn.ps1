# create_kzfn.ps1
# Crée la structure du projet KZFN (Electron) et archive kzfn-launcher.zip
param()

$root = Join-Path (Get-Location) "kzfn-launcher"

Write-Host "Création du projet dans $root ..."

function Write-TextFile($path, $content) {
  $dir = Split-Path $path -Parent
  if (!(Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $content | Out-File -FilePath $path -Encoding UTF8 -Force
}

# package.json
$pkg = @'
{
  "name": "kzfn-launcher",
  "productName": "KZFN",
  "version": "0.1.0",
  "description": "KZFN - Launcher Windows pour versions locales de Fortnite",
  "main": "src/main.js",
  "scripts": {
    "start": "electron .",
    "pack": "electron-builder --dir",
    "dist": "electron-builder"
  },
  "author": "",
  "license": "MIT",
  "dependencies": {
    "adm-zip": "^0.5.9",
    "electron-store": "^8.1.0",
    "fs-extra": "^11.1.1"
  },
  "devDependencies": {
    "electron": "^26.0.0",
    "electron-builder": "^24.5.0"
  },
  "build": {
    "appId": "com.kzfn.launcher",
    "productName": "KZFN",
    "directories": {
      "buildResources": "assets"
    },
    "win": {
      "target": [
        "nsis"
      ],
      "icon": "assets/icon.ico"
    },
    "nsis": {
      "oneClick": false,
      "perMachine": false,
      "allowToChangeInstallationDirectory": true,
      "createDesktopShortcut": "true",
      "createStartMenuShortcut": "true",
      "artifactName": "${productName}-Setup-${version}.${ext}"
    }
  }
}
'@

Write-TextFile (Join-Path $root "package.json") $pkg

# src/main.js
$mainjs = @'
const { app, BrowserWindow, ipcMain, dialog } = require("electron");
const path = require("path");
const fs = require("fs-extra");
const AdmZip = require("adm-zip");
const { execFile } = require("child_process");

const VERSIONS_DIR = path.join(app.getPath("userData"), "versions");
fs.ensureDirSync(VERSIONS_DIR);

function createWindow() {
  const win = new BrowserWindow({
    width: 1000,
    height: 700,
    webPreferences: {
      preload: path.join(__dirname, "preload.js"),
      contextIsolation: true
    }
  });
  win.loadFile(path.join(__dirname, "renderer", "index.html"));
}

app.whenReady().then(createWindow);

function looksLikeFortniteRoot(folderPath) {
  try {
    const hasGame = fs.existsSync(path.join(folderPath, "FortniteGame"));
    const hasEngine = fs.existsSync(path.join(folderPath, "Engine")) || fs.existsSync(path.join(folderPath, "FortniteEngine"));
    const name = path.basename(folderPath).toLowerCase();
    const selfIsGame = name.includes("fortnitegame");
    const selfIsEngine = name.includes("engine") || name.includes("fortniteengine");
    return hasGame || hasEngine || selfIsGame || selfIsEngine;
  } catch (e) {
    return false;
  }
}

async function findExeCandidates(folder) {
  const candidates = [];
  async function walk(dir, depth = 0) {
    if (depth > 6) return;
    const items = await fs.readdir(dir).catch(()=>[]);
    for (const it of items) {
      const p = path.join(dir, it);
      const st = await fs.stat(p).catch(()=>null);
      if (!st) continue;
      if (st.isDirectory()) await walk(p, depth + 1);
      else if (st.isFile() && it.toLowerCase().endsWith(".exe")) {
        const lower = it.toLowerCase();
        if (lower.includes("fortnite") || lower.includes("launcher") || lower.includes("win64") || lower.includes("client")) {
          candidates.push(p);
        } else {
          candidates.push(p);
        }
      }
    }
  }
  await walk(folder, 0);
  return candidates;
}

ipcMain.handle("import-fortnite-version", async () => {
  const res = await dialog.showOpenDialog({
    title: "Importer version Fortnite (sélectionne le dossier racine du jeu)",
    properties: ["openDirectory"]
  });
  if (res.canceled || !res.filePaths || res.filePaths.length === 0) return { canceled: true };
  const folder = res.filePaths[0];
  const candidates = await findExeCandidates(folder);
  return { canceled: false, folder, candidates };
});
'@

Write-TextFile (Join-Path $root "src/main.js") $mainjs
