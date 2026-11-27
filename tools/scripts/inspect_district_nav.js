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

    console.log('Navigating to BAGERHAT district page...');
    await client.send('Page.navigate', { url: 'https://eiinbd.blogspot.com/search/label/BAGERHAT' });
    await new Promise(r => setTimeout(r, 4000));

    const districtPosts = await client.send('Runtime.evaluate', {
      expression: `(() => {
        const posts = [];
        const titles = document.querySelectorAll('.post-title, h3.entry-title, h2.date-header + div .post');
        const postHeaders = document.querySelectorAll('.post-title a, h3.entry-title a, h2.entry-title a');
        postHeaders.forEach(a => {
          posts.push({ title: a.innerText.trim(), href: a.href });
        });
        return {
          totalPosts: posts.length,
          posts: posts
        };
      })()`,
      returnByValue: true
    });
    console.log('Posts found under BAGERHAT label:', JSON.stringify(districtPosts.result.value, null, 2));

    if (districtPosts.result.value.posts.length > 0) {
      const firstPostUrl = districtPosts.result.value.posts[0].href;
      console.log('Navigating to post:', firstPostUrl);
      await client.send('Page.navigate', { url: firstPostUrl });
      await new Promise(r => setTimeout(r, 4000));

      // Inspect table in this post
      const tableData = await client.send('Runtime.evaluate', {
        expression: `(() => {
          const title = document.querySelector('.post-title, h1, h2')?.innerText?.trim();
          const tables = Array.from(document.querySelectorAll('table'));
          const extractedTables = [];

          tables.forEach((tbl, tIdx) => {
            const rows = Array.from(tbl.querySelectorAll('tr'));
            const rowData = rows.map(tr => {
              return Array.from(tr.querySelectorAll('th, td')).map(td => td.innerText.trim().replace(/\\s+/g, ' '));
            });
            extractedTables.push({
              tableIndex: tIdx,
              rowCount: rows.length,
              sampleRows: rowData.slice(0, 10)
            });
          });

          return {
            title,
            tableCount: tables.length,
            extractedTables
          };
        })()`,
        returnByValue: true
      });

      console.log('Inspected Post Content via Chrome DevTools:');
      console.log(JSON.stringify(tableData.result.value, null, 2));
    }

    client.close();
  } finally {
    chrome.kill();
  }
}

run().catch(console.error);
