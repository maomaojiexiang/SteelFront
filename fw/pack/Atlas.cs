// byte helpers and BC3 atlas merging (16-byte blocks of 4x4 pixels)
using System;using System.Collections.Generic;using System.Text;
public class Atlas{
 public byte[] Data;int bw,bh;bool[] taken,keep;
 public Atlas(byte[] d,int blocksWide){Data=(byte[])d.Clone();bw=blocksWide;if(d.Length%(16*bw)!=0)throw new Exception("atlas size "+d.Length);bh=d.Length/16/bw;taken=new bool[bw*bh];keep=new bool[bw*bh];}
 public static bool Same(byte[] a,byte[] b){if(a.Length!=b.Length)return false;for(int i=0;i<a.Length;i++)if(a[i]!=b[i])return false;return true;}
 public static List<int> Differ(byte[] a,byte[] b){if(a.Length!=b.Length)throw new Exception("lengths differ");var l=new List<int>();for(int i=0;i<a.Length;i++)if(a[i]!=b[i])l.Add(i);return l;}
 public static int Rename(byte[] d,string path,string part,string put){var low=Encoding.ASCII.GetBytes(path.ToLowerInvariant());int n=0;for(int i=0;i+low.Length<d.Length;i++){int k=0;while(k<low.Length){byte c=d[i+k];if(c>=65&&c<=90)c+=32;if(c!=low[k])break;k++;}
   if(k==low.Length&&d[i+k]==0){var x=Encoding.ASCII.GetBytes(put);Array.Copy(x,0,d,i+path.LastIndexOf(part,StringComparison.OrdinalIgnoreCase),x.Length);n++;}}return n;}
 bool Diff(byte[] a,byte[] b,int i){for(int k=0;k<16;k++)if(a[i*16+k]!=b[i*16+k])return true;return false;}
 bool Clear(int i){return Data[i*16]==0&&Data[i*16+1]==0;} // both alpha end points 0
 int[] Rect(double x0,double y0,double x1,double y1){return new[]{(int)Math.Floor(x0*bw+1e-6),(int)Math.Floor(y0*bh+1e-6),(int)Math.Ceiling(x1*bw-1e-6),(int)Math.Ceiling(y1*bh-1e-6)};}
 public void Keep(double x0,double y0,double x1,double y1){var r=Rect(x0,y0,x1,y1);for(int y=Math.Max(0,r[1]);y<Math.Min(bh,r[3]);y++)for(int x=Math.Max(0,r[0]);x<Math.Min(bw,r[2]);x++)keep[y*bw+x]=true;}
 // paints the blocks a car changed; returns the new uv rectangle when its icon had to move, else null
 public double[] Add(byte[] b,byte[] v,double x0,double y0,double x1,double y1){
  if(b.Length!=Data.Length||v.Length!=Data.Length)throw new Exception("atlas sizes differ");var r=Rect(x0,y0,x1,y1);int w=r[2]-r[0],h=r[3]-r[1];bool hit=false;int n=0;
  for(int i=0;i<bw*bh;i++){bool inR=i%bw>=r[0]&&i%bw<r[2]&&i/bw>=r[1]&&i/bw<r[3];bool d=Diff(b,v,i);if(d&&!inR)throw new Exception("painted outside its own icon at block "+i%bw+","+i/bw);if(d)n++;if(inR&&taken[i])hit=true;}
  if(n==0)throw new Exception("icon has no pixels");int tx=r[0],ty=r[1];
  if(hit){tx=-1;for(int y=0;y+h<=bh&&tx<0;y++)for(int x=0;x+w<=bw;x++){bool ok=true;for(int j=0;j<h&&ok;j++)for(int i=0;i<w&&ok;i++){int q=(y+j)*bw+x+i;if(taken[q]||keep[q]||!Clear(q))ok=false;}if(ok){tx=x;ty=y;break;}}if(tx<0)throw new Exception("no free place for the icon");}
  for(int j=0;j<h;j++)for(int i=0;i<w;i++){int s=(r[1]+j)*bw+r[0]+i,t=(ty+j)*bw+tx+i;if(hit||Diff(b,v,s))Array.Copy(v,s*16,Data,t*16,16);taken[t]=true;}
  if(!hit)return null;double ox=(double)(tx-r[0])/bw,oy=(double)(ty-r[1])/bh;return new[]{x0+ox,y0+oy,x1+ox,y1+oy};}
 // puts a whole picture (rows of 16-byte units) over a rectangle
 public static void Paint(byte[] d,int bw,byte[] pic,double x0,double y0,double x1,double y1){int bh=d.Length/16/bw,x=(int)Math.Round(x0*bw),y=(int)Math.Round(y0*bh),w=(int)Math.Round(x1*bw)-x,h=(int)Math.Round(y1*bh)-y;if(w*h*16!=pic.Length)throw new Exception("picture "+pic.Length+" for "+w+"x"+h);
  for(int j=0;j<h;j++)Array.Copy(pic,j*w*16,d,((y+j)*bw+x)*16,w*16);}
}
