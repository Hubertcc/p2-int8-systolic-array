from pathlib import Path
import os, subprocess, shutil, platform, hashlib
import golden
from array_vectors import write_cases

root = Path(__file__).resolve().parent
out = root / "build"
out.mkdir(exist_ok=True)
os.chdir(out)
tools = Path(os.environ.get("LOCALAPPDATA","."))/"Programs/IcarusVerilog/bin"
def tool(name):
    return shutil.which(name) or str(tools / (name+".cmd"))

def run(*args, marker="", negative=False):
    print(">", *args)
    p = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       text=True, errors="replace", timeout=120)
    print(p.stdout.strip(), "exit=",p.returncode)
    if (p.returncode!=0) != negative or marker not in p.stdout:
        raise RuntimeError("unexpected test result")
    if negative:
        print("PASS expected rejection")

print("Python", platform.python_version(), "NumPy",golden.np.__version__)
for folder in ("rtl","sim","constraints"):
    for f in sorted((root/folder).glob("*")):
        print(f.name,hashlib.sha256(f.read_bytes()).hexdigest())
for f in (root/"golden.py",root/"array_vectors.py",root/"run.py"):
    print(f.name,hashlib.sha256(f.read_bytes()).hexdigest())
golden.verify()
for name, fault, expected, result in [
    ("pe","+fault","MAC mismatch cycle=2","PASS PE cycles=328798"),
    ("tile2","+skew_fault","tile mismatch gap=0 edge=2","PASS tile2 edges=21 outputs=8")]:
    exe = name+".vvp"
    run(tool("iverilog"),"-g2012","-s","tb_"+name,"-o",exe,
        "../rtl/pe.sv","../rtl/tile2.sv","../sim/tb_"+name+".sv")
    run(tool("vvp"),exe,fault,negative=True,marker=expected)
    run(tool("vvp"),exe,marker=result)
    if name=="pe":
        run(tool("vvp"),exe,"+wave",marker="PASS PE cycles=79")
    if (out/(name+".vcd")).stat().st_size<500:
        raise RuntimeError("wave missing")
run(tool("iverilog"),"-V",marker="Icarus Verilog version")
for d in (4,8):
    exe=f"array{d}.vvp"
    run(tool("iverilog"),"-g2012","-s","tb_array",f"-Ptb_array.D={d}","-o",exe,
        "../rtl/pe.sv","../rtl/systolic_array.sv","../sim/tb_array.sv")
    for count in (0,100,1000):
        vectors = out / f"array{d}-{count}.txt"
        write_cases(vectors,count,d)
        args = (tool("vvp"),exe,f"+vectors={vectors.name}")
        if not count:
            run(*args,"+bad_answer",negative=True,marker="expected=1 got=0")
            wave = out / f"array{d}.vcd"
            wave.unlink(missing_ok=True)
            run(*args,f"+wave={wave.name}",marker=f"PASS array cases=5 outputs={5*d*d}")
            if wave.stat().st_size < 500:
                raise RuntimeError("array wave missing")
        else:
            run(*args,marker=f"PASS array cases={count} outputs={count*d*d} ")
run(tool("iverilog"),"-g2012","-s","tb_benchmark","-o","bench.vvp",
    "../rtl/pe.sv","../rtl/systolic_array.sv","../sim/tb_benchmark.sv")
run(tool("vvp"),"bench.vvp",marker="PASS benchmark")
print("ALL PASS")
