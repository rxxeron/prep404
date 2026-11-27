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
    this.events = [];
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
          this.events.push(msg);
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

  console.log('1. Launching Chrome...');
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

    console.log('2. Navigating to https://institute-search.ieims.banbeis.gov.bd/ ...');
    await client.send('Page.navigate', { url: 'https://institute-search.ieims.banbeis.gov.bd/' });

    await new Promise(r => setTimeout(r, 4000));

    // Inspect page DOM
    const domInfo = await client.send('Runtime.evaluate', {
      expression: `(() => {
        const inputs = Array.from(document.querySelectorAll('input, select, button')).map(el => ({
          tag: el.tagName,
          type: el.type,
          placeholder: el.placeholder,
          name: el.name,
          id: el.id,
          className: el.className,
          text: el.innerText
        }));
        return {
          title: document.title,
          inputs: inputs,
          bodyText: document.body.innerText.slice(0, 500)
        };
      })()`,
      returnByValue: true
    });

    console.log('DOM info:', JSON.stringify(domInfo.result.value, null, 2));

    // Print all network requests made so far
    console.log('\nNetwork requests captured:');
    const reqs = client.events
      .filter(e => e.method === 'Network.requestWillBeSent')
      .map(e => e.params.request.url);
    reqs.forEach(u => console.log('  ', u));

    client.close();
  } finally {
    chrome.kill();
  }
}

run().catch(console.error);
