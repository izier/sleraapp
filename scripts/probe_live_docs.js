const fs = require('fs');
const path = require('path');
const https = require('https');

const userProfile = process.env.USERPROFILE || process.env.HOME || '';
const tokenFile = path.join(userProfile, '.config', 'configstore', 'firebase-tools.json');
const conf = JSON.parse(fs.readFileSync(tokenFile, 'utf8'));
const token = conf.tokens.access_token;
const project = 'sleraapp';

function getDoc(collection, docId) {
  return new Promise((resolve, reject) => {
    const url = 'https://firestore.googleapis.com/v1/projects/' + project + '/databases/(default)/documents/' + collection + '/' + docId;
    const req = https.request(url, {
      method: 'GET',
      headers: {
        'Authorization': 'Bearer ' + token,
        'Accept': 'application/json'
      }
    }, res => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        try {
          resolve(JSON.parse(data));
        } catch (e) {
          reject(e);
        }
      });
    });
    req.on('error', reject);
    req.end();
  });
}

function unwrapValue(val) {
  if (!val) return null;
  if ('stringValue' in val) return val.stringValue;
  if ('integerValue' in val) return parseInt(val.integerValue, 10);
  if ('doubleValue' in val) return parseFloat(val.doubleValue);
  if ('booleanValue' in val) return val.booleanValue;
  if ('timestampValue' in val) return val.timestampValue;
  if ('nullValue' in val) return null;
  if ('mapValue' in val) {
    const res = {};
    for (const [k, v] of Object.entries(val.mapValue.fields || {})) {
      res[k] = unwrapValue(v);
    }
    return res;
  }
  if ('arrayValue' in val) {
    return (val.arrayValue.values || []).map(unwrapValue);
  }
  return val;
}

function unwrapDoc(doc) {
  const fields = doc.fields || {};
  const res = {};
  for (const [k, v] of Object.entries(fields)) {
    res[k] = unwrapValue(v);
  }
  return res;
}

async function run() {
  const price = await getDoc('ingredient_price_index', 'id_bali_andaliman');
  console.log('=== LIVE FIRESTORE: ingredient_price_index/id_bali_andaliman ===');
  console.log(JSON.stringify(unwrapDoc(price), null, 2));

  const ing = await getDoc('ingredients', 'andaliman');
  console.log('\n=== LIVE FIRESTORE: ingredients/andaliman ===');
  console.log(JSON.stringify(unwrapDoc(ing), null, 2));
}

run().catch(console.error);
