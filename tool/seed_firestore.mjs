#!/usr/bin/env node
/**
 * Seeds the global `recipes` (50) and `substitutions` (26) catalogs into
 * Cloud Firestore (`soframobil-4cea8`) using a Firebase Admin Service Account key.
 *
 * Usage:
 *   $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\path\to\soframobil-4cea8-firebase-adminsdk-....json"
 *   node tool/seed_firestore.mjs
 *
 * Or pass the key path directly:
 *   node tool/seed_firestore.mjs "C:\path\to\soframobil-4cea8-firebase-adminsdk-....json"
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const SEED_FILE = path.join(__dirname, 'catalog_seed.json');
const DEFAULT_PROJECT_ID = 'soframobil-4cea8';

function base64Url(input) {
  const buf = Buffer.isBuffer(input) ? input : Buffer.from(input, 'utf8');
  return buf
    .toString('base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');
}

function toFirestoreValue(value) {
  if (value === null || value === undefined) {
    return { nullValue: null };
  }
  if (typeof value === 'boolean') {
    return { booleanValue: value };
  }
  if (typeof value === 'number') {
    if (Number.isInteger(value)) {
      return { integerValue: String(value) };
    }
    return { doubleValue: value };
  }
  if (typeof value === 'string') {
    return { stringValue: value };
  }
  if (Array.isArray(value)) {
    return {
      arrayValue: {
        values: value.map(toFirestoreValue),
      },
    };
  }
  if (typeof value === 'object') {
    const fields = {};
    for (const [k, v] of Object.entries(value)) {
      if (v !== undefined) {
        fields[k] = toFirestoreValue(v);
      }
    }
    return { mapValue: { fields } };
  }
  throw new Error(`Unsupported value type: ${typeof value}`);
}

function toFirestoreFields(obj) {
  const fields = {};
  for (const [k, v] of Object.entries(obj)) {
    if (v !== undefined) {
      fields[k] = toFirestoreValue(v);
    }
  }
  return fields;
}

async function getAccessToken(sa) {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64Url(
    JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/datastore',
      aud: sa.token_uri || 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );

  const unsignedJwt = `${header}.${claim}`;
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(unsignedJwt);
  const signature = base64Url(signer.sign(sa.private_key));
  const assertion = `${unsignedJwt}.${signature}`;

  const res = await fetch(sa.token_uri || 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });

  if (!res.ok) {
    const text = await res.text();
    throw new Error(`OAuth token exchange failed (${res.status}): ${text}`);
  }
  const data = await res.json();
  return data.access_token;
}

async function main() {
  const keyPath = process.argv[2] || process.env.GOOGLE_APPLICATION_CREDENTIALS;
  if (!keyPath || !fs.existsSync(keyPath)) {
    console.error(
      'HATA: Firebase Service Account JSON dosyasi bulunamadi.\n' +
        'Kullanim:\n' +
        '  node tool/seed_firestore.mjs "C:\\yol\\soframobil-4cea8-firebase-adminsdk-xxxx.json"\n' +
        'veya:\n' +
        '  $env:GOOGLE_APPLICATION_CREDENTIALS="C:\\yol\\key.json"; node tool/seed_firestore.mjs',
    );
    process.exit(1);
  }

  const sa = JSON.parse(fs.readFileSync(keyPath, 'utf8'));
  const projectId = sa.project_id || DEFAULT_PROJECT_ID;
  const seed = JSON.parse(fs.readFileSync(SEED_FILE, 'utf8'));

  const recipeEntries = Object.entries(seed.recipes || {});
  const subEntries = Object.entries(seed.substitutions || {});
  console.log(
    `Proje: ${projectId} | ${recipeEntries.length} tarif + ${subEntries.length} ikame kurali yukleniyor...`,
  );

  const accessToken = await getAccessToken(sa);
  const dbPath = `projects/${projectId}/databases/(default)/documents`;

  const writes = [];
  for (const [docId, docData] of recipeEntries) {
    writes.push({
      update: {
        name: `${dbPath}/recipes/${docId}`,
        fields: toFirestoreFields(docData),
      },
    });
  }
  for (const [docId, docData] of subEntries) {
    writes.push({
      update: {
        name: `${dbPath}/substitutions/${docId}`,
        fields: toFirestoreFields(docData),
      },
    });
  }

  const commitUrl = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:commit`;
  const res = await fetch(commitUrl, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ writes }),
  });

  if (!res.ok) {
    const text = await res.text();
    throw new Error(`Firestore commit failed (${res.status}): ${text}`);
  }

  const result = await res.json();
  console.log(
    `BASARILI! Toplam ${result.writeResults?.length ?? writes.length} dokuman (${recipeEntries.length} tarif + ${subEntries.length} ikame) Firestore'a yuklendi.`,
  );
}

main().catch((err) => {
  console.error(err.message || err);
  process.exit(1);
});
