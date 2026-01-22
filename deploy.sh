#!/bin/bash
# 姻缘测算网站 - 一键部署脚本
# 在云服务器上运行此脚本即可自动部署

echo "💕 开始部署姻缘测算网站..."
echo ""

# 更新系统
echo "📦 更新系统包..."
apt update -y

# 安装 Node.js 18
echo "📦 安装 Node.js..."
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt install -y nodejs

# 安装 PM2 进程管理器
echo "📦 安装 PM2..."
npm install -g pm2

# 安装 Nginx
echo "📦 安装 Nginx..."
apt install -y nginx

# 创建项目目录
echo "📁 创建项目目录..."
mkdir -p /var/www/yuanyuan
cd /var/www/yuanyuan

# 创建 package.json
cat > package.json << 'EOF'
{
  "name": "yuanyuan-fortune",
  "version": "1.0.0",
  "main": "server.js",
  "scripts": {
    "start": "node server.js"
  },
  "dependencies": {
    "express": "^4.18.2"
  }
}
EOF

# 创建服务器文件
cat > server.js << 'SERVEREOF'
const express = require('express');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = 3000;

// ========== 管理员密码 - 请修改！ ==========
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'YourSecretPassword123';
// ==========================================

const DATA_FILE = path.join(__dirname, 'data', 'records.json');

if (!fs.existsSync(path.join(__dirname, 'data'))) {
    fs.mkdirSync(path.join(__dirname, 'data'));
}
if (!fs.existsSync(DATA_FILE)) {
    fs.writeFileSync(DATA_FILE, '[]', 'utf8');
}

app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

function verifyAdmin(req, res, next) {
    const password = req.headers['x-admin-password'] || req.query.password;
    if (password === ADMIN_PASSWORD) {
        next();
    } else {
        res.status(403).json({ error: '密码错误' });
    }
}

app.post('/api/submit', (req, res) => {
    try {
        const { name1, gender1, birthday1, name2, gender2, birthday2, score } = req.body;
        if (!name1 || !name2) return res.status(400).json({ error: '请填写完整信息' });
        
        let records = [];
        try { records = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')); } catch (e) { records = []; }
        
        const ip = req.headers['x-forwarded-for'] || req.headers['x-real-ip'] || req.ip;
        const record = {
            id: Date.now(),
            name1, gender1: gender1 || '未知', birthday1: birthday1 || '未知',
            name2, gender2: gender2 || '未知', birthday2: birthday2 || '未知',
            score, ip,
            time: new Date().toLocaleString('zh-CN', { timeZone: 'Asia/Shanghai' })
        };
        
        records.unshift(record);
        if (records.length > 1000) records = records.slice(0, 1000);
        fs.writeFileSync(DATA_FILE, JSON.stringify(records, null, 2), 'utf8');
        
        console.log(`📝 ${name1} ❤️ ${name2} = ${score}%`);
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ error: '服务器错误' });
    }
});

app.post('/api/verify', (req, res) => {
    if (req.body.password === ADMIN_PASSWORD) {
        res.json({ success: true });
    } else {
        res.status(403).json({ error: '密码错误' });
    }
});

app.get('/api/records', verifyAdmin, (req, res) => {
    try {
        res.json(JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')));
    } catch (e) { res.json([]); }
});

app.delete('/api/records', verifyAdmin, (req, res) => {
    fs.writeFileSync(DATA_FILE, '[]', 'utf8');
    res.json({ success: true });
});

app.get('/admin', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'admin.html'));
});

app.listen(PORT, '127.0.0.1', () => {
    console.log(`💕 姻缘测算服务器运行在端口 ${PORT}`);
});
SERVEREOF

# 创建 public 目录
mkdir -p public

