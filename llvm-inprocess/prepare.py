#!/usr/bin/env python3
"""Prepare matching optimised whole-module and function-shard bitcode."""

import argparse
import pathlib
import subprocess
import sys


def run(command):
	if len(command) > 15:
		print(f"+ {pathlib.Path(command[0]).name} ({len(command) - 1} arguments)", flush=True)
	else:
		print("+", " ".join(map(str, command)), flush=True)
	subprocess.run(command, check=True)


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument("--mehc", default="mehc")
	parser.add_argument("--work", required=True, type=pathlib.Path)
	parser.add_argument("--workers", type=int, default=10)
	parser.add_argument("--llvm-bin", default="/opt/homebrew/opt/llvm/bin")
	args = parser.parse_args()
	if args.workers < 2:
		parser.error("--workers must be at least 2")
	args.work.mkdir(parents=True, exist_ok=True)
	ll = args.work / "mehc.ll"
	whole = args.work / "whole.bc"
	shard_dir = args.work / "shards"
	shard_dir.mkdir(exist_ok=True)
	llvm = pathlib.Path(args.llvm_bin)
	run([args.mehc, "emit-ir", "mehc", "-O", "speed", "-T", "darwin/arm64",
		 "--stdlib", "stdlib", "-o", str(ll), "-F"])
	run([str(llvm / "opt"), "--passes=globaldce,default<O2>", str(ll), "-o", str(whole)])
	nm = subprocess.run([str(llvm / "llvm-nm"), "--defined-only", "--format=posix", str(whole)],
					 check=True, text=True, capture_output=True).stdout
	names = []
	for line in nm.splitlines():
		fields = line.split()
		if len(fields) >= 2 and fields[1] in ("T", "t"):
			name = fields[0]
			if name.startswith("_"):
				name = name[1:]
			names.append(name)
	if len(names) < args.workers:
		raise SystemExit(f"only found {len(names)} functions for {args.workers} shards")
	groups = [names[index::args.workers] for index in range(args.workers)]
	extract = str(llvm / "llvm-extract")
	for shard, functions in enumerate(groups):
		command = [extract]
		if shard == 0:
			command.append("--delete")
			for other in groups[1:]:
				command.extend("--func=" + name for name in other)
		else:
			command.extend("--func=" + name for name in functions)
		command.extend([str(whole), "-o", str(shard_dir / f"shard-{shard}.bc")])
		run(command)
	print(f"prepared {whole} and {args.workers} shards in {shard_dir}")


if __name__ == "__main__":
	try:
		main()
	except subprocess.CalledProcessError as error:
		sys.exit(error.returncode)
