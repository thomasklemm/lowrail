require('http').createServer((q,s)=>{console.log(JSON.stringify(q.headers['user-agent']||'-'), '=>', JSON.stringify(q.headers['accept']));s.end('ok')}).listen(18765)
