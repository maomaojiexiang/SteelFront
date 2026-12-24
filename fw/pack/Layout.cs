// The game reads fixed offsets. The Frosty writer stores the values of a type in the order of its field table and at random shuffles that table;
// the values then sit in the wrong place although all entries read back the same (v0.9001, v0.9007: CompareCount = -1, 16 GB request, crash).
using System;using System.Collections.Generic;using System.Text;
public static class Layout{
 static uint H(byte[] d,int a,int b){uint h=5381;for(int i=a;i<b;i++)h=(h*33)^d[i];return h;}
 public static List<string> Shuffled(byte[] d){
  var r=new List<string>();if(d.Length<64)return r;if(BitConverter.ToUInt32(d,0)!=0x0FB2D1CE)throw new Exception("not an ebx");
  int gc=BitConverter.ToInt32(d,12),tc=BitConverter.ToUInt16(d,22),fc=BitConverter.ToUInt16(d,24),nl=BitConverter.ToUInt16(d,26);
  int p=64+gc*32;var nm=new Dictionary<uint,string>();for(int i=p,s=p;i<p+nl;i++)if(d[i]==0){nm[H(d,s,i)]=Encoding.ASCII.GetString(d,s,i-s);s=i+1;}
  int f=p+nl,t=f+16*fc;
  for(int i=0;i<tc;i++){int o=t+16*i,first=BitConverter.ToInt32(d,o+4),n=d[o+8],kind=(BitConverter.ToUInt16(d,o+10)>>4)&31;if(kind==8)continue; // enums
   uint last=0;for(int k=0;k<n;k++){uint at=BitConverter.ToUInt32(d,f+16*(first+k)+8);if(k>0&&at<last){string s;nm.TryGetValue(BitConverter.ToUInt32(d,o),out s);r.Add(s);break;}last=at;}}
  return r;}
}
