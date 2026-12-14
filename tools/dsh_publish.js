'use strict';
/*
 * 用 GitHub Actions 云端出 ipa（不需要 Mac、不需要开发者账号）
 *
 * 用法：
 *   GITHUB_TOKEN=ghp_xxx node tools/dsh_publish.js [仓库名]
 *
 * 做的事：建仓库 → 逐个文件上传 → 触发 build-ipa → 轮询 → 下载产物 →
 *        解压出 DSWatermark-unsigned.ipa 放到工程上一级目录
 * Token 需要 repo + workflow 权限（fine-grained token 勾 Contents / Workflows / Actions 读写）
 */
const fs = require('fs');
const path = require('path');
const zp = require(path.resolve(__dirname, '../../../zip.js'));

const TOKEN = process.env.GITHUB_TOKEN || process.argv[3] || '';
const REPO = process.argv[2] || 'DSWatermark';
const ROOT = path.resolve(__dirname, '..');
const API = 'https://api.github.com';

if (!TOKEN) {
  console.error('缺少 token：GITHUB_TOKEN=xxx node tools/dsh_publish.js');
  process.exit(1);
}

async function api(pathname, opts = {}) {
  const res = await fetch(API + pathname, {
    method: opts.method || 'GET',
    headers: {
      Authorization: 'Bearer ' + TOKEN,
      Accept: 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
      'User-Agent': 'dsh-publish',
      ...(opts.body ? { 'Content-Type': 'application/json' } : {}),
    },
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  });
  const text = await res.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch (_) {}
  if (!res.ok) {
    const msg = (json && json.message) || text.slice(0, 300);
    const err = new Error(res.status + ' ' + pathname + ' -> ' + msg);
    err.status = res.status;
    throw err;
  }
  return json;
}

function collect(dir, base, acc) {
  for (const name of fs.readdirSync(dir)) {
    if (['build', '.git', 'node_modules'].includes(name)) continue;
    const full = path.join(dir, name);
    const rel = base ? base + '/' + name : name;
    const st = fs.statSync(full);
    if (st.isDirectory()) collect(full, rel, acc);
    else acc.push({ path: rel, data: fs.readFileSync(full) });
  }
  return acc;
}

const sleep = ms => new Promise(r => setTimeout(r, ms));

