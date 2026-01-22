const express = require('express');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// ========== 管理员密码配置 ==========
// 可以通过环境变量设置，或直接修改这里
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'yuanyuan2026';
// ====================================

// 数据文件路径
const DATA_FILE = path.join(__dirname, 'data', 'records.json');

// 确保数据目录存在
if (!fs.existsSync(path.join(__dirname, 'data'))) {
    fs.mkdirSync(path.join(__dirname, 'data'));
}

// 确保数据文件存在
if (!fs.existsSync(DATA_FILE)) {
    fs.writeFileSync(DATA_FILE, '[]', 'utf8');
}

// 中间件
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// 验证管理员密码
function verifyAdmin(req, res, next) {
    const password = req.headers['x-admin-password'] || req.query.password;
    if (password === ADMIN_PASSWORD) {
        next();
    } else {
        res.status(403).json({ error: '密码错误，无权访问' });
    }
}

// 提交测算记录（所有人可访问）
app.post('/api/submit', (req, res) => {
    try {
        const { name1, gender1, birthday1, name2, gender2, birthday2, score } = req.body;
        
        if (!name1 || !name2) {
            return res.status(400).json({ error: '请填写完整信息' });
        }
        
        // 读取现有记录
        let records = [];
        try {
            records = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));
        } catch (e) {
            records = [];
        }
        
        // 获取访问者IP
        const ip = req.headers['x-forwarded-for'] || req.ip || req.connection.remoteAddress;
        
        // 添加新记录
        const record = {
            id: Date.now(),
            name1,
            gender1: gender1 || '未知',
            birthday1: birthday1 || '未知',
            name2,
            gender2: gender2 || '未知',
            birthday2: birthday2 || '未知',
            score,
            ip: ip,
            time: new Date().toLocaleString('zh-CN', { timeZone: 'Asia/Shanghai' })
        };
        
        records.unshift(record);
        
        // 保存记录
        fs.writeFileSync(DATA_FILE, JSON.stringify(records, null, 2), 'utf8');
        
        console.log(`📝 新记录: ${name1} ❤️ ${name2} = ${score}%`);
        
        res.json({ success: true });
    } catch (error) {
        console.error('保存记录失败:', error);
        res.status(500).json({ error: '服务器错误' });
    }
});

// 验证密码接口
app.post('/api/verify', (req, res) => {
    const { password } = req.body;
    if (password === ADMIN_PASSWORD) {
        res.json({ success: true });
    } else {
        res.status(403).json({ error: '密码错误' });
    }
});

// 获取所有记录（需要密码）
app.get('/api/records', verifyAdmin, (req, res) => {
    try {
        const records = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));
        res.json(records);
    } catch (error) {
        res.json([]);
    }
});

// 清空记录（需要密码）
app.delete('/api/records', verifyAdmin, (req, res) => {
    try {
        fs.writeFileSync(DATA_FILE, '[]', 'utf8');
        console.log('🗑️ 记录已清空');
        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ error: '清空失败' });
    }
});

// 管理后台页面
app.get('/admin', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'admin.html'));
});

// 启动服务器
app.listen(PORT, '0.0.0.0', () => {
    console.log('');
    console.log('💕 ================================== 💕');
    console.log('    姻缘测算服务器已启动！');
    console.log('💕 ================================== 💕');
    console.log('');
    console.log(`🌐 访问地址: http://localhost:${PORT}`);
    console.log(`📊 管理后台: http://localhost:${PORT}/admin`);
    console.log(`🔐 管理密码: ${ADMIN_PASSWORD}`);
    console.log('');
});
