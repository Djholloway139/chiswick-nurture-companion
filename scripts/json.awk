# Strict JSON parser for transport envelopes. Product policy does not belong here.
function fail() { bad=1; exit 1 }
function parse(src,    k) {
  for(k in vals) delete vals[k]
  for(k in types) delete types[k]
  for(k in sizes) delete sizes[k]
  for(k in seen) delete seen[k]
  objects=0; s=src; p=1; value("",0); ws()
  if(p<=length(s)) fail()
}
function pointer(key) { gsub(/~/,"~0",key); gsub(/\//,"~1",key); return key }
function uuid(v,    a,n,i) {
  n=split(v,a,"-"); if(n!=5) return 0
  for(i=1;i<=5;i++) if(a[i] !~ /^[0-9a-fA-F]+$/) return 0
  return length(a[1])==8 && length(a[2])==4 && length(a[3])==4 && length(a[4])==4 && length(a[5])==12
}
function textlength(v,    i,c,n,e) {
  if(v !~ /[\\\200-\377]/) return length(v)
  n=0
  for(i=1;i<=length(v);i++) {
    c=substr(v,i,1)
    if(c=="\\") {
      e=substr(v,++i,1)
      if(e=="u") i+=4
    } else if(c ~ /^[\200-\277]$/) continue
    n++
  }
  return n
}
# The published upload schemas use this JSON Schema subset. Constraints are
# read from the fetched schema, never a second product schema in this kit.
function valid(sp,dp,    i,k,tail,t,fmt) {
  if(st[sp "/anyOf"]=="array") {
    for(i=0;i<(ss[sp "/anyOf"]+0);i++) if(valid(sp "/anyOf/" i,dp)) return 1
    return 0
  }
  t=sv[sp "/type"]
  if(t=="boolean") { if(types[dp]!="true" && types[dp]!="false") return 0 }
  else if(t!="" && types[dp]!=t) return 0
  if(st[sp "/const"]!="" && (st[sp "/const"]!=types[dp] || sv[sp "/const"]!=vals[dp])) return 0
  if(t=="string") {
    if(st[sp "/minLength"]!="" && textlength(vals[dp])<(sv[sp "/minLength"]+0)) return 0
    if(st[sp "/maxLength"]!="" && textlength(vals[dp])>(sv[sp "/maxLength"]+0)) return 0
    fmt=sv[sp "/format"]
    if(fmt=="uuid" && !uuid(vals[dp])) return 0
    if(fmt=="date-time" && vals[dp] !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9](\.[0-9]+)?(Z|[+-][0-9][0-9]:[0-9][0-9])$/) return 0
  }
  if(t=="object") {
    for(i=0;i<(ss[sp "/required"]+0);i++) if(types[dp "/" pointer(sv[sp "/required/" i])]=="") return 0
    for(k in types) {
      if(types[k]=="") continue
      if(substr(k,1,length(dp)+1)!=dp "/") continue
      tail=substr(k,length(dp)+2)
      if(index(tail,"/")) continue
      if(st[sp "/properties/" tail]=="") {
        if(sv[sp "/additionalProperties"]=="false") return 0
      } else if(!valid(sp "/properties/" tail,k)) return 0
    }
  }
  return 1
}
function quote(v,    i,j,c,out) {
  out="\""
  for(i=1;i<=length(v);i++) {
    c=substr(v,i,1)
    if(c=="\\" || c=="\"") out=out "\\" c
    else if(c=="\n") out=out "\\n"
    else if(c=="\r") out=out "\\r"
    else if(c=="\t") out=out "\\t"
    else if(c ~ /[[:cntrl:]]/) {
      for(j=1;j<32;j++) if(sprintf("%c",j)==c) { out=out sprintf("\\u%04x",j); break }
      if(j==32) out=out c
    }
    else out=out c
  }
  return out "\""
}
function ws() { while(p<=length(s) && substr(s,p,1) ~ /^[ \t\r\n]$/) p++ }
function str(    c,v,e,i) {
  if(substr(s,p++,1)!="\"") fail()
  v=""
  while(p<=length(s)) {
    c=substr(s,p++,1)
    if(c=="\"") return v
    if(c ~ /[[:cntrl:]]/) fail()
    if(c=="\\") {
      e=substr(s,p++,1)
      if(e=="u") {
        # Shell command extraction accepts literal text and escaped quotes,
        # slashes and backslashes. Refuse other escapes rather than alter them.
        if(mode=="string-at-path") fail()
        for(i=0;i<4;i++) if(substr(s,p+i,1)!~/^[0-9a-fA-F]$/) fail()
        v=v "\\u" substr(s,p,4); p+=4
      } else {
        if(e!~/^["\\\/bfnrt]$/) fail()
        if(mode=="string-at-path") {
          if(e!~/^["\\\/]$/) fail()
          v=v e
        }
        else if(e=="n" || e=="r" || e=="t") v=v " "
        else v=v "\\" e
      }
    } else v=v c
  }
  fail()
}
function value(path,depth,    c,key,n,t,oid) {
  if(depth>100) fail()
  ws(); c=substr(s,p,1)
  if(c=="{") {
    oid=++objects; types[path]="object"
    p++; ws(); if(substr(s,p,1)=="}"){p++;return}
    while(1) {
      ws(); key=str()
      if(seen[oid SUBSEP key]++) fail()
      gsub(/~/,"~0",key); gsub(/\//,"~1",key)
      ws(); if(substr(s,p++,1)!=":") fail()
      value(path "/" key,depth+1); ws(); c=substr(s,p++,1)
      if(c=="}") return
      if(c!=",") fail()
    }
  }
  if(c=="[") {
    types[path]="array"; p++; n=0; ws()
    if(substr(s,p,1)=="]") p++
    else while(1) {
      value(path "/" n,depth+1); n++; ws(); c=substr(s,p++,1)
      if(c=="]") break
      if(c!=",") fail()
    }
    sizes[path]=n; return
  }
  if(c=="\"") { vals[path]=str(); types[path]="string"; return }
  t=substr(s,p)
  if(match(t,/^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?/)) {
    vals[path]=substr(t,1,RLENGTH); types[path]="number"; p+=RLENGTH;return
  }
  if(substr(t,1,4)=="true" || substr(t,1,4)=="null") {
    vals[path]=substr(t,1,4); types[path]=vals[path]; p+=4; return
  }
  if(substr(t,1,5)=="false") { vals[path]="false";types[path]="false";p+=5;return }
  fail()
}
{ s=s $0 "\n" }
END {
  if(bad) exit 1
  if(mode=="upload-body") {
    # Encode metadata only. Base64 never passes through this parser.
    body="{" quote("name") ":" quote(ENVIRON["UPLOAD_NAME"]) "," quote("mime_type") ":" quote(ENVIRON["UPLOAD_MIME"])
    if(ENVIRON["UPLOAD_REFERENCE"]!="") body=body "," quote("upload_reference") ":" quote(ENVIRON["UPLOAD_REFERENCE"])
    if(prefix) printf "%s,%s:\"",body,quote("content_base64")
    else print body "}"
    exit
  }
  if(mode=="schema-validate") {
    input=s; schema=""
    while((getline line < schema_file)>0) schema=schema line "\n"
    close(schema_file); parse(schema)
    if(types[""]!="object" || (types["/type"]!="string" && types["/anyOf"]!="array")) exit 1
    for(k in vals) sv[k]=vals[k]
    for(k in types) st[k]=types[k]
    for(k in sizes) ss[k]=sizes[k]
    parse(input)
    if(!valid("","")) exit 1
    exit
  }
  if(mode=="hook-session" && s ~ /^[ \t\r\n]*$/) { print "fallback"; exit }
  p=1; value("",0); ws()
  if(p<=length(s)) exit 1
  if(mode=="number-at-path") {
    if(types[target_path]!="number") exit 1
    print vals[target_path]
  }
  if(mode=="string-at-path") {
    if(types[target_path]!="string" || vals[target_path]=="") exit 1
    print vals[target_path]
  }
  if(mode=="object-member") {
    if(types[""]!="object" || types["/" member]=="") exit 1
  }
  if(mode=="hook-session") {
    if(types[""]!="object") exit 1
    if(types["/session_id"]=="") print "fallback"
    else {
      sid=vals["/session_id"]
      if(types["/session_id"]!="string" || length(sid)>128 || sid !~ /^[a-zA-Z0-9_-]+$/) exit 1
      print "sid-" sid
    }
  }
  if(mode=="discovery") {
    if(types[""]!="object" || types["/jsonrpc"]!="string" || vals["/jsonrpc"]!="2.0" ||
       types["/id"]!="number" || vals["/id"]!="1" || types["/error"]!="" ||
       types["/result"]!="object" || types["/result/tools"]!="array") exit 1
    n=sizes["/result/tools"]
    for(i=0;i<n;i++) {
      base="/result/tools/" i
      if(types[base "/name"]!="string" || types[base "/description"]!="string" ||
         types[base "/inputSchema"]!="object") exit 1
    }
    if(types["/result/nextCursor"]!="" && types["/result/nextCursor"]!="null") print "partial"
    else print n
  }
  if(mode=="error") {
    if(types["/error"]=="string") print vals["/error"]
    else if(types["/error/message"]=="string") print vals["/error/message"]
    else if(vals["/result/isError"]=="true" &&
            types["/result/content/0/text"]=="string") print vals["/result/content/0/text"]
    else exit 1
  }
}
