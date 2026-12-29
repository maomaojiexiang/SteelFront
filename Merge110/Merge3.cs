// Three-way view of one shared asset: base (what every car was built on) against the copy inside one car's file.
// Objects are paired by exported guid; objects without one are paired by type and order. PowerShell 5.1 compiles this: C# 5 only.
using System;using System.Collections;using System.Collections.Generic;using System.Linq;using System.Reflection;using System.Text.RegularExpressions;
using FrostySdk.Ebx;using FrostySdk.IO;
public class Pairing{
 public Dictionary<object,object> ToBase=new Dictionary<object,object>(RefEq.I);public List<object> Added=new List<object>();public List<object> Lost=new List<object>();
}
public class RefEq:IEqualityComparer<object>{public static readonly RefEq I=new RefEq();bool IEqualityComparer<object>.Equals(object a,object b){return ReferenceEquals(a,b);}int IEqualityComparer<object>.GetHashCode(object o){return System.Runtime.CompilerServices.RuntimeHelpers.GetHashCode(o);}}
public static class Merge3{
 const BindingFlags F=BindingFlags.Public|BindingFlags.Instance;
 static readonly Dictionary<Type,PropertyInfo[]> cache=new Dictionary<Type,PropertyInfo[]>();
 public static PropertyInfo[] Props(Type t){PropertyInfo[] p;if(!cache.TryGetValue(t,out p)){p=t.GetProperties(F).Where(x=>x.CanRead&&x.CanWrite&&x.GetIndexParameters().Length==0&&!x.Name.StartsWith("__Inst")).ToArray();cache[t]=p;}return p;}
 public static AssetClassGuid Id(object o){return (AssetClassGuid)o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);}
 public static Pairing Pair(EbxAsset b,EbxAsset v){
  var r=new Pairing();var byGuid=new Dictionary<Guid,object>();var rest=new Dictionary<string,Queue<object>>();var used=new HashSet<object>(RefEq.I);
  foreach(var o in b.Objects){var g=Id(o);if(g.IsExported)byGuid[g.ExportedGuid]=o;else{Queue<object> q;if(!rest.TryGetValue(o.GetType().Name,out q))rest[o.GetType().Name]=q=new Queue<object>();q.Enqueue(o);}}
  foreach(var o in v.Objects){var g=Id(o);object m=null;
   if(g.IsExported)byGuid.TryGetValue(g.ExportedGuid,out m);else{Queue<object> q;if(rest.TryGetValue(o.GetType().Name,out q)&&q.Count>0)m=q.Dequeue();}
   if(m!=null&&m.GetType()==o.GetType()){r.ToBase[o]=m;used.Add(m);}else r.Added.Add(o);}
  foreach(var o in b.Objects)if(!used.Contains(o))r.Lost.Add(o);
  return r;}
 public static bool Leaf(Type t){return t.IsPrimitive||t.IsEnum||t==typeof(string)||t==typeof(Guid)||t.Namespace!="FrostySdk.Ebx"||t==typeof(CString)||t==typeof(ResourceRef)||t==typeof(FileRef)||t==typeof(TypeRef)||t==typeof(BoxedValueRef)||t==typeof(AssetClassGuid);}
 static string Ext(EbxImportReference e){return e.FileGuid+"/"+e.ClassGuid;}
 public static string Name(object o,Dictionary<object,string> n){string s;return o==null?"null":n.TryGetValue(o,out s)?s:o.GetType().Name;}
 // text of a value; internal pointers are written through the pairing, so equal text means equal content
 public static string Text(object x,Pairing p,Dictionary<object,string> names,int depth){
  if(x==null)return "null";
  if(x is PointerRef){var r=(PointerRef)x;if(r.Type==PointerRefType.Null)return "-";if(r.Type==PointerRefType.External)return Ext(r.External);object m;return "@"+Name(p!=null&&p.ToBase.TryGetValue(r.Internal,out m)?m:r.Internal,names);}
  var t=x.GetType();var l=x as IList;if(l!=null){var a=new List<string>();foreach(var i in l)a.Add(Text(i,p,names,depth+1));return "["+string.Join(",",a.ToArray())+"]";}
  if(Leaf(t)){if(x is float)return ((float)x).ToString("R");return x.ToString();}
  if(depth>9)return "...";
  return "{"+string.Join(";",Props(t).Select(q=>q.Name+"="+Text(q.GetValue(x,null),p,names,depth+1)).ToArray())+"}";}
 public static Dictionary<object,string> Names(EbxAsset a,string tag){var d=new Dictionary<object,string>(RefEq.I);var c=new Dictionary<string,int>();foreach(var o in a.Objects){int i;c.TryGetValue(o.GetType().Name,out i);c[o.GetType().Name]=i+1;d[o]=o.GetType().Name+tag+i;}return d;}
 public static List<string> Diff(EbxAsset b,EbxAsset v){
  var o=new List<string>();var p=Pair(b,v);var n=Names(b,"#");foreach(var q in Names(v,"+"))if(!p.ToBase.ContainsKey(q.Key))n[q.Key]=q.Value;
  foreach(var x in p.Lost)o.Add("LOST "+n[x]);
  foreach(var x in p.Added)o.Add("ADD "+n[x]+" "+Text(x,p,n,0));
  foreach(var x in p.ToBase)Walk(x.Value,x.Key,n[x.Value],p,n,o,0);
  return o;}
 static void Walk(object b,object v,string path,Pairing p,Dictionary<object,string> n,List<string> o,int depth){
  foreach(var q in Props(b.GetType()))Val(q.GetValue(b,null),q.GetValue(v,null),path+"."+q.Name,p,n,o,depth);}
 static void Val(object x,object y,string path,Pairing p,Dictionary<object,string> n,List<string> o,int depth){
  var s=Text(x,null,n,0);var t=Text(y,p,n,0);if(s==t)return;
  var lx=x as IList;var ly=y as IList;
  if(lx!=null){
   if(ly.Count<lx.Count){o.Add("SHRINK "+path+" "+lx.Count+">"+ly.Count);return;}
   var a=lx.Cast<object>().Select(i=>Text(i,null,n,0)).ToList();var c=ly.Cast<object>().Select(i=>Text(i,p,n,0)).ToList();
   int k=0;while(k<a.Count&&a[k]==c[k])k++;
   if(k==a.Count){o.Add("APPEND "+path+" at "+a.Count+": "+string.Join(" | ",c.Skip(k).ToArray()));return;}
   if(a.All(i=>c.Contains(i))){int j=0;foreach(var i in c)if(j<a.Count&&a[j]==i)j++;if(j==a.Count){var pos=new List<string>();int g=0;for(int i=0;i<c.Count;i++)if(g<a.Count&&a[g]==c[i])g++;else pos.Add(i+": "+c[i]);o.Add("INSERT "+path+" "+string.Join(" | ",pos.ToArray()));return;}}
   for(int i=0;i<ly.Count;i++)if(i<lx.Count)Val(lx[i],ly[i],path+"["+i+"]",p,n,o,depth+1);else o.Add("APPEND "+path+" at "+i+": "+c[i]);
   return;}
  if(x==null||y==null||x is PointerRef||Leaf(x.GetType())||depth>9){o.Add("SET "+path+" "+s+" > "+t);return;}
  Walk(x,y,path,p,n,o,depth+1);}

 // ---- merging: replay what one car appended to its base onto the shared copy. Anything that is not an addition must have a rule, or it stops.
 // k = number of cars merged before this one; every number a car took "after the last stock/tiger entry" moves up by k.
 public class Job{public EbxAsset B,V,M;public int K,K0,D=1;public string Asset;public Pairing P;public Dictionary<object,object> BtoM=new Dictionary<object,object>(RefEq.I);public HashSet<object> New=new HashSet<object>(RefEq.I);public List<string> Log=new List<string>();}
 static int H(string s){uint h=5381;foreach(var c in s)h=h*33^(byte)c;return unchecked((int)h);}
 static Exception Bad(Job j,string p,string why){return new Exception("merge "+j.Asset+" "+p+": "+why);}
 static object Conv(object x,Job j,string path){
  if(x==null)return null;
  if(x is PointerRef){var r=(PointerRef)x;if(r.Type!=PointerRefType.Internal)return x;if(j.New.Contains(r.Internal))return x;object b,m;if(!j.P.ToBase.TryGetValue(r.Internal,out b)||!j.BtoM.TryGetValue(b,out m))throw Bad(j,path,"pointer to an object the shared copy does not have");return new PointerRef(m);}
  var t=x.GetType();var l=x as IList;if(l!=null){var n=(IList)Activator.CreateInstance(t);foreach(var i in l)n.Add(Conv(i,j,path));return n;}
  if(Leaf(t))return x;
  var c=Activator.CreateInstance(t);foreach(var q in Props(t))q.SetValue(c,Conv(q.GetValue(x,null),j,path+"."+q.Name),null);return c;}
 static void Num(object item,Job j,string path){ // position numbers inside an appended entry
  if(j.K==0)return;var t=item.GetType();
  if(path.EndsWith(".SelectionItemGroups")){var vs=(IList)t.GetProperty("Variations").GetValue(item,null);for(int i=0;i<vs.Count;i++){var v=vs[i];var q=v.GetType().GetProperty("MappedIndex");q.SetValue(v,Convert.ChangeType(Convert.ToInt64(q.GetValue(v,null))+j.K,q.PropertyType),null);vs[i]=v;}}
  if(path=="UIWidgetBlueprint.PropertyConnections"&&j.Asset.EndsWith("/vehiclehudroot")){
   Shift(item,"Target","TargetFieldId","TargetField","Compare",j);Shift(item,"Source","SourceFieldId","SourceField","Out",j);}}
 static void Shift(object c,string end,string id,string name,string word,Job j){
  var t=c.GetType();var r=(PointerRef)t.GetProperty(end).GetValue(c,null);if(r.Type!=PointerRefType.Internal||r.Internal.GetType().Name!="BFMultiCompareStringEntityData")return;
  int z=-1;for(int i=0;i<j.D;i++)if((int)t.GetProperty(id).GetValue(c,null)==H(word+(j.K0+i)))z=i;if(z<0)return;int n=H(word+(j.K0+z+j.K));t.GetProperty(id).SetValue(c,n,null);
  var q=t.GetProperty(name);if(q!=null)q.SetValue(c,q.PropertyType==typeof(string)?(object)("0x"+n.ToString("x8")):new CString("0x"+n.ToString("x8")),null);j.Log.Add("number "+word+(j.K0+z+j.K));}
 static bool Rule(object b,object v,object m,PropertyInfo q,Job j){
  if(b.GetType().Name=="BFMultiCompareStringEntityData"&&q.Name=="CompareCount"){long d=Convert.ToInt64(q.GetValue(v,null))-Convert.ToInt64(q.GetValue(b,null));if(d!=j.D)return false;q.SetValue(m,Convert.ChangeType(Convert.ToInt64(q.GetValue(m,null))+d,q.PropertyType),null);return true;}
  return false;}
 static void Put(object b,object v,object m,string path,Job j,Dictionary<object,string> n){
  foreach(var q in Props(b.GetType())){var x=q.GetValue(b,null);var y=q.GetValue(v,null);var p=path+"."+q.Name;if(Text(x,null,n,0)==Text(y,j.P,n,0))continue;
   if(Rule(b,v,m,q,j)){j.Log.Add("rule "+p);continue;}
   var lx=x as IList;
   if(lx==null){if(x==null||y==null||x is PointerRef||Leaf(x.GetType()))throw Bad(j,p,"changed, not added: "+Text(x,null,n,0)+" > "+Text(y,j.P,n,0));
    var z=q.GetValue(m,null);Put(x,y,z,p,j,n);q.SetValue(m,z,null);continue;}
   var ly=(IList)y;var lm=(IList)q.GetValue(m,null);
   if(q.Name=="Identifiers"&&path.EndsWith(".UnlockIdTable")){var have=new HashSet<uint>(lx.Cast<uint>());var add=ly.Cast<uint>().Where(i=>!have.Contains(i)).ToList();if(ly.Count!=lx.Count+add.Count)throw Bad(j,p,"identifiers lost");
    var cur=lm.Cast<uint>().ToList();if(add.Any(cur.Contains))throw Bad(j,p,"unlock number used by two cars");bool sorted=true;for(int i=1;i<cur.Count;i++)if(cur[i]<cur[i-1])sorted=false;if(!sorted)throw Bad(j,p,"not sorted");
    cur.AddRange(add);cur.Sort();lm.Clear();foreach(var i in cur)lm.Add(i);j.Log.Add("sorted +"+add.Count+" "+p);continue;}
   if(ly.Count<=lx.Count)throw Bad(j,p,"list changed without growing");
   for(int i=0;i<lx.Count;i++)if(Text(lx[i],null,n,0)!=Text(ly[i],j.P,n,0))throw Bad(j,p+"["+i+"]","existing entry changed");
   for(int i=lx.Count;i<ly.Count;i++){var c=Conv(ly[i],j,p);Num(c,j,p);lm.Add(c);}
   if(lm!=q.GetValue(m,null))q.SetValue(m,lm,null);
   j.Log.Add("append +"+(ly.Count-lx.Count)+" "+p);}}
 public static List<string> Apply(string asset,EbxAsset b,EbxAsset v,EbxAsset m,int k){
  var j=new Job{Asset=asset.ToLowerInvariant(),B=b,V=v,M=m,K=k,P=Pair(b,v)};if(j.P.Lost.Count>0)throw Bad(j,"","objects removed");
  foreach(var x in Pair(b,m).ToBase)j.BtoM[x.Value]=x.Key;foreach(var x in j.P.Added)j.New.Add(x);
  var n=Names(b,"#");foreach(var q in Names(v,"+"))if(!j.P.ToBase.ContainsKey(q.Key))n[q.Key]=q.Value;
  var mc=b.Objects.FirstOrDefault(o=>o.GetType().Name=="BFMultiCompareStringEntityData");if(mc!=null){j.K0=Convert.ToInt32(mc.GetType().GetProperty("CompareCount").GetValue(mc,null));var mv=j.V.Objects.First(o=>o.GetType().Name=="BFMultiCompareStringEntityData");j.D=Convert.ToInt32(mv.GetType().GetProperty("CompareCount").GetValue(mv,null))-j.K0;}
  foreach(var x in j.P.ToBase.ToList()){if(Props(x.Value.GetType()).All(q=>Text(q.GetValue(x.Value,null),null,n,0)==Text(q.GetValue(x.Key,null),j.P,n,0)))continue;
   object t;if(!j.BtoM.TryGetValue(x.Value,out t))throw Bad(j,n[x.Value],"changed object missing in the shared copy");Put(x.Value,x.Key,t,x.Value.GetType().Name,j,n);}
  var used=new HashSet<uint>();var fp=typeof(object);foreach(var o in m.Objects){var f=o.GetType().GetProperty("Flags");if(f!=null&&f.PropertyType==typeof(uint))used.Add((uint)f.GetValue(o,null));}
  foreach(var o in j.P.Added){foreach(var q in Props(o.GetType()))q.SetValue(o,Conv(q.GetValue(o,null),j,o.GetType().Name+"."+q.Name),null);
   {var f=o.GetType().GetProperty("Flags");if(f!=null&&f.PropertyType==typeof(uint)){var u=(uint)f.GetValue(o,null);if(u!=0){while(used.Contains(u))u++;used.Add(u);f.SetValue(o,u,null);}}}
   m.AddObject(o,false);j.Log.Add("object "+n[o]);}
  m.Update();return j.Log;}
}
