"""Replay the 16x16 directed tests and all 10,000 unique random cases."""
from concurrent.futures import ThreadPoolExecutor
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import time

from array_vectors import write_cases

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "build" / "g8"
LOCAL = Path(os.environ["LOCALAPPDATA"]) / "Programs/IcarusVerilog/bin"

def tool(name):
    return shutil.which(name) or str(LOCAL / (name + ".cmd"))

def run(*args, marker="", negative=False, cwd=None, raw=None):
    result = subprocess.run(raw or args, cwd=cwd or OUT, capture_output=True, text=True,
                            errors="replace", timeout=1800)
    if (result.returncode != 0) != negative or marker not in result.stdout:
        raise RuntimeError(f"{args} exit={result.returncode}\n{result.stdout}\n{result.stderr}")
    return result.stdout

def simulate(vectors, count, *args, xsim=None):
    start = time.monotonic()
    marker = f"PASS array cases={count} outputs={256*count} "
    if xsim:
        # Each batch has its own snapshot directory and simulator logs.
        work = OUT / vectors.stem
        work.mkdir(exist_ok=True)
        shutil.copytree(OUT/"xsim.dir",work/"xsim.dir",dirs_exist_ok=True)
        output = run(cwd=work,raw=f'cmd.exe /d /c {xsim} g8 '
                     f'-testplusarg "vectors=../{vectors.name}" -runall',marker=marker)
    else:
        output = run(tool("vvp"), "array16.vvp", f"+vectors={vectors.name}", *args,
                     marker=marker)
    return f"{vectors.name}, {time.monotonic()-start:.1f}s\n{output}"

def main():
    global OUT
    parser = argparse.ArgumentParser()
    parser.add_argument("--xsim-bin", type=Path)
    parser.add_argument("--jobs", type=int, default=6)
    options = parser.parse_args()
    xsim_bin = options.xsim_bin
    if xsim_bin:
        OUT = ROOT/"build"/"g8-xsim-verify"
    OUT.mkdir(parents=True, exist_ok=True)
    print(run(tool("iverilog"), "-V", marker="Icarus Verilog version").splitlines()[0])
    for file in ["rtl/pe.sv","rtl/systolic_array.sv","sim/tb_array.sv","golden.py",
                 "array_vectors.py","run_g8.py"]:
        print(file, hashlib.sha256((ROOT/file).read_bytes()).hexdigest())
    run(tool("iverilog"), "-g2012", "-s", "tb_array", "-Ptb_array.D=16",
        "-o", "array16.vvp", "../../rtl/pe.sv", "../../rtl/systolic_array.sv",
        "../../sim/tb_array.sv")
    directed = OUT / "directed.txt"
    write_cases(directed,0,16)
    print(run(tool("vvp"), "array16.vvp", f"+vectors={directed.name}", "+bad_answer",
              marker="expected=1 got=0", negative=True))
    print("PASS expected rejection")
    wave = OUT / "array16.vcd"
    wave.unlink(missing_ok=True)
    print(simulate(directed, 5, "+wave=array16.vcd"))
    if wave.stat().st_size < 500:
        raise RuntimeError("missing waveform")
    if xsim_bin:
        for executable in ("xsim.bat","xvlog.bat","xelab.bat"):
            if not (xsim_bin/executable).is_file():
                raise RuntimeError(f"missing {executable} in {xsim_bin}")
        print(run(str(xsim_bin/"xvlog.bat"),"-sv","../../rtl/pe.sv",
                  "../../rtl/systolic_array.sv","../../sim/tb_array.sv"))
        print(run(raw=f'cmd.exe /d /c {xsim_bin/"xelab.bat"} tb_array '
                  '-generic_top "D=16" -s g8 -mt 2',marker="Built simulation snapshot"))
        print(simulate(directed,5,xsim=xsim_bin/"xsim.bat"))
    seen = set()
    batch_count = 500
    with ThreadPoolExecutor(max_workers=options.jobs) as pool:
        jobs = []
        for start in range(0,10000,batch_count):
            vectors = OUT / f"case-{start:05d}.txt"
            write_cases(vectors,batch_count,16,start,seen)
            jobs.append(pool.submit(simulate,vectors,batch_count,
                                    xsim=xsim_bin/"xsim.bat" if xsim_bin else None))
        if len(seen) != 10000:
            raise RuntimeError("case manifest incomplete")
        for job in jobs:
            print(job.result(),flush=True)
    print("PASS G8 random=10000 outputs=2560000 failed=0 skipped=0")

if __name__ == "__main__":
    main()
