using System;
public class Sheet{public byte[] Data;public int W,H;bool[] keep;
 public Sheet(byte[] d,int w){Data=(byte[])d.Clone();W=w;H=d.Length/16/w;if(d.Length%(16*w)!=0)throw new Exception("sheet size");keep=new bool[W*H];}
 int[] R(double a,double b,double c,double d){return new[]{(int)Math.Floor(a*W+1e-6),(int)Math.Floor(b*H+1e-6),(int)Math.Ceiling(c*W-1e-6),(int)Math.Ceiling(d*H-1e-6)};}
 public void Keep(double a,double b,double c,double d){var r=R(a,b,c,d);for(int y=Math.Max(0,r[1]);y<Math.Min(H,r[3]);y++)for(int x=Math.Max(0,r[0]);x<Math.Min(W,r[2]);x++)keep[y*W+x]=true;}
 bool Ok(int x,int y,int w,int h){if(x<0||y<0||x+w>W||y+h>H)return false;for(int j=0;j<h;j++)for(int i=0;i<w;i++){int q=(y+j)*W+x+i;if(keep[q]||Data[q*16]!=0||Data[q*16+1]!=0)return false;}return true;}
 public int Free(){int n=0;for(int i=0;i<W*H;i++)if(!keep[i]&&Data[i*16]==0&&Data[i*16+1]==0)n++;return n;}
 public double[] Put(byte[] s,double a,double b,double c,double d){if(s.Length!=Data.Length)throw new Exception("sizes");var r=R(a,b,c,d);int w=r[2]-r[0],h=r[3]-r[1],tx=-1,ty=-1;
  if(Ok(r[0],r[1],w,h)){tx=r[0];ty=r[1];}else for(int y=0;y+h<=H&&tx<0;y++)for(int x=0;x+w<=W;x++)if(Ok(x,y,w,h)){tx=x;ty=y;break;}
  if(tx<0)return null;for(int j=0;j<h;j++)for(int i=0;i<w;i++){Array.Copy(s,((r[1]+j)*W+r[0]+i)*16,Data,((ty+j)*W+tx+i)*16,16);keep[(ty+j)*W+tx+i]=true;}
  double ox=(double)(tx-r[0])/W,oy=(double)(ty-r[1])/H;return new[]{a+ox,b+oy,c+ox,d+oy};}
 // back to the stock blocks
 public void Clear(byte[] st,double[] u){var r=R(u[0],u[1],u[2],u[3]);for(int y=r[1];y<r[3];y++)for(int x=r[0];x<r[2];x++)Array.Copy(st,(y*W+x)*16,Data,(y*W+x)*16,16);}
 // blocks of a picture to a given place; a block that is painted already must not be hit, except stock blocks v7517 painted over at the same place
 public double[] Move(byte[] s,double[] u,int tx,int ty,byte[] st){var r=R(u[0],u[1],u[2],u[3]);int w=r[2]-r[0],h=r[3]-r[1];if(tx+w>W||ty+h>H)throw new Exception("outside the sheet");
  for(int j=0;j<h;j++)for(int i=0;i<w;i++){int f=((r[1]+j)*W+r[0]+i)*16,t=((ty+j)*W+tx+i)*16;bool same=true;for(int k=0;k<16;k++)if(s[f+k]!=Data[t+k])same=false;if(same)continue;if(s[f]==0&&s[f+1]==0&&Data[t]==0&&Data[t+1]==0)continue;bool own=tx==r[0]&&ty==r[1];for(int k=0;k<16;k++)if(Data[t+k]!=st[t+k])own=false;if(!own&&(Data[t]!=0||Data[t+1]!=0))throw new Exception("painted already at "+(tx+i)+","+(ty+j));Array.Copy(s,f,Data,t,16);}
  double ox=(double)(tx-r[0])/W,oy=(double)(ty-r[1])/H;return new[]{u[0]+ox,u[1]+oy,u[2]+ox,u[3]+oy};}
}