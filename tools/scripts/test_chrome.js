const { spawn } = require('child_process');
const http = require('http');

const chromePath = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const userDataDir = 'C:\\Users\\User\\AppData\\Local\\Temp\\chrome_cdp_profile_' + Date.now();

console.log('Launching Chrome...');
const chrome = spawn(chromePath, [
  '--headless=new',
  '--remote-debugging-port=9222',
  `--user-data-dir=${userDataDir}`,
  '--remote-allow-origins=*',
  '--no-first-run',
  '--no-default-browser-check',
  'https://eiinbd.blogspot.com/p/all.html'
], {
  detached: false
});

chrome.stdout.on('data', d => console.log('stdout:', d.toString()));
chrome.stderr.on('data', d => console.log('stderr:', d.toString()));
chrome.on('exit', code => console.log('Chrome exited with code:', code));

setTimeout(() => {
  console.log('Testing CDP endpoint...');
  http.get('http://127.0.0.1:9222/json/version', res => {
    let raw = '';
    res.on('data', chunk => raw += chunk);
    res.on('end', () => {
      console.log('CDP Version info:', raw);
      chrome.kill();
      process.exit(0);
    });
  }).on('error', err => {
    console.error('CDP Error:', err.message);
    chrome.kill();
    process.exit(1);
  });
}, 3000);
