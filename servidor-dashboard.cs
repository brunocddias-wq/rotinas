// Servidor local do Dashboard Follow-ups (somente localhost). Compilado pelo csc.exe do proprio Windows.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;

static class Servidor
{
    const string Origem = "http://localhost:8771";
    static Process worker; static string pasta, arqIndex, arqJson;
    static readonly object trava = new object();

    static void Main(string[] args)
    {
        pasta = Path.GetFullPath(args.Length > 0 ? args[0] : Directory.GetCurrentDirectory());
        arqIndex = Path.Combine(pasta, "index.html");
        arqJson = Path.Combine(pasta, "follow-ups.json");
        bool quieto = false;
        foreach (string a in args) if (a == "--quieto") quieto = true;

        const string stopKey = "Local\\PainelRotinasPararV1";
        if (Array.IndexOf(args,"--parar")>=0) {
            EventWaitHandle e;
            if(EventWaitHandle.TryOpenExisting(stopKey,out e))using(e)e.Set();
            return;
        }
        bool novo;
        Mutex m = new Mutex(true, "Local\\PainelRotinasServidorV1", out novo);
        if (!novo) { if (!quieto) Abrir(); return; }

        HttpListener l = new HttpListener();
        l.Prefixes.Add(Origem + "/");
        try { l.Start(); }
        catch (Exception e)
        {
            string aviso="O painel não conseguiu usar a porta 8771. Feche outra cópia de Rotinas, se houver, e abra o atalho novamente. Se persistir, reinicie o Windows e consulte erro-servidor.txt."; if(!quieto)System.Windows.Forms.MessageBox.Show(aviso,"Painel local"); File.WriteAllText(Path.Combine(pasta, "erro-servidor.txt"), aviso+Environment.NewLine+e.Message);
            return;
        }
        var stop = new EventWaitHandle(false, EventResetMode.AutoReset,stopKey);
        ThreadPool.QueueUserWorkItem(delegate(object unused) {stop.WaitOne();lock(trava){l.Stop();}});
        if (!quieto) Abrir();

        while (true)
        {
            HttpListenerContext c;
            try { c = l.GetContext(); } catch { break; }
            ThreadPool.QueueUserWorkItem(delegate(object o) { Tratar((HttpListenerContext)o); }, c);
        }
        GC.KeepAlive(m);
    }

