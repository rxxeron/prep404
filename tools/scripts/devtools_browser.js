const { spawn } = require('child_process');
const http = require('http');
const fs = require('fs');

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

  console.log('1. Launching Chrome with Chrome DevTools Protocol...');
  const chrome = spawn(chromePath, [
    '--headless=new',
    '--remote-debugging-port=9222',
    `--user-data-dir=${userDataDir}`,
    '--remote-allow-origins=*',
    '--no-first-run',
    '--no-default-browser-check',
    'about:blank'
  ]);

  // wait 2s for startup
  await new Promise(r => setTimeout(r, 2000));

  try {
    const targets = await getJSON('http://127.0.0.1:9222/json');
    console.log('Targets:', targets.map(t => ({ id: t.id, title: t.title, url: t.url, type: t.type })));
    const pageTarget = targets.find(t => t.type === 'page');
    if (!pageTarget) throw new Error('No page target found');

    const client = new CDPClient(pageTarget.webSocketDebuggerUrl);
    await client.connect();
    console.log('2. Connected to Chrome DevTools CDP!');

    await client.send('Page.enable');
    await client.send('Runtime.enable');
    await client.send('DOM.enable');

    console.log('3. Navigating to https://eiinbd.blogspot.com/p/all.html ...');
    await client.send('Page.navigate', { url: 'https://eiinbd.blogspot.com/p/all.html' });

    // Wait for load
    await new Promise(r => setTimeout(r, 4000));

    // Capture screenshot
    console.log('4. Capturing screenshot via Chrome DevTools Page.captureScreenshot...');
    const ssRes = await client.send('Page.captureScreenshot', { format: 'png' });
    fs.writeFileSync('page_screenshot.png', Buffer.from(ssRes.data, 'base64'));
    console.log('Saved page_screenshot.png');

    // Evaluate in page context
    console.log('5. Inspecting DOM and page structure via Runtime.evaluate...');
    const evalRes = await client.send('Runtime.evaluate', {
      expression: `(() => {
        const title = document.title;
        const h1 = document.querySelector('h1')?.innerText || '';
        const postBody = document.querySelector('.post-body, .entry-content, article') || document.body;
        
        // Find all district links
        const districtLinks = [];
        const allLinks = Array.from(postBody.querySelectorAll('a'));
        for (const a of allLinks) {
          const text = a.innerText.trim();
          const href = a.href;
          if (text && href.includes('eiinbd.blogspot.com')) {
            districtLinks.push({ text, href });
          }
        }

        return {
          title,
          h1,
          totalLinks: allLinks.length,
          districtLinksCount: districtLinks.length,
          sampleLinks: districtLinks.slice(0, 15)
        };
      })()`,
      returnByValue: true
    });

    console.log('Page Inspection Result:');
    console.log(JSON.stringify(evalRes.result.value, null, 2));

    client.close();
  } finally {
    chrome.kill();
  }
}

run().catch(console.error);