# 创建前端页面
cat > public/index.html << 'HTMLEOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>💕 姻缘测算 💕</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>
    <div class="container">
        <h1>💕 姻缘测算 💕</h1>
        <p class="subtitle">测一测你们的缘分指数</p>
        <div class="form-card" id="formCard">
            <div class="person-section">
                <div class="section-title">👤 第一个人</div>
                <div class="input-row">
                    <div class="input-group"><label>姓名</label><input type="text" id="name1" placeholder="请输入姓名" maxlength="20"></div>
                    <div class="input-group small"><label>性别</label><select id="gender1"><option value="男">男</option><option value="女">女</option></select></div>
                </div>
                <div class="input-group"><label>生日</label><input type="date" id="birthday1"></div>
            </div>
            <div class="heart-divider">❤️</div>
            <div class="person-section">
                <div class="section-title">👤 第二个人</div>
                <div class="input-row">
                    <div class="input-group"><label>姓名</label><input type="text" id="name2" placeholder="请输入姓名" maxlength="20"></div>
                    <div class="input-group small"><label>性别</label><select id="gender2"><option value="女">女</option><option value="男">男</option></select></div>
                </div>
                <div class="input-group"><label>生日</label><input type="date" id="birthday2"></div>
            </div>
            <button onclick="calculate()">开始测算 ✨</button>
        </div>
        <div id="result" class="result-card" style="display:none;">
            <div class="result-header"><span id="resultNames"></span></div>
            <div class="score-container"><div class="score-circle"><span id="scoreValue">0</span><span class="percent">%</span></div></div>
            <div id="resultText" class="result-text"></div>
            <div id="resultDetail" class="result-detail"></div>
            <button class="retry-btn" onclick="retry()">再测一次 🔄</button>
        </div>
        <p class="footer-text">💝 愿天下有情人终成眷属 💝</p>
    </div>
    <script src="script.js"></script>
</body>
</html>
HTMLEOF

