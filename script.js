// 姻缘评语库
const comments = {
    perfect: [
        "天作之合！你们是命中注定的一对！💕",
        "前世今生，缘定三生！你们的缘分堪称完美！",
        "上天注定的缘分！珍惜彼此吧！✨"
    ],
    great: [
        "缘分很深！好好把握这段感情！💖",
        "你们非常般配，是令人羡慕的一对！",
        "姻缘天注定，你们的缘分很深厚！"
    ],
    good: [
        "缘分不错！多些理解和包容会更好～",
        "你们有着不错的缘分，继续努力！",
        "姻缘指数良好，相互扶持走下去！"
    ],
    normal: [
        "缘分一般，需要双方共同努力经营～",
        "有缘相遇，用心相待会有好结果！",
        "缘分中等，真心付出才能收获幸福！"
    ],
    low: [
        "缘分较浅，但真爱可以创造奇迹！💪",
        "需要更多的沟通和理解哦～",
        "缘分需要培养，加油！"
    ]
};

const details = {
    perfect: "你们前世就结下了不解之缘，今生相遇是命中注定。彼此心意相通，默契十足。无论遇到什么困难，只要携手并进，定能白头偕老，幸福美满！建议：珍惜当下，让这份美好延续一生。",
    great: "你们的姻缘线紧密相连，性格互补，三观一致。在一起会有说不完的话题，做不完的趣事。虽然偶尔会有小摩擦，但都是增进感情的调味剂。建议：保持初心，多创造浪漫回忆。",
    good: "你们有着不错的缘分基础，只要用心经营，感情会越来越好。在相处中注意多倾听对方的想法，互相尊重。建议：多安排约会，增进彼此的了解。",
    normal: "你们的缘分需要更多的努力来培养。性格上可能有些差异，但这也是互相学习的机会。只要真心相待，终会收获美满。建议：多沟通，理解对方的想法。",
    low: "虽然缘分指数不高，但爱情的力量是无穷的！只要双方都愿意付出，没有什么困难是克服不了的。建议：从朋友做起，慢慢培养感情。"
};

// 计算姻缘分数
function calculateScore(name1, name2) {
    // 基于名字生成一个固定但看起来随机的分数
    let hash = 0;
    const combined = name1 + name2;
    for (let i = 0; i < combined.length; i++) {
        const char = combined.charCodeAt(i);
        hash = ((hash << 5) - hash) + char;
        hash = hash & hash;
    }
    
    // 将hash转换为50-99之间的分数（偏高一点让用户开心）
    let score = Math.abs(hash % 50) + 50;
    
    // 如果名字相同，给个特殊分数
    if (name1 === name2) {
        score = 100;
    }
    
    return score;
}

// 获取评语等级
function getLevel(score) {
    if (score >= 95) return 'perfect';
    if (score >= 85) return 'great';
    if (score >= 75) return 'good';
    if (score >= 60) return 'normal';
    return 'low';
}

// 随机选择评语
function getRandomComment(level) {
    const arr = comments[level];
    return arr[Math.floor(Math.random() * arr.length)];
}

// 保存记录到 localStorage
function saveRecord(name1, name2, score) {
    const records = JSON.parse(localStorage.getItem('yuanyuan_records') || '[]');
    const record = {
        id: Date.now(),
        name1: name1,
        name2: name2,
        score: score,
        time: new Date().toLocaleString('zh-CN')
    };
    records.unshift(record);
    
    // 最多保存500条记录
    if (records.length > 500) {
        records.pop();
    }
    
    localStorage.setItem('yuanyuan_records', JSON.stringify(records));
}

// 计算姻缘
function calculate() {
    const name1 = document.getElementById('name1').value.trim();
    const name2 = document.getElementById('name2').value.trim();
    
    if (!name1 || !name2) {
        alert('请输入双方的名字哦～');
        return;
    }
    
    const score = calculateScore(name1, name2);
    const level = getLevel(score);
    
    // 保存记录
    saveRecord(name1, name2, score);
    
    // 隐藏表单，显示结果
    document.querySelector('.form-card').style.display = 'none';
    document.getElementById('result').style.display = 'block';
    
    // 显示结果
    document.getElementById('resultNames').textContent = `${name1} ❤️ ${name2}`;
    document.getElementById('resultText').textContent = getRandomComment(level);
    document.getElementById('resultDetail').textContent = details[level];
    
    // 动画显示分数
    let currentScore = 0;
    const scoreElement = document.getElementById('scoreValue');
    const interval = setInterval(() => {
        currentScore++;
        scoreElement.textContent = currentScore;
        if (currentScore >= score) {
            clearInterval(interval);
        }
    }, 20);
}

// 重新测算
function retry() {
    document.querySelector('.form-card').style.display = 'block';
    document.getElementById('result').style.display = 'none';
    document.getElementById('name1').value = '';
    document.getElementById('name2').value = '';
}

// 回车键提交
document.addEventListener('DOMContentLoaded', function() {
    document.getElementById('name1').addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
            document.getElementById('name2').focus();
        }
    });
    
    document.getElementById('name2').addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
            calculate();
        }
    });
});
