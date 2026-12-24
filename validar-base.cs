using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using Row = System.Collections.Generic.Dictionary<string,object>;

class Validar
{
    static void Require(bool ok, string msg) { if (!ok) throw new Exception(msg); }
    static string Field(Row r, string key) { return r.ContainsKey(key) ? r[key] as string ?? "" : ""; }
    static List<Row> Rows(Row d, string k) {
        Require(d.ContainsKey(k) && d[k] is object[], "Lista ausente ou invalida: "+k);
        var rows=new List<Row>(); var ids=new HashSet<string>();
        foreach(object value in (object[])d[k]){
            Row r=value as Row;
            Require(r!=null && !String.IsNullOrWhiteSpace(Field(r,"id")) && ids.Add(Field(r,"id")), "ID ausente ou duplicado em "+k);
            foreach(string name in new[]{"source","emailSource","teamsSource","responseDraftUrl"}){
                string link=Field(r,name); Uri u;
                if(link.Length>0)Require(Uri.TryCreate(link,UriKind.Absolute,out u) && u.Scheme=="https" && u.Host.Length>0,"Link invalido em "+k+" / "+name);
            }
            rows.Add(r);
        }
        return rows;
    }
    static int Main(string[] args){
        try{
            byte[] bytes=File.ReadAllBytes(args[0]);
            string json=new UTF8Encoding(false,true).GetString(bytes);
            Require(!json.StartsWith("\uFEFF",StringComparison.Ordinal) && !json.Contains("\uFFFD"),"Use UTF-8 sem BOM ou caracteres de substituicao.");
            var ser=new JavaScriptSerializer();ser.MaxJsonLength=int.MaxValue;
            Row d=ser.DeserializeObject(json) as Row;
            Require(d!=null,"Raiz JSON invalida.");
            var tasks=Rows(d,"tasks");var ids=new HashSet<string>();var links=new HashSet<string>();
            foreach(Row r in tasks){
                ids.Add(Field(r,"id"));
                string turn=Field(r,"actionTurn");
                Require(turn=="" || turn=="Eu" || turn=="Outro","actionTurn invalido em "+Field(r,"id"));
                Require((Field(r,"responseDraftUrl")=="")== (Field(r,"responseDraftMessageId")==""),"Rascunho incompleto em "+Field(r,"id"));
            }
            foreach(Row r in Rows(d,"nextSteps")){
                string id=Field(r,"taskId");
                Require(ids.Contains(id) && links.Add(id) && id==Field(r,"id"),"Vinculo invalido em nextSteps: "+id);
            }
            foreach(Row r in tasks)if(r.ContainsKey("requiresNextStep") && Object.Equals(r["requiresNextStep"],true))
                Require(links.Contains(Field(r,"id")),"Falta proximo passo para "+Field(r,"id"));
            foreach(string k in new[]{"agendas","thirdPartyRadar","sugestoes"})Rows(d,k);
            foreach(string k in new[]{"processedEvidence","pendingReads","fontes","exclusoes","prioridades"})
                Require(d.ContainsKey(k) && d[k] is object[],"Lista ausente ou invalida: "+k);
            Console.WriteLine("Base valida. Demandas: "+tasks.Count+". Proximos passos: "+links.Count+".");return 0;
        }catch(Exception e){Console.Error.WriteLine("Falha na validacao: "+e.Message);return 1;}
    }
}