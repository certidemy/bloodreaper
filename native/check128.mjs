// Verify builtins128.c against JS BigInt for many random + edge 128-bit pairs.
import {execFileSync} from 'node:child_process';
const MASK = (1n<<128n)-1n, M64=(1n<<64n)-1n;
const rnd=()=>{let x=0n;for(let i=0;i<4;i++)x=(x<<32n)|BigInt(Math.floor(Math.random()*2**32));return x&MASK;};
const cases=[];
// edges
const edge=[0n,1n,2n,M64,M64+1n,MASK,MASK-1n,1n<<64n,1n<<127n,(1n<<96n)|7n];
for(const a of edge)for(const b of edge)if(b!==0n)cases.push([a,b]);
// randoms, including b>a, b small, a huge
for(let i=0;i<60000;i++){let a=rnd(),b=rnd();if(b===0n)b=1n;cases.push([a,b]);}
for(let i=0;i<4000;i++){let a=rnd(),b=(BigInt(1+Math.floor(Math.random()*1000)));cases.push([a,b]);}
const hex=x=>x.toString(16).padStart(16,'0');
const input=cases.map(([a,b])=>`${hex(a>>64n)} ${hex(a&M64)} ${hex(b>>64n)} ${hex(b&M64)}`).join('\n')+'\n';
const out=execFileSync(process.argv[2],[],{input,maxBuffer:1<<28}).toString().trim().split('\n');
let bad=0;
for(let i=0;i<cases.length;i++){
  const [a,b]=cases[i];const q=a/b,r=a%b;
  const [qh,ql,rh,rl]=out[i].split(' ').map(s=>BigInt('0x'+s));
  const gotQ=(qh<<64n)|ql, gotR=(rh<<64n)|rl;
  if(gotQ!==q||gotR!==r){bad++;if(bad<=5)console.log('MISMATCH',a,b,'got',gotQ,gotR,'want',q,r);}
}
console.log(`checked ${cases.length} cases, mismatches: ${bad}`);
process.exit(bad?1:0);
