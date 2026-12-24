// checks for the finished pack; shares no code with the merging itself except the text form of values
using System;using System.Collections;using System.Collections.Generic;using System.Linq;using System.Reflection;using System.Text.RegularExpressions;
using FrostySdk.Ebx;using FrostySdk.IO;
public static class Check{
 // every list entry and every object of a table as text; objects are named by type only, numbers the pack may renumber are masked
 public static Dictionary<string,int> Entries(EbxAsset a){var n=new Dictionary<object,string>(RefEq.I);foreach(var o in a.Objects)n[o]=o.GetType().Name;var d=new Dictionary<string,int>();
  foreach(var o in a.Objects){var t=o.GetType().Name;Add(d,"#"+t);foreach(var q in Merge3.Props(o.GetType()))Lists(q.GetValue(o,null),t+"."+q.Name,n,d,0);}return d;}
 static void Add(Dictionary<string,int> d,string s){s=Regex.Replace(s,@"MappedIndex=\d+","MappedIndex=*");s=Regex.Replace(s,@";(M(in|ax)(Uv)?)=\{x=[^}]*\}","");int c;d.TryGetValue(s,out c);d[s]=c+1;}
 static void Lists(object x,string p,Dictionary<object,string> n,Dictionary<string,int> d,int k){if(x==null||x is PointerRef||Merge3.Leaf(x.GetType())&&!(x is IList)||k>4)return;var l=x as IList;
  if(l!=null){foreach(var i in l){var s=Merge3.Text(i,null,n,0);if(p.EndsWith("PropertyConnections"))s=Mask(i,s);Add(d,p+": "+s);}return;}
  foreach(var q in Merge3.Props(x.GetType()))Lists(q.GetValue(x,null),p+"."+q.Name,n,d,k+1);}
 static string Mask(object c,string s){if(!s.Contains("BFMultiCompareStringEntityData"))return s;return Regex.Replace(s,@"(Source|Target)Field(Id)?=[^;}]*","$1Field$2=*");}
 // what the car added to its base must be in the pack; the pack may hold nothing beyond the first car and all additions
 public static Dictionary<string,int> Minus(Dictionary<string,int> a,Dictionary<string,int> b){var r=new Dictionary<string,int>();foreach(var x in a){int c;b.TryGetValue(x.Key,out c);if(x.Value>c)r[x.Key]=x.Value-c;}return r;}
 public static void Plus(Dictionary<string,int> a,Dictionary<string,int> b){foreach(var x in b){int c;a.TryGetValue(x.Key,out c);a[x.Key]=c+x.Value;}}
 public static string Mapped(EbxAsset a){var l=new List<string>();foreach(var o in a.Objects)if(o.GetType().Name=="SelectionMappingEntityData"){foreach(var g in (IList)o.GetType().GetProperty("SelectionItemGroups").GetValue(o,null)){var v=(IList)g.GetType().GetProperty("Variations").GetValue(g,null);l.Add(string.Join("/",v.Cast<object>().Select(i=>i.GetType().GetProperty("MappedIndex").GetValue(i,null).ToString()).Distinct().ToArray()));}}return string.Join(" ",l.ToArray());}
 public static string Hud(EbxAsset a){var ids=new List<string>();var mc=a.Objects.First(o=>o.GetType().Name=="BFMultiCompareStringEntityData");int n=Convert.ToInt32(mc.GetType().GetProperty("CompareCount").GetValue(mc,null));
  var cmp=new HashSet<int>();var ou=new HashSet<int>();foreach(var c in (IList)a.RootObject.GetType().GetProperty("PropertyConnections").GetValue(a.RootObject,null)){var t=c.GetType();if(ReferenceEquals(((PointerRef)t.GetProperty("Target").GetValue(c,null)).Internal,mc))cmp.Add((int)t.GetProperty("TargetFieldId").GetValue(c,null));if(ReferenceEquals(((PointerRef)t.GetProperty("Source").GetValue(c,null)).Internal,mc))ou.Add((int)t.GetProperty("SourceFieldId").GetValue(c,null));}
  int x=0,y=0;for(int i=0;i<n;i++){if(cmp.Contains(H("Compare"+i)))x++;if(ou.Contains(H("Out"+i)))y++;}return "count "+n+" compare "+x+" out "+y;}
 static int H(string s){uint h=5381;foreach(var c in s)h=h*33^(byte)c;return unchecked((int)h);}
 public static void Refs(EbxAsset a,HashSet<string> r){foreach(var o in a.Objects)foreach(var q in Merge3.Props(o.GetType()))Ref(q.GetValue(o,null),r,0);}
 static void Ref(object x,HashSet<string> r,int k){if(x==null||k>9)return;if(x is PointerRef){var p=(PointerRef)x;if(p.Type==PointerRefType.External)r.Add(p.External.FileGuid+"/"+p.External.ClassGuid);return;}var l=x as IList;if(l!=null){foreach(var i in l)Ref(i,r,k+1);return;}if(Merge3.Leaf(x.GetType()))return;foreach(var q in Merge3.Props(x.GetType()))Ref(q.GetValue(x,null),r,k+1);}
 public static void Ids(EbxAsset a,HashSet<string> r){foreach(var o in a.Objects){var g=Merge3.Id(o);if(g.IsExported)r.Add(a.FileGuid+"/"+g.ExportedGuid);}}
 // icon pixels: d = 16-byte blocks that differ between two rectangles of two atlases
 public static int Icon(byte[] a,double[] ra,byte[] b,double[] rb,int bw,int aw){int bh=b.Length/16/bw,ah=a.Length/16/aw;Func<double,int,int> f=(u,n)=>(int)Math.Floor(u*n+1e-6);int w=(int)Math.Ceiling(rb[2]*bw-1e-6)-f(rb[0],bw),h=(int)Math.Ceiling(rb[3]*bh-1e-6)-f(rb[1],bh),d=0;
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int p=((f(ra[1],ah)+y)*aw+f(ra[0],aw)+x)*16,q=((f(rb[1],bh)+y)*bw+f(rb[0],bw)+x)*16;for(int k=0;k<16;k++)if(a[p+k]!=b[q+k]){d++;break;}}return d;}
 // blocks outside every listed rectangle that differ from the first car's atlas
 public static int Outside(byte[] a,byte[] b,List<double[]> r,int bw){int bh=a.Length/16/bw,d=0;for(int i=0;i<bw*bh;i++){double x=(i%bw+.5)/bw,y=(i/bw+.5)/bh;if(r.Any(q=>x>q[0]&&x<q[2]&&y>q[1]&&y<q[3]))continue;for(int k=0;k<16;k++)if(a[i*16+k]!=b[i*16+k]){d++;break;}}return d;}
 // how often the hash of a name is stored as a plain number
 public static int Hash(EbxAsset a,string name){var h=unchecked((uint)H(name));int n=0;foreach(var o in a.Objects)foreach(var q in Merge3.Props(o.GetType()))n+=Num(q.GetValue(o,null),h,0);return n;}
 static int Num(object x,uint h,int k){if(x==null||k>9||x is PointerRef)return 0;if(x is uint)return (uint)x==h?1:0;if(x is int)return unchecked((uint)(int)x)==h?1:0;var l=x as IList;int n=0;if(l!=null){foreach(var i in l)n+=Num(i,h,k+1);return n;}if(Merge3.Leaf(x.GetType()))return 0;foreach(var q in Merge3.Props(x.GetType()))n+=Num(q.GetValue(x,null),h,k+1);return n;}
}
