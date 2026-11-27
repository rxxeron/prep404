const { spawn } = require('child_process');
const http = require('http');

async function getJSON(url) {
  return new Promise((resolve, reject) => {
    http.get(url, res => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => resolve(JSON.parse(data)));
    }).on('error', reject);
  });
}

class CDPClient {
  constructor(wsUrl) {
    this.wsUrl = wsUrl;
    this.ws = null;
    this.msgId = 1;
    this.callbacks = new Map();
    this.networkEvents = [];
  }

  async connect() {
    return new Promise((resolve, reject) => {
      this.ws = new WebSocket(this.wsUrl);
      this.ws.onopen = () => resolve();
      this.ws.onerror = err => reject(err);
      this.ws.onmessage = evt => {
        const msg = JSON.parse(evt.data);
        if (msg.id && this.callbacks.has(msg.id)) {
          const { resolve, reject } = this.callbacks.get(msg.id);
          this.callbacks.delete(msg.id);
          if (msg.error) reject(new Error(msg.error.message));
          else resolve(msg.result);
        } else if (msg.method) {
          if (msg.method.startsWith('Network.')) {
            this.networkEvents.push(msg);
          }
        }
      };
    });
  }

  async send(method, params = {}) {
    const id = this.msgId++;
    return new Promise((resolve, reject) => {
      this.callbacks.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }

  close() {
    if (this.ws) this.ws.close();
  }
}

async function run() {
  const chromePath = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
  const userDataDir = 'C:\\Users\\User\\AppData\\Local\\Temp\\chrome_cdp_profile_' + Date.now();

  const chrome = spawn(chromePath, [
    '--headless=new',
    '--remote-debugging-port=9222',
    `--user-data-dir=${userDataDir}`,
    '--remote-allow-origins=*',
    '--no-first-run',
    '--no-default-browser-check',
    'about:blank'
  ]);

  await new Promise(r => setTimeout(r, 2000));

  try {
    const targets = await getJSON('http://127.0.0.1:9222/json');
    const pageTarget = targets.find(t => t.type === 'page');
    const client = new CDPClient(pageTarget.webSocketDebuggerUrl);
    await client.connect();

    await client.send('Page.enable');
    await client.send('Runtime.enable');
    await client.send('Network.enable');

    console.log('Navigating to live BANBEIS search portal...');
    await client.send('Page.navigate', { url: 'https://institute-search.ieims.banbeis.gov.bd/' });
    await new Promise(r => setTimeout(r, 3000));

    // Type EIIN 107975 (Dhaka City College) into the input
    console.log('Filling EIIN 107975...');
    await client.send('Runtime.evaluate', {
      expression: `(() => {
        const input = document.querySelector('input[placeholder*="EIIN"]');
        if (input) {
          // Native value setter for React
          const nativeInputValueSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
          nativeInputValueSetter.call(input, '107975');
          input.dispatchEvent(new Event('input', { bubbles: true }));
          input.dispatchEvent(new Event('change', { bubbles: true }));
          return true;
        }
        return false;
      })()`
    });

    await new Promise(r => setTimeout(r, 1000));

    // Click submit button
    console.log('Clicking Search button...');
    await client.send('Runtime.evaluate', {
      expression: `(() => {
        const btn = document.querySelector('button[type="submit"]');
        if (btn) {
          btn.click();
          return true;
        }
        return false;
      })()`
    });

    // Wait for response
    await new Promise(r => setTimeout(r, 4000));

    // Inspect results on page
    const pageResults = await client.send('Runtime.evaluate', {
      expression: `(() => {
        return {
          currentUrl: window.location.href,
          text: document.body.innerText.slice(0, 1500)
        };
      })()`,
      returnByValue: true
    });

    console.log('Live Search Result from Govt Portal:');
    console.log(pageResults.result.value.text);

    // Look at the network requests for the search call
    console.log('\nSearch Network Requests:');
    const searchReqs = client.networkEvents
      .filter(e => e.method === 'Network.requestWillBeSent' && !e.params.request.url.includes('.js') && !e.params.request.url.includes('.css') && !e.params.request.url.includes('.svg') && !e.params.request.url.includes('.webp'))
      .map(e => ({ url: e.params.request.url, method: e.params.request.method }));
    console.log(JSON.stringify(searchReqs, null, 2));

    client.close();
  } finally {
    chrome.kill();
  }
}

run().catch(console.error);
