#include <algorithm>
#include <chrono>
#include <functional>
#include <iostream>
#include <memory>
#include <string>
#include <thread>
#include <vector>

#include <llvm/Bitcode/BitcodeReader.h>
#include <llvm/IR/LegacyPassManager.h>
#include <llvm/IR/Module.h>
#include <llvm/MC/TargetRegistry.h>
#include <llvm/Support/FileSystem.h>
#include <llvm/Support/MemoryBuffer.h>
#include <llvm/Support/TargetSelect.h>
#include <llvm/Support/raw_ostream.h>
#include <llvm/Target/TargetMachine.h>
#include <llvm/TargetParser/Triple.h>

namespace {

using Clock = std::chrono::steady_clock;

struct WorkerResult {
  std::chrono::nanoseconds setup{};
  std::chrono::nanoseconds codegen{};
  std::string error;
};

void lowerShard(const std::string &input, const std::string &output,
                const std::string &triple, unsigned worker,
                WorkerResult &result) {
  const auto setupStart = Clock::now();
  llvm::LLVMContext context;
  const llvm::Triple targetTriple(triple);
  auto buffer = llvm::MemoryBuffer::getFile(input);
  if (!buffer) {
    result.error = "cannot read " + input + ": " + buffer.getError().message();
    return;
  }
  auto parsed = llvm::parseBitcodeFile((*buffer)->getMemBufferRef(), context);
  if (!parsed) {
    result.error =
        "cannot parse " + input + ": " + llvm::toString(parsed.takeError());
    return;
  }
  std::unique_ptr<llvm::Module> module = std::move(*parsed);
  module->setTargetTriple(targetTriple);

  std::string targetError;
  const llvm::Target *target =
      llvm::TargetRegistry::lookupTarget(targetTriple, targetError);
  if (target == nullptr) {
    result.error = "cannot find target: " + targetError;
    return;
  }
  llvm::TargetOptions options;
  std::unique_ptr<llvm::TargetMachine> machine(target->createTargetMachine(
      targetTriple, "generic", "", options, llvm::Reloc::PIC_));
  if (!machine) {
    result.error =
        "cannot create target machine for worker " + std::to_string(worker);
    return;
  }
  module->setDataLayout(machine->createDataLayout());
  std::error_code error;
  llvm::raw_fd_ostream object(output, error, llvm::sys::fs::OF_None);
  if (error) {
    result.error = "cannot create " + output + ": " + error.message();
    return;
  }
  llvm::legacy::PassManager passes;
  if (machine->addPassesToEmitFile(passes, object, nullptr,
                                   llvm::CodeGenFileType::ObjectFile)) {
    result.error = "target cannot emit object files";
    return;
  }
  result.setup = Clock::now() - setupStart;
  const auto codegenStart = Clock::now();
  passes.run(*module);
  object.flush();
  result.codegen = Clock::now() - codegenStart;
}

} // namespace

int main(int argc, char **argv) {
  if (argc < 6 || std::string(argv[1]) != "--triple" ||
      std::string(argv[3]) != "--out-dir") {
    std::cerr << "usage: " << argv[0]
              << " --triple <triple> --out-dir <directory> <shard.bc>...\n";
    return 2;
  }
  const std::string triple = argv[2];
  const std::string outputDirectory = argv[4];
  const auto totalStart = Clock::now();
  std::vector<std::string> inputs;
  for (int index = 5; index < argc; ++index)
    inputs.emplace_back(argv[index]);

  // LLVM target registries are process-global. Initialise them once before
  // workers begin; every mutable code-generation object remains worker-local.
  llvm::InitializeAllTargetInfos();
  llvm::InitializeAllTargets();
  llvm::InitializeAllTargetMCs();
  llvm::InitializeAllAsmPrinters();
  llvm::InitializeAllAsmParsers();
  std::vector<WorkerResult> results(inputs.size());
  std::vector<std::thread> workers;
  workers.reserve(inputs.size());
  for (std::size_t index = 0; index < inputs.size(); ++index) {
    const std::string output =
        outputDirectory + "/shard-" + std::to_string(index) + ".o";
    workers.emplace_back(lowerShard, inputs[index], output, triple,
                         static_cast<unsigned>(index),
                         std::ref(results[index]));
  }
  for (auto &worker : workers)
    worker.join();
  const auto total = Clock::now() - totalStart;
  std::chrono::nanoseconds setup{};
  std::chrono::nanoseconds codegen{};
  for (const auto &result : results) {
    if (!result.error.empty()) {
      std::cerr << "error: " << result.error << '\n';
      return 1;
    }
    setup = std::max(setup, result.setup);
    codegen = std::max(codegen, result.codegen);
  }
  auto milliseconds = [](std::chrono::nanoseconds duration) {
    return std::chrono::duration<double, std::milli>(duration).count();
  };
  std::cout << "setup_ms=" << milliseconds(setup)
            << " codegen_ms=" << milliseconds(codegen)
            << " total_ms=" << milliseconds(total) << '\n';
  return 0;
}
