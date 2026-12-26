const http=require('node:http'),fs=require('node:fs'),path=require('node:path');
const root=path.join(__dirname,'build','web');
const types={'.js':'application/javascript','.html':'text/html','.json':'application/json','.png':'image/png','.wasm':'application/wasm','.ttf':'font/ttf','.css':'text/css'};
http.createServer((req,res)=>{
 try{
 const url=new URL(req.url,'http://127.0.0.1');
 const file=path.resolve(root,'.'+decodeURIComponent(url.pathname==='/'?'/index.html':url.pathname));
 if(!file.startsWith(root+path.sep)||!fs.statSync(file).isFile())throw Error();
 res.writeHead(200,{'Content-Type':types[path.extname(file)]||'application/octet-stream','Cache-Control':'no-cache'});
 fs.createReadStream(file).pipe(res);
 }catch{res.writeHead(404);res.end();}
}).listen(51843,'127.0.0.1',()=>console.log('Akesis http://127.0.0.1:51843'));
