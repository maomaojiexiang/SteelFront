# FrostySdk.Ebx.Vec3 is a struct: a plain "$o.Prop.x=..." does not reach the object.
# Set/Get go through reflection and accept x/y/z as fields *or* properties, any case.
if(!('VecZ' -as [type])){Add-Type -TypeDefinition 'using System;using System.Reflection;
public static class VecZ{
 static object G(object o,string n){var t=o.GetType();
  foreach(var f in t.GetFields())if(string.Equals(f.Name,n,StringComparison.OrdinalIgnoreCase))return f.GetValue(o);
  foreach(var p in t.GetProperties())if(string.Equals(p.Name,n,StringComparison.OrdinalIgnoreCase))return p.GetValue(o,null);
  throw new Exception("Vec3 member "+n+" missing on "+t.FullName);}
 static void S(object o,string n,float val){var t=o.GetType();
  foreach(var f in t.GetFields())if(string.Equals(f.Name,n,StringComparison.OrdinalIgnoreCase)){f.SetValue(o,val);return;}
  foreach(var p in t.GetProperties())if(string.Equals(p.Name,n,StringComparison.OrdinalIgnoreCase)&&p.CanWrite){p.SetValue(o,val,null);return;}
  throw new Exception("Vec3 member "+n+" not writable on "+t.FullName);}
 public static void Set(object o,string prop,float x,float y,float z){var pi=o.GetType().GetProperty(prop);var v=pi.GetValue(o,null);
  S(v,"x",x);S(v,"y",y);S(v,"z",z);pi.SetValue(o,v,null);}
 public static string Get(object o,string prop){var pi=o.GetType().GetProperty(prop);var v=pi.GetValue(o,null);
  return G(v,"x")+","+G(v,"y")+","+G(v,"z");}}'}