# 创建样式文件
cat > public/style.css << 'CSSEOF'
*{margin:0;padding:0;box-sizing:border-box}
body{min-height:100vh;background:linear-gradient(135deg,#ff9a9e 0%,#fecfef 50%,#fecfef 100%);font-family:-apple-system,BlinkMacSystemFont,'Segoe UI','Microsoft YaHei',sans-serif;display:flex;justify-content:center;align-items:center;padding:20px}
.container{width:100%;max-width:420px;text-align:center}
h1{color:#e84a5f;font-size:2.2rem;margin-bottom:8px;animation:pulse 2s infinite}
@keyframes pulse{0%,100%{transform:scale(1)}50%{transform:scale(1.03)}}
.subtitle{color:#666;font-size:1rem;margin-bottom:25px}
.form-card,.result-card{background:rgba(255,255,255,0.95);border-radius:20px;padding:30px 25px;box-shadow:0 15px 50px rgba(0,0,0,0.15)}
.person-section{background:#fff5f5;border-radius:15px;padding:20px;margin-bottom:15px}
.section-title{color:#e84a5f;font-weight:bold;font-size:1.1rem;margin-bottom:15px;text-align:left}
.input-row{display:flex;gap:10px}
.input-group{flex:1;margin-bottom:12px;text-align:left}
.input-group.small{flex:0 0 80px}
.input-group label{display:block;color:#888;font-size:0.85rem;margin-bottom:6px}
.input-group input,.input-group select{width:100%;padding:12px 15px;border:2px solid #ffd1d1;border-radius:10px;font-size:1rem;outline:none;transition:all 0.3s;background:#fff}
.input-group input:focus,.input-group select:focus{border-color:#e84a5f;box-shadow:0 0 10px rgba(232,74,95,0.2)}
.heart-divider{font-size:1.8rem;margin:15px 0;animation:heartbeat 1s infinite}
@keyframes heartbeat{0%,100%{transform:scale(1)}50%{transform:scale(1.2)}}
button{width:100%;padding:16px;background:linear-gradient(135deg,#e84a5f 0%,#ff6b6b 100%);color:#fff;border:none;border-radius:50px;font-size:1.15rem;font-weight:bold;cursor:pointer;transition:all 0.3s;margin-top:10px}
button:hover{transform:translateY(-2px);box-shadow:0 8px 25px rgba(232,74,95,0.4)}
.result-card{animation:fadeIn 0.5s}
@keyframes fadeIn{from{opacity:0;transform:translateY(20px)}to{opacity:1;transform:translateY(0)}}
.result-header{font-size:1.2rem;color:#e84a5f;margin-bottom:20px;font-weight:bold}
.score-container{margin:25px 0}
.score-circle{width:140px;height:140px;border-radius:50%;background:linear-gradient(135deg,#ff9a9e 0%,#e84a5f 100%);display:inline-flex;justify-content:center;align-items:center;box-shadow:0 10px 35px rgba(232,74,95,0.4);animation:scoreAppear 0.8s ease-out}
@keyframes scoreAppear{from{transform:scale(0) rotate(-180deg)}to{transform:scale(1) rotate(0deg)}}
.score-circle #scoreValue{font-size:3rem;color:#fff;font-weight:bold}
.score-circle .percent{font-size:1.3rem;color:#fff}
.result-text{font-size:1.3rem;color:#e84a5f;font-weight:bold;margin:18px 0}
.result-detail{color:#666;font-size:0.95rem;line-height:1.7;padding:18px;background:#fff5f5;border-radius:12px;margin-top:15px;text-align:left}
.retry-btn{background:linear-gradient(135deg,#667eea 0%,#764ba2 100%);margin-top:20px}
.footer-text{margin-top:25px;color:#e84a5f;font-size:0.9rem;opacity:0.8}
.admin-container{max-width:950px}
.admin-header{display:flex;justify-content:space-between;align-items:center;margin-bottom:25px;flex-wrap:wrap;gap:15px}
.admin-header h1{font-size:1.8rem}
.btn-group{display:flex;gap:10px;flex-wrap:wrap}
.admin-header button{width:auto;padding:10px 20px;font-size:0.95rem}
.stats-card{background:rgba(255,255,255,0.95);border-radius:20px;padding:25px;margin-bottom:25px;box-shadow:0 10px 30px rgba(0,0,0,0.1);display:flex;justify-content:space-around;flex-wrap:wrap;gap:20px}
.stat-item{text-align:center}
.stat-number{font-size:2.2rem;color:#e84a5f;font-weight:bold}
.stat-label{color:#666;font-size:0.85rem;margin-top:5px}
.records-table{background:rgba(255,255,255,0.95);border-radius:20px;overflow:hidden;box-shadow:0 15px 50px rgba(0,0,0,0.15)}
.table-wrapper{overflow-x:auto}
.records-table table{width:100%;border-collapse:collapse;min-width:700px}
.records-table th,.records-table td{padding:15px 12px;text-align:center;border-bottom:1px solid #ffd1d1;white-space:nowrap}
.records-table th{background:linear-gradient(135deg,#e84a5f 0%,#ff6b6b 100%);color:#fff;font-weight:bold}
.records-table tr:hover{background:#fff5f5}
.no-records,.loading{padding:40px;color:#999;font-size:1.1rem}
.clear-btn{background:linear-gradient(135deg,#ff6b6b 0%,#ee5a24 100%)}
@media(max-width:600px){h1{font-size:1.7rem}.form-card{padding:20px 15px}.input-row{flex-direction:column}.input-group.small{flex:1}}
CSSEOF

# 创建前端脚本
cat > public/script.js << 'JSEOF'
const comments={perfect:["天作之合！你们是命中注定的一对！💕","前世今生，缘定三生！","上天注定的缘分！珍惜彼此吧！✨"],great:["缘分很深！好好把握这段感情！💖","你们非常般配，是令人羡慕的一对！","姻缘天注定，你们的缘分很深厚！"],good:["缘分不错！多些理解和包容会更好～","你们有着不错的缘分，继续努力！","姻缘指数良好，相互扶持走下去！"],normal:["缘分一般，需要双方共同努力经营～","有缘相遇，用心相待会有好结果！","缘分中等，真心付出才能收获幸福！"],low:["缘分较浅，但真爱可以创造奇迹！💪","需要更多的沟通和理解哦～","缘分需要培养，加油！"]};
const details={perfect:"经过八字命理推算，你们前世就结下了不解之缘，今生相遇是命中注定。彼此心意相通，默契十足。无论遇到什么困难，只要携手并进，定能白头偕老，幸福美满！\n\n💝 建议：珍惜当下，让这份美好延续一生。",great:"八字分析显示，你们的姻缘线紧密相连，性格互补，三观一致。在一起会有说不完的话题。虽然偶尔会有小摩擦，但都是增进感情的调味剂。\n\n💝 建议：保持初心，多创造浪漫回忆。",good:"命理推算表明，你们有着不错的缘分基础，只要用心经营，感情会越来越好。在相处中注意多倾听对方的想法，互相尊重。\n\n💝 建议：多安排约会，增进彼此的了解。",normal:"根据生辰八字分析，你们的缘分需要更多的努力来培养。性格上可能有些差异，但这也是互相学习的机会。\n\n💝 建议：多沟通，理解对方的想法和需求。",low:"八字显示虽然缘分指数不高，但爱情的力量是无穷的！只要双方都愿意付出，没有什么困难是克服不了的。\n\n💝 建议：从朋友做起，慢慢培养默契和感情。"};
function calculateScore(n1,b1,n2,b2){let h=0;const c=n1+(b1||'')+n2+(b2||'');for(let i=0;i<c.length;i++){h=((h<<5)-h)+c.charCodeAt(i);h=h&h}let s=Math.abs(h%42)+58;if(n1===n2)s=100;return s}
function getLevel(s){if(s>=95)return'perfect';if(s>=85)return'great';if(s>=75)return'good';if(s>=65)return'normal';return'low'}
function getRandomComment(l){const a=comments[l];return a[Math.floor(Math.random()*a.length)]}
async function calculate(){const n1=document.getElementById('name1').value.trim(),g1=document.getElementById('gender1').value,b1=document.getElementById('birthday1').value,n2=document.getElementById('name2').value.trim(),g2=document.getElementById('gender2').value,b2=document.getElementById('birthday2').value;if(!n1||!n2){alert('请输入双方的姓名哦～');return}const score=calculateScore(n1,b1,n2,b2),level=getLevel(score);try{await fetch('/api/submit',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({name1:n1,gender1:g1,birthday1:b1,name2:n2,gender2:g2,birthday2:b2,score})})}catch(e){}document.getElementById('formCard').style.display='none';document.getElementById('result').style.display='block';document.getElementById('resultNames').textContent=`${n1} ❤️ ${n2}`;document.getElementById('resultText').textContent=getRandomComment(level);document.getElementById('resultDetail').textContent=details[level];let cur=0;const el=document.getElementById('scoreValue'),inc=score/60,timer=setInterval(()=>{cur+=inc;if(cur>=score){cur=score;clearInterval(timer)}el.textContent=Math.round(cur)},25)}
function retry(){document.getElementById('formCard').style.display='block';document.getElementById('result').style.display='none';document.getElementById('name1').value='';document.getElementById('name2').value='';document.getElementById('birthday1').value='';document.getElementById('birthday2').value=''}
JSEOF

# 创建管理后台
cat > public/admin.html << 'ADMINEOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0"><title>📊 管理后台</title><link rel="stylesheet" href="style.css"></head>
<body>
<div class="container" id="loginContainer">
    <div class="form-card">
        <h2 style="color:#e84a5f;margin-bottom:25px">🔐 管理后台登录</h2>
        <div class="input-group"><label>管理密码</label><input type="password" id="passwordInput" placeholder="请输入管理密码" onkeypress="if(event.key==='Enter')login()"></div>
        <button onclick="login()">登录 🔓</button>
    </div>
</div>
<div class="container admin-container" id="adminContainer" style="display:none">
    <div class="admin-header"><h1>📊 管理后台</h1><div class="btn-group"><button onclick="location.href='/'">首页 🏠</button><button onclick="refreshData()">刷新 🔄</button><button onclick="logout()">退出 🚪</button></div></div>
    <div class="stats-card"><div class="stat-item"><div class="stat-number" id="totalCount">0</div><div class="stat-label">总测算</div></div><div class="stat-item"><div class="stat-number" id="todayCount">0</div><div class="stat-label">今日</div></div><div class="stat-item"><div class="stat-number" id="avgScore">0</div><div class="stat-label">平均分</div></div></div>
    <div class="records-table"><div class="table-wrapper"><table><thead><tr><th>序号</th><th>第一人</th><th>性别</th><th>生日</th><th>第二人</th><th>性别</th><th>生日</th><th>分数</th><th>IP</th><th>时间</th></tr></thead><tbody id="recordsBody"></tbody></table></div><div id="noRecords" class="no-records" style="display:none">暂无记录</div></div>
    <div style="margin-top:25px;display:flex;gap:15px"><button class="clear-btn" onclick="clearRecords()">清空记录 🗑️</button><button onclick="exportRecords()">导出CSV 📥</button></div>
</div>
<script>
let allRecords=[],adminPassword='';
window.onload=()=>{const s=sessionStorage.getItem('admin_password');if(s){adminPassword=s;showAdmin()}};
async function login(){const p=document.getElementById('passwordInput').value;if(!p){alert('请输入密码');return}try{const r=await fetch('/api/verify',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({password:p})});if(r.ok){adminPassword=p;sessionStorage.setItem('admin_password',p);showAdmin()}else{alert('密码错误！')}}catch(e){alert('登录失败')}}
function showAdmin(){document.getElementById('loginContainer').style.display='none';document.getElementById('adminContainer').style.display='block';refreshData()}
function logout(){sessionStorage.removeItem('admin_password');adminPassword='';document.getElementById('loginContainer').style.display='block';document.getElementById('adminContainer').style.display='none'}
async function refreshData(){const tbody=document.getElementById('recordsBody');tbody.innerHTML='<tr><td colspan="10" class="loading">加载中...</td></tr>';try{const r=await fetch('/api/records',{headers:{'X-Admin-Password':adminPassword}});if(r.status===403){logout();return}allRecords=await r.json();if(!allRecords.length){tbody.innerHTML='';document.getElementById('noRecords').style.display='block';return}document.getElementById('noRecords').style.display='none';const today=new Date().toLocaleDateString('zh-CN');let tc=0,ts=0;allRecords.forEach(r=>{if(r.time&&r.time.includes(today))tc++;ts+=r.score});document.getElementById('totalCount').textContent=allRecords.length;document.getElementById('todayCount').textContent=tc;document.getElementById('avgScore').textContent=Math.round(ts/allRecords.length);tbody.innerHTML=allRecords.map((r,i)=>`<tr><td>${i+1}</td><td>${esc(r.name1)}</td><td>${r.gender1||'-'}</td><td>${r.birthday1||'-'}</td><td>${esc(r.name2)}</td><td>${r.gender2||'-'}</td><td>${r.birthday2||'-'}</td><td><b style="color:${r.score>=80?'#e84a5f':'#666'}">${r.score}%</b></td><td style="font-size:0.8rem;color:#999">${r.ip||'-'}</td><td style="font-size:0.85rem">${r.time}</td></tr>`).join('')}catch(e){tbody.innerHTML='<tr><td colspan="10">加载失败</td></tr>'}}
function esc(t){if(!t)return'';const d=document.createElement('div');d.textContent=t;return d.innerHTML}
async function clearRecords(){if(!confirm('确定清空所有记录？'))return;await fetch('/api/records',{method:'DELETE',headers:{'X-Admin-Password':adminPassword}});refreshData()}
function exportRecords(){if(!allRecords.length){alert('没有记录');return}let c='序号,第一人,性别,生日,第二人,性别,生日,分数,IP,时间\n';allRecords.forEach((r,i)=>{c+=`${i+1},${r.name1},${r.gender1||''},${r.birthday1||''},${r.name2},${r.gender2||''},${r.birthday2||''},${r.score}%,${r.ip||''},${r.time}\n`});const b=new Blob(['\ufeff'+c],{type:'text/csv;charset=utf-8'});const a=document.createElement('a');a.href=URL.createObjectURL(b);a.download='姻缘记录.csv';a.click()}
</script>
</body>
</html>
ADMINEOF

# 安装依赖
echo "📦 安装项目依赖..."
npm install

# 启动应用
echo "🚀 启动应用..."
pm2 start server.js --name yuanyuan

# 设置开机自启
pm2 startup
pm2 save

echo ""
echo "💕 ================================== 💕"
echo "    部署完成！"
echo "💕 ================================== 💕"
echo ""
echo "应用已在 3000 端口运行"
echo "接下来需要配置 Nginx 和域名"
echo ""
