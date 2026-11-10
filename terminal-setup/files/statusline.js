// Claude Code status line (5줄)
//  1: 모델 | effort | thinking | 버전 | 사용자 | 세션 이름
//  2: 비용 | 추가/삭제 줄 | 경과 시간 | 컨텍스트(CW) | 캐시 적중률
//  3: 5시간 / 7일 사용량 (+ 기타 한도)
//  4: 호스트 | 프로젝트 | 현재 경로
//  5: git 브랜치 | 상태
const os = require('os');
const { execFileSync } = require('child_process');

let raw = '';
process.stdin.on('data', (c) => (raw += c));
process.stdin.on('end', () => {
  let d = {};
  try { d = JSON.parse(raw); } catch {}

  const E = (n) => `\x1b[${n}m`;
  const C = {
    r: E(0), b: E(1), dim: E(2),
    red: E(31), green: E(32), yellow: E(33), blue: E(34), magenta: E(35), cyan: E(36),
    pink: E('38;5;205'), orange: E('38;5;208'), gray: E('38;5;244'),
  };
  const SEP = ` ${C.gray}|${C.r} `;
  const pctColor = (p) => (p >= 80 ? C.red : p >= 50 ? C.yellow : C.green);

  const bar = (p, w = 10) => {
    const n = Math.max(0, Math.min(w, Math.round((p / 100) * w)));
    return '█'.repeat(n) + `${C.dim}${'░'.repeat(w - n)}${C.r}`;
  };
  const dur = (ms) => {
    if (!(ms > 0)) return '0m';
    const m = Math.floor(ms / 60000), dd = Math.floor(m / 1440), h = Math.floor((m % 1440) / 60), mm = m % 60;
    return dd > 0 ? `${dd}d${h}h` : h > 0 ? `${h}h${mm}m` : `${mm}m`;
  };
  const until = (t) => {
    if (!t) return '-';
    const ms = (typeof t === 'number' ? (t < 1e12 ? t * 1000 : t) : Date.parse(t)) - Date.now();
    return ms > 0 ? dur(ms) : '-';
  };
  const tok = (n) => (n >= 1e6 ? `${(n / 1e6).toFixed(1)}M` : n >= 1e3 ? `${Math.round(n / 1e3)}K` : `${n ?? 0}`);
  const trunc = (s, n) => ([...s].length > n ? [...s].slice(0, n - 1).join('') + '…' : s);

  const lines = [];

  // ── 1줄: 모델 / effort / thinking / 버전 / 사용자 / 세션 이름
  {
    const p = [`🤖 ${C.b}${d.model?.display_name ?? 'Claude'}${C.r}`];
    if (d.effort?.level) p.push(`🧠 ${C.magenta}${d.effort.level}${C.r}`);
    if (d.thinking?.enabled) p.push('💭');
    if (d.fast_mode) p.push(`${C.yellow}⚡fast${C.r}`);
    if (d.version) p.push(`v${d.version}`);
    // git 사용자명 (현재 폴더의 저장소 설정 → 전역 설정 순), 없으면 Windows 계정명
    let user = '';
    try {
      user = execFileSync('git', ['-C', d.workspace?.current_dir ?? d.cwd ?? process.cwd(), 'config', 'user.name'],
        { encoding: 'utf8', timeout: 1000, stdio: ['ignore', 'pipe', 'ignore'] }).trim();
    } catch {}
    p.push(`👤 ${C.cyan}${user || os.userInfo().username}${C.r}`);
    if (d.session_name) p.push(`📝 ${C.pink}${trunc(d.session_name, 28)}${C.r}`);
    lines.push(p.join(SEP));
  }

  // ── 2줄: 비용 / 변경 줄 / 시간 / 컨텍스트 / 캐시
  {
    const c = d.cost ?? {};
    const p = [
      `💰 ${C.yellow}$${(c.total_cost_usd ?? 0).toFixed(2)}${C.r}`,
      `✎${C.green}+${c.total_lines_added ?? 0}${C.r}/${C.red}-${c.total_lines_removed ?? 0}${C.r}`,
      `⏱ ${C.cyan}${dur(c.total_duration_ms)}${C.r}`,
    ];
    const cw = d.context_window;
    if (cw?.used_percentage != null) {
      const pc = Math.round(cw.used_percentage);
      p.push(`CW ${pctColor(pc)}${bar(pc)}${C.r} ${pctColor(pc)}${pc}%${C.r} ${C.gray}${tok(cw.total_input_tokens)}/${tok(cw.context_window_size)}${C.r}`);
    }
    if (d.prompt_cache?.hit_ratio != null) {
      const h = Math.round(d.prompt_cache.hit_ratio * 100);
      const col = h >= 80 ? C.green : h >= 50 ? C.yellow : C.red;
      p.push(`♻️${col}${h}%${C.r}`);
    }
    lines.push(p.join(SEP));
  }

  // ── 3줄: 사용량 한도
  {
    const rl = d.rate_limits ?? {};
    const LABEL = { five_hour: '5H', seven_day: '7D' };
    const p = [];
    const limit = (label, r) => {
      if (!r || r.used_percentage == null) return `${C.dim}${label} --${C.r}`;
      const pc = Math.round(r.used_percentage);
      return `${label} ${pctColor(pc)}${bar(pc)}${C.r} ${pctColor(pc)}${pc}%${C.r} ${C.gray}↻${until(r.resets_at)}${C.r}`;
    };
    p.push(limit('5H', rl.five_hour), limit('7D', rl.seven_day));
    // 모델별 주간 한도 등 추가 항목이 오면 짧게 표시 (예: seven_day_opus → OPUS 11%)
    for (const [k, r] of Object.entries(rl)) {
      if (LABEL[k] || !r || r.used_percentage == null) continue;
      const name = k.replace(/^seven_day_?/, '').replace(/^five_hour_?/, '5h ').toUpperCase() || k;
      const pc = Math.round(r.used_percentage);
      p.push(`${name} ${pctColor(pc)}${pc}%${C.r}`);
    }
    lines.push(p.join(SEP));
  }

  // ── 4줄: 호스트 / 프로젝트 / 경로
  const cwd = d.workspace?.current_dir ?? d.cwd ?? process.cwd();
  {
    const proj = d.workspace?.project_dir ?? cwd;
    const home = os.homedir();
    let shown = cwd.toLowerCase().startsWith(home.toLowerCase()) ? '~' + cwd.slice(home.length) : cwd;
    shown = shown.replace(/\\/g, '/');
    lines.push([
      `💻 ${os.hostname()}`,
      `📁 ${C.b}${C.blue}${proj.split(/[\\/]/).filter(Boolean).pop()}${C.r}`,
      `📂 ${C.gray}${shown}${C.r}`,
    ].join(SEP));
  }

  // ── 5줄: git
  try {
    const git = (...a) => execFileSync('git', ['-C', cwd, ...a], { encoding: 'utf8', timeout: 1500, stdio: ['ignore', 'pipe', 'ignore'] });
    const out = git('status', '--porcelain=v1', '--branch');
    const [head, ...files] = out.split('\n').filter(Boolean);
    let branch = head.replace(/^## /, '').replace(/\.\.\..*$/, '').replace(/^No commits yet on /, '');
    const ahead = /ahead (\d+)/.exec(head)?.[1], behind = /behind (\d+)/.exec(head)?.[1];
    let staged = 0, modified = 0, untracked = 0;
    for (const f of files) {
      if (f.startsWith('??')) { untracked++; continue; }
      if (f[0] !== ' ') staged++;
      if (f[1] !== ' ') modified++;
    }
    const st = [];
    if (behind) st.push(`${C.cyan}⇣${behind}${C.r}`);
    if (ahead) st.push(`${C.cyan}⇡${ahead}${C.r}`);
    if (staged) st.push(`${C.green}+${staged}${C.r}`);
    if (modified) st.push(`${C.orange}!${modified}${C.r}`);
    if (untracked) st.push(`${C.gray}?${untracked}${C.r}`);
    lines.push(`🌿 ${C.b}${C.green}${branch}${C.r}` + SEP + (st.length ? st.join('') : `${C.green}✔${C.r}`));
  } catch {}

  process.stdout.write(lines.join('\n'));
});