    static void Abrir()
    {
        string url = Origem + "/";
        string[] candidatos = new string[] {
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Google\Chrome\Application\chrome.exe"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Google\Chrome\Application\chrome.exe"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Microsoft\Edge\Application\msedge.exe"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Microsoft\Edge\Application\msedge.exe")
        };
        foreach (string c in candidatos)
        {
            if (File.Exists(c))
            {
                try { Process.Start(c, "--app=" + url); return; } catch { }
            }
        }
        try { Process.Start(url); } catch { }
    }

    static byte[] Ler(string arq)
    {
        using (FileStream f = new FileStream(arq, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
        using (MemoryStream ms = new MemoryStream())
        {
            f.CopyTo(ms);
            return ms.ToArray();
        }
    }

    static void Enviar(HttpListenerResponse r, int codigo, byte[] corpo, string tipo)
    {
        r.StatusCode = codigo;
        r.ContentType = tipo;
        r.Headers.Add("Cache-Control", "no-store");
        if (corpo != null && corpo.Length > 0)
        {
            r.ContentLength64 = corpo.Length;
            r.OutputStream.Write(corpo, 0, corpo.Length);
        }
        r.OutputStream.Close();
    }

    static string Tag(byte[] data) {
        using (var hash=System.Security.Cryptography.SHA256.Create())
            return "\""+Convert.ToBase64String(hash.ComputeHash(data))+"\"";
    }
    static void Tratar(HttpListenerContext ctx)
    {
        HttpListenerResponse resp = ctx.Response;
        try
        {
            HttpListenerRequest req = ctx.Request;
            string host = req.Headers["Host"];
            string origem = req.Headers["Origin"];
            if (host != "localhost:8771" && host != "127.0.0.1:8771") { Enviar(resp, 403, null, "text/plain"); return; }
            if (origem != null && origem != Origem && origem != "http://127.0.0.1:8771") { Enviar(resp, 403, null, "text/plain"); return; }

            string caminho = req.Url.AbsolutePath;
            string metodo = req.HttpMethod;
            if(metodo=="GET" && caminho=="/voz"){
                string voz=Path.Combine(pasta,"voz.json");
                Enviar(resp,200,File.Exists(voz)?Ler(voz):Encoding.UTF8.GetBytes("{}"),"application/json; charset=utf-8");return;
            }
            if (metodo=="GET" && caminho=="/saude") {
                Enviar(resp,200,Encoding.UTF8.GetBytes("rotinas-v4"),"text/plain");return;
            }
            if(caminho=="/perfil" && (metodo=="PUT" || metodo=="GET")){
                string perfil=Path.Combine(pasta,"nome.txt");
                lock(trava){
                    if(metodo=="PUT"){
                        if(origem!=Origem || req.Headers["X-Painel"]!="local"){Enviar(resp,403,null,"text/plain");return;}
                        if(req.ContentLength64<1 || req.ContentLength64>300){Enviar(resp,400,null,"text/plain");return;}
                        string nome;
                        using(var reader=new StreamReader(req.InputStream,new UTF8Encoding(false,true),false)) nome=reader.ReadToEnd().Trim();
                        if(nome.Length==0 || nome.Length>60 || Array.Exists(nome.ToCharArray(),char.IsControl)){Enviar(resp,400,null,"text/plain");return;}
                        File.WriteAllText(perfil+".tmp",nome);
                        if(File.Exists(perfil))File.Replace(perfil+".tmp",perfil,null);else File.Move(perfil+".tmp",perfil);
                    }
                    Enviar(resp,200,Encoding.UTF8.GetBytes(File.Exists(perfil)?File.ReadAllText(perfil).Trim():""),"text/plain; charset=utf-8");
                }
                return;
            }

            if ((metodo=="POST" && caminho=="/atualizar") || (metodo=="GET" && caminho=="/andamento")) {
                if (metodo=="POST" && (origem!=Origem || req.Headers["X-Painel"]!="local")){Enviar(resp,403,null,"text/plain");return;}
                lock(trava){
                    bool busy=worker!=null&&!worker.HasExited;
                    if(!busy){
                        try{using(File.Open(Path.Combine(pasta,"rodando.lock"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){}}
                        catch(IOException){busy=true;}
                    }
                    if(metodo=="POST"&&!busy){
                        var exe=File.ReadAllText(Path.Combine(pasta,"runtime.txt")).Trim();
                        if(!Path.IsPathRooted(exe)||!String.Equals(Path.GetFileName(exe),"pwsh.exe",StringComparison.OrdinalIgnoreCase))throw new Exception("PowerShell ausente");
                        var psi=new ProcessStartInfo(exe,"-NoProfile -NonInteractive -File \""+Path.Combine(pasta,"Scan.ps1")+"\"");
                        psi.CreateNoWindow=true;psi.WorkingDirectory=pasta;psi.UseShellExecute=false;
                        if(worker!=null)worker.Dispose();
                        worker=Process.Start(psi);busy=true;
                    }
                    string log=Path.Combine(pasta,"ciclo.txt");
                    string[] linhas=File.Exists(log)?File.ReadAllLines(log):new string[0];string result=busy?"aguarde":(linhas.Length>0&&linhas[linhas.Length-1].Contains(" fim lastScanAt=")?"ok":"erro");
                    Enviar(resp,200,Encoding.UTF8.GetBytes(result),"text/plain");
                }
                return;
            }

            if (metodo == "GET" && (caminho == "/" || caminho == "/index.html"))
                Enviar(resp, 200, Ler(arqIndex), "text/html; charset=utf-8");
            else if (metodo == "GET" && caminho == "/follow-ups.json")
            {
                byte[] current = Ler(arqJson);
                resp.Headers["ETag"] = Tag(current);
                Enviar(resp, 200, current, "application/json; charset=utf-8");
            }
            else if (metodo == "PUT" && caminho == "/follow-ups.json")
            {
                byte[] dados;
                using (MemoryStream ms = new MemoryStream()) { req.InputStream.CopyTo(ms); dados = ms.ToArray(); }
                string txt = new UTF8Encoding(false).GetString(dados);
                JavaScriptSerializer ser = new JavaScriptSerializer();
                ser.MaxJsonLength = int.MaxValue;
                Dictionary<string, object> obj = ser.DeserializeObject(txt) as Dictionary<string, object>;
                if (obj == null || !obj.ContainsKey("tasks")) throw new Exception("JSON sem tasks");
                lock (trava)
                {
                    if (origem!=Origem || req.Headers["If-Match"]!=Tag(Ler(arqJson))) {Enviar(resp,412,null,"text/plain");return;}
                    resp.Headers["ETag"]=Tag(dados);
                    string bak = Path.Combine(pasta, "follow-ups.json.pre-dashboard-" + DateTime.Now.ToString("yyyyMMdd") + ".bak");
                    if (!File.Exists(bak) && File.Exists(arqJson)) File.Copy(arqJson, bak);
                    string tmp = arqJson + ".tmp";
                    File.WriteAllBytes(tmp, dados);
                    if (File.Exists(arqJson)) File.Replace(tmp, arqJson, null);
                    else File.Move(tmp,arqJson);
                }
                Enviar(resp, 200, Encoding.UTF8.GetBytes("ok"), "text/plain");
            }
            else Enviar(resp, 404, null, "text/plain");
        }
        catch (Exception e)
        {
            try { Enviar(resp, 500, Encoding.UTF8.GetBytes(e.Message), "text/plain"); } catch { }
        }
    }
}





