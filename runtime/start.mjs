import {serve} from './scripts/server.mjs'
process.stdin.resume()
process.stdin.on('end',()=>process.exit(0))
const open=port=>serve('build',port,'127.0.0.1')
const server=await open(44173).catch(error=>{
  if(error.code==='EADDRINUSE')return open(0)
  throw error
})
console.log('http://127.0.0.1:'+server.address().port)
