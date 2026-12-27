#!/usr/bin/env python3
"""Real npm, local mock registry; no upstream downloads."""
import base64, hashlib, io, json, os, pathlib, shutil, subprocess, tarfile, tempfile, threading
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
from urllib.parse import unquote
root = pathlib.Path(__file__).resolve().parents[1]
manifest = json.loads((root/'plugin/runtime/package.json').read_text())
deps = manifest['dependencies']
runtime_version = manifest['version']
packages = {}
for name, version in deps.items():
    binname = name.split('/')[-1]
    meta = dict(name=name, version=version, bin={binname:'cli.js'})
    buffer = io.BytesIO()
    with tarfile.open(fileobj=buffer, mode='w:gz') as archive:
        for f, contents, mode in [('package.json',json.dumps(meta).encode(),0o644),('cli.js',b'#!/usr/bin/env node\nconsole.log("fixture")\n',0o755)]:
            info = tarfile.TarInfo('package/'+f); info.size=len(contents); info.mode=mode
            archive.addfile(info, io.BytesIO(contents))
    packages[name] = (meta, buffer.getvalue())
requests=[]
class Registry(BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def do_GET(self):
        route=unquote(self.path).lstrip('/'); requests.append(route)
        if route.startswith('tar/'):
            _, idx=route.split('/'); data=list(packages.values())[int(idx)][1]; mime='application/octet-stream'
        elif route in packages:
            meta,data=packages[route]; ver=meta['version']; idx=list(packages).index(route)
            version={**meta,'dist':{'tarball':f'http://127.0.0.1:{self.server.server_port}/tar/{idx}','integrity':'sha512-'+base64.b64encode(hashlib.sha512(data).digest()).decode()}}
            data=json.dumps({'name':route,'dist-tags':{'latest':ver},'versions':{ver:version}}).encode(); mime='application/json'
        else:
            self.send_error(404); return
        self.send_response(200); self.send_header('Content-Type',mime); self.send_header('Content-Length',str(len(data))); self.end_headers(); self.wfile.write(data)
with tempfile.TemporaryDirectory() as t:
    tmp=pathlib.Path(t); home=tmp/'home'; home.mkdir(); shim=tmp/'shim'; shim.mkdir()
    node=shutil.which('node'); (shim/'node').write_text(f'#!/bin/sh\n[ "${{1-}}" = "-e" ] && exit 0\nexec "{node}" "$@"\n'); (shim/'node').chmod(0o755)
    server=ThreadingHTTPServer(('127.0.0.1',0),Registry); threading.Thread(target=server.serve_forever,daemon=True).start()
    try:
        # Build a fixture-compatible lockfile for the copied plugin so the real
        # bundled-lock install path is exercised against the loopback registry.
        plugin=tmp/'plugin'; shutil.copytree(root/'plugin', plugin)
        port=server.server_port
        locked={'name':'workbench-dsh-tui-runtime','version':runtime_version,'lockfileVersion':3,'requires':True,'packages':{}}
        locked['packages']['']={'name':'workbench-dsh-tui-runtime','version':runtime_version,'dependencies':deps}
        for idx,(name,(meta,data)) in enumerate(packages.items()):
            integrity='sha512-'+base64.b64encode(hashlib.sha512(data).digest()).decode()
            locked['packages']['node_modules/'+name]={'version':meta['version'],'resolved':f'http://127.0.0.1:{port}/tar/{idx}','integrity':integrity,'bin':meta['bin']}
        (plugin/'runtime/package-lock.json').write_text(json.dumps(locked))
        env={k:v for k,v in os.environ.items() if not k.lower().startswith('npm_config_')}; env.update(HOME=str(home),XDG_DATA_HOME=str(home/'.local/share'),PATH=str(shim)+':'+os.environ['PATH'],NO_PROXY='127.0.0.1',no_proxy='127.0.0.1')
        (home/'.npmrc').write_text(f'registry=http://127.0.0.1:{port}/\nfetch-retries=0\n')
        target=tmp/'data'; target.mkdir(); alias=home/'.local/share/workbench'; alias.parent.mkdir(parents=True); alias.symlink_to(target)
        install=['bash',str(plugin/'scripts/install-runtime.sh')]
        subprocess.run(install,env=env,check=True,timeout=30)
        runtime=target/'dsh-tui-runtime'; assert (runtime/'package-lock.json').is_file(); assert (runtime/'node_modules/.bin/dsh-tui').exists(); assert not (runtime/'.npm-cache').exists()
        count=len(requests); subprocess.run(install,env=env,check=True,timeout=10); assert count==len(requests)
        # Force a repair attempt to fail and verify that the old runtime survives.
        old=runtime/'sentinel'; old.write_text('preserve')
        (runtime/'node_modules/.bin/dsh-tui').unlink()
        (shim/'npm').write_text('#!/bin/sh\nexit 42\n'); (shim/'npm').chmod(0o755)
        result=subprocess.run(install,env=env,timeout=10)
        assert result.returncode==42 and old.read_text()=='preserve'
        assert not list(target.glob('.dsh-tui-stage.*'))
        print('FAILED INSTALL PRESERVES PREVIOUS RUNTIME PASS')
        print('REAL NPM + CUSTOM USER REGISTRY + RELOCATED RUNTIME + REUSE PASS')
    finally: server.shutdown()
