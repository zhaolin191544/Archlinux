import fs from "fs";
const src=fs.readFileSync(process.argv[2],"utf8").replace(".pragma library","");
const calc=new Function(src+";return calculate")();
const T={"1+2*3":"7","(1+2)*3":"9","2^10":"1024","-2**2":"-4","2**3**2":"512","7%3":"1","-7%3":"2","7//2":"3","0.1+0.2":"0.3","sqrt(16)":"4","pi*2":"6.283185307","6×7÷2":"21","1/0":null,"1+":null,"(1":null,"2 3+1":null,"constructor(1)":null,"abc-1":null,"3":null,"code":null,"log10(1000)":"3","1.2.3+1":null,"5-3-1":"1"};
let bad=0;for(const[k,v]of Object.entries(T)){const r=calc(k);if(r!==v){bad++;console.log("FAIL",k,r,v)}}console.log("calc",Object.keys(T).length-bad,"ok",bad,"bad");
