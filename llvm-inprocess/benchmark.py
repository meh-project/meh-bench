#!/usr/bin/env python3
"""Measure matched llc-process and in-process code generation runs."""

import argparse
import concurrent.futures
import pathlib
import re
import shutil
import statistics
import subprocess
import sys
import time


def invoke(command):
	return subprocess.run(command, check=True, text=True, capture_output=True)


def in_process(driver, triple, inputs, out_dir):
	out_dir.mkdir(parents=True, exist_ok=True)
	start = time.perf_counter()
	result = invoke([str(driver), "--triple", triple, "--out-dir", str(out_dir),
					 *map(str, inputs)])
	total_ms = (time.perf_counter() - start) * 1000
	fields = dict(re.findall(r"(setup|codegen|total)_ms=([0-9.]+)", result.stdout))
	fields["total"] = total_ms
	shutil.rmtree(out_dir)
	return {key: float(value) for key, value in fields.items()}


def external_processes(llc, triple, inputs, out_dir):
	out_dir.mkdir(parents=True, exist_ok=True)
	profile_dir = out_dir.with_name(out_dir.name + "-profile")
	profile_dir.mkdir(parents=True, exist_ok=True)
	profile_commands = [[str(llc), "-time-passes", "-filetype=obj", "-O2",
				 "-relocation-model=pic", "--mtriple=" + triple, str(path), "-o",
				 str(profile_dir / f"shard-{index}.o")]
				for index, path in enumerate(inputs)]
	with concurrent.futures.ThreadPoolExecutor(max_workers=len(profile_commands)) as pool:
		profile_results = list(pool.map(invoke, profile_commands))
	parse_times = []
	codegen_times = []
	for result in profile_results:
		# llc's pass timer reports backend passes first and IR parsing second.
		times = re.findall(r"Total Execution Time: [0-9.]+ seconds \(([0-9.]+) wall clock\)", result.stderr)
		if len(times) < 2:
			raise RuntimeError("llc -time-passes output did not include backend and parse timings")
		codegen_times.append(float(times[0]) * 1000)
		parse_times.append(float(times[-1]) * 1000)
	shutil.rmtree(profile_dir)
	commands = [[str(llc), "-filetype=obj", "-O2", "-relocation-model=pic",
				 "--mtriple=" + triple, str(path), "-o",
				 str(out_dir / f"shard-{index}.o")]
				for index, path in enumerate(inputs)]
	start = time.perf_counter()
	with concurrent.futures.ThreadPoolExecutor(max_workers=len(commands)) as pool:
		list(pool.map(invoke, commands))
	total_ms = (time.perf_counter() - start) * 1000
	shutil.rmtree(out_dir)
	return {"setup": max(parse_times), "codegen": max(codegen_times), "total": total_ms}


def report(name, samples):
	print(f"\n{name}")
	for index, sample in enumerate(samples, 1):
		print("run %d: setup %.1f ms, codegen %.1f ms, total %.1f ms" %
			  (index, sample["setup"], sample["codegen"], sample["total"]))
	for phase in ("setup", "codegen", "total"):
		print("median %s: %.1f ms" %
			  (phase, statistics.median(sample[phase] for sample in samples)))


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument("--driver", required=True, type=pathlib.Path)
	parser.add_argument("--work", required=True, type=pathlib.Path)
	parser.add_argument("--llvm-bin", default="/opt/homebrew/opt/llvm/bin", type=pathlib.Path)
	parser.add_argument("--triple", default="arm64-apple-darwin")
	parser.add_argument("--workers", type=int, default=10)
	parser.add_argument("--runs", type=int, default=5)
	args = parser.parse_args()
	whole = [args.work / "whole.bc"]
	shards = [args.work / "shards" / f"shard-{index}.bc" for index in range(args.workers)]
	for path in whole + shards:
		if not path.is_file():
			parser.error(f"missing prepared bitcode: {path}; run prepare.py first")
	sets = [("llc x1", "llc", whole), ("in-process x1", "inproc", whole),
			("llc xN", "llc", shards), ("in-process xN", "inproc", shards)]
	for name, mode, inputs in sets:
		samples = []
		for run_number in range(args.runs):
			out = args.work / "objects" / f"{mode}-{len(inputs)}-{run_number}"
			if mode == "inproc":
				samples.append(in_process(args.driver, args.triple, inputs, out))
			else:
				samples.append(external_processes(args.llvm_bin / "llc", args.triple, inputs, out))
		report(name, samples)


if __name__ == "__main__":
	try:
		main()
	except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
		print(f"error: {error}", file=sys.stderr)
		sys.exit(1)