(async () => {
  // 先验 token 与权限，失败信息写清楚
  const probe = await fetch(API + '/user', {
    headers: { Authorization: 'Bearer ' + TOKEN, 'User-Agent': 'dsh-publish' },
  });
  if (!probe.ok) throw new Error('token 无效（HTTP ' + probe.status + '）');
  const me = await probe.json();
  const scopes = probe.headers.get('x-oauth-scopes') || '';
  const owner = me.login;
  console.log('==> 账号', owner);
  console.log('==> token 权限', scopes || '(fine-grained)');
  if (scopes && !scopes.includes('repo')) {
    throw new Error('这个 token 没有 repo 权限，重新生成时勾上 repo + workflow');
  }

  let repo;
  try {
    repo = await api('/repos/' + owner + '/' + REPO);
    console.log('==> 仓库已存在', repo.full_name);
  } catch (e) {
    if (e.status !== 404) throw e;
    repo = await api('/user/repos', {
      method: 'POST',
      body: { name: REPO, private: false, auto_init: false, description: 'Douyin watermark-free downloader (SwiftUI)' },
    });
    console.log('==> 已创建仓库', repo.full_name);
  }
  const branch = repo.default_branch || 'main';

  // 现有分支头（空仓库会 404/409）
  let parentSha = null;
  let baseTree = null;
  try {
    const ref = await api('/repos/' + owner + '/' + REPO + '/git/ref/heads/' + branch);
    parentSha = ref.object.sha;
    const commit = await api('/repos/' + owner + '/' + REPO + '/git/commits/' + parentSha);
    baseTree = commit.tree.sha;
  } catch (e) {
    // 空仓库：Git Data API 会 409，先用 Contents API 落一个初始提交
    console.log('==> 空仓库，先建初始提交');
    await api('/repos/' + owner + '/' + REPO + '/contents/.init', {
      method: 'PUT',
      body: { message: 'chore: init', content: Buffer.from('init\n').toString('base64') },
    });
    for (let i = 0; i < 10 && !parentSha; i++) {
      await sleep(1500);
      try {
        const ref = await api('/repos/' + owner + '/' + REPO + '/git/ref/heads/' + branch);
        parentSha = ref.object.sha;
        const commit = await api('/repos/' + owner + '/' + REPO + '/git/commits/' + parentSha);
        baseTree = commit.tree.sha;
      } catch (err) {
        console.log('   等待初始提交生效…');
      }
    }
    if (!parentSha) throw new Error('初始提交失败');
  }

  const files = collect(ROOT, '', []);
  console.log('==> 上传文件', files.length, '个');
  const tree = [];
  for (const f of files) {
    const blob = await api('/repos/' + owner + '/' + REPO + '/git/blobs', {
      method: 'POST',
      body: { content: f.data.toString('base64'), encoding: 'base64' },
    });
    tree.push({ path: f.path, mode: '100644', type: 'blob', sha: blob.sha });
    process.stdout.write('.');
  }
  console.log('');

  const newTree = await api('/repos/' + owner + '/' + REPO + '/git/trees', {
    method: 'POST',
    body: baseTree ? { base_tree: baseTree, tree } : { tree },
  });
  const commit = await api('/repos/' + owner + '/' + REPO + '/git/commits', {
    method: 'POST',
    body: { message: 'feat: DSWatermark 抖音去水印 iOS App', tree: newTree.sha, parents: parentSha ? [parentSha] : [] },
  });

  if (parentSha) {
    await api('/repos/' + owner + '/' + REPO + '/git/refs/heads/' + branch, {
      method: 'PATCH',
      body: { sha: commit.sha, force: true },
    });
  } else {
    await api('/repos/' + owner + '/' + REPO + '/git/refs', {
      method: 'POST',
      body: { ref: 'refs/heads/' + branch, sha: commit.sha },
    });
  }
  console.log('==> 已推送 commit', commit.sha.slice(0, 8));

  await sleep(3000);
  try {
    await api('/repos/' + owner + '/' + REPO + '/actions/workflows/build-ipa.yml/dispatches', {
      method: 'POST',
      body: { ref: branch },
    });
    console.log('==> 已手动触发 workflow');
  } catch (e) {
    console.log('==> 手动触发失败（可能 push 已自动触发）:', e.message);
  }

  console.log('==> 等待 Actions…');
  let run = null;
  for (let i = 0; i < 90; i++) {
    await sleep(10000);
    const runs = await api('/repos/' + owner + '/' + REPO + '/actions/runs?per_page=5');
    run = (runs.workflow_runs || []).find(r => r.name === 'build-ipa' || r.path.includes('build-ipa'));
    if (run && run.status !== 'queued') break;
    if (run) console.log('   ', run.status, run.conclusion || '');
  }
  if (!run) throw new Error('没有找到 workflow run');

  while (run.status !== 'completed') {
    await sleep(15000);
    run = await api('/repos/' + owner + '/' + REPO + '/actions/runs/' + run.id);
    console.log('   ', run.status, run.conclusion || '');
  }
  if (run.conclusion !== 'success') {
    console.error('!! 构建失败：' + run.html_url);
    process.exit(2);
  }
  console.log('==> 构建成功', run.html_url);

  const arts = await api('/repos/' + owner + '/' + REPO + '/actions/runs/' + run.id + '/artifacts');
  const art = (arts.artifacts || []).find(a => a.name.includes('ipa'));
  if (!art) throw new Error('没有产物');

  const dl = await fetch(art.archive_download_url, {
    headers: { Authorization: 'Bearer ' + TOKEN, 'User-Agent': 'dsh-publish' },
    redirect: 'manual',
  });
  let buf = null;
  if (dl.status >= 300 && dl.status < 400) {
    const loc = dl.headers.get('location');
    const r2 = await fetch(loc);
    buf = Buffer.from(await r2.arrayBuffer());
  } else {
    buf = Buffer.from(await dl.arrayBuffer());
  }

  const entries = zp.readZip(buf);
  const ipa = entries.find(e => e.name.endsWith('.ipa'));
  if (!ipa) throw new Error('产物里没有 .ipa');
  const out = path.resolve(ROOT, '..', 'DSWatermark-unsigned.ipa');
  fs.writeFileSync(out, zp.entryData(buf, ipa));
  console.log('==> 完成：' + out, (fs.statSync(out).size / 1024).toFixed(0) + ' KB');
})().catch(e => {
  console.error('!! ' + e.message);
  process.exit(1);
});
