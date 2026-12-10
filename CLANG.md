# Official IBM github account for Apache 2.0 models

> [!TIP]
> https://github.com/ibm-granite
> https://github.com/ibm-granite/granite-code-models , Apache 2.0

# Creating an isolated clang environment

> [!NOTE]
> With download flow, there is no dependency check.
> No redundant rpms are used, yet one needs to collect the minimal closure manually.
> Assuming download and rpm check on every RPM.

```bash
dnf --dump-repo-config="fedora updates" | grep metalink
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' download --arch=x86_64 <package>
rpm --checksig *.rpm
```

## Extracting rpm to /var/tmp/isolation/sysroot

> [!NOTE]
> Assuming extract destination /var/tmp/isolation/sysroot

Minimal requirements:
```bash
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' repoquery -l clang-libs | grep stddef.h
# /usr/lib/clang/23/include/__stddef_header_macro.h
# /usr/lib/clang/23/include/stddef.h
```
> [!NOTE]
> Dependencies explained under [clang dependencies](#clang-dependencies).

```bash
mkdir -p /var/tmp/isolation/{sysroot,packages}
cd /var/tmp/isolation/packages
dnf --setopt install_weak_deps=0 install clang --downloadonly --assumeno | grep fc45 | cut -d" " -f 2 > pkgs
cat pkgs
# Verify pkgs file content, remove unrequired packages
for F in `cat pkgs ` ; do echo $F ; dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' --setopt install_weak_deps=0 download --arch=x86_64 $F ; done

rpm --checksig *.rpm

for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D /var/tmp/isolation/sysroot ; done
```

- Manual soft links:

> [!CAUTION]
> - Use this loop from designated sysroot folder.
> - This loop generates symlinks without hardcoded absolute paths (`/dev/shm/sysroot/...`). It may still work if the sysroot directory is relocated.

```bash
mkdir -p /var/tmp/isolation/sysroot/lib64
cd  /var/tmp/isolation/sysroot/lib64
for F in ../usr/lib64/*.so*; do echo $F ; if [ -e "$F" ]; then ln -s "$F" $(basename "$F") ; fi ; done
```
## bwrap Unittests:

```bash
#bwrap network isolation unittest (should fail) :

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /dev/shm/clones/urllib-inspector /urllib-inspector \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin:/usr/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  python3 /urllib-inspector/urllib_inspector.py "https://mirrors.fedoraproject.org/metalink?repo=updates-testing-f45&arch=x86_64" >/dev/null
# [!] Network or URL Error: [Errno -3] Temporary failure in name resolution

# no isolation (should pass)
python3 urllib_inspector.py "https://mirrors.fedoraproject.org/metalink?repo=updates-testing-f45&arch=x86_64" > /dev/null 
# [↓] Downloading: 0.02 MB / 0.02 MB (100.0%)
# [*] Request successful!
#     Status Code: 200 OK
```

- Compilation command:

```bash

mkdir /var/tmp/isolation/output
# --ro-bind will not allow bwrap to create these folders if missing
mkdir -p /var/tmp/isolation/sysroot/lib64
mkdir -p /var/tmp/isolation/sysroot/usr/lib/clang/23/include
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --bind /var/tmp/isolation/output /output \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /usr/lib/clang/23/include /sysroot/usr/lib/clang/23/include \
  --ro-bind /dev/shm/clones/fedora-setup /fedora-setup \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64:/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    /fedora-setup/main.c \
    -o /output/test_bin
```

- Testing:

```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/output /output \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /output/test_bin
```

## Static analysis
- Add `clang-tools-extra-23.1.6-1.fc45.x86_64.rpm` to clang sysroot
- Example run:
```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /dev/shm/clones/fedora-setup /fedora-setup \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /var/tmp/isolation/output /output \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/clang-tidy \
    --checks='bugprone-*,-bugprone-easily-swappable-parameters,performance-*' \
    /fedora-setup/main.c \
    -- --sysroot=/sysroot
# 1 warning generated.
# Suppressed 1 warnings (1 in non-user code).
# Use -header-filter=.* or leave it as default to display errors from all non-system headers. Use -system-headers to display errors from system headers as well.
```

# llama.cpp + clang - Building from source

## Requirements

### clang dependencies:

Regarding glibc, libgcc, libstdc++ dependencies:

| Approach | Redundancy | Host Dependency | Fit for Ephemeral Sysroots |
| :--- | :--- | :--- | :--- |
| **No install** (bind host runtime dirs, e.g., `--ro-bind /lib64 /sysroot/lib64`) | Lower (reuses existing host libraries) | Depends on host runtime libraries | Better when the sysroot is short-lived/ephemeral |
| **Install duplicate** (unpack runtime RPMs into the sysroot) | Higher (duplicates files already on the host) | Independent of host runtime changes | Less preferred for short-lived/ephemeral sysroots |

```bash

binutils-2.47-1.fc45.x86_64.rpm
clang-23.1.6-1.fc45.x86_64.rpm
clang-libs-23.1.6-1.fc45.x86_64.rpm
gcc-16.2.1-3.fc45.x86_64.rpm
glibc-2.44-2.fc45.x86_64.rpm
glibc-devel-2.44-2.fc45.x86_64.rpm
kernel-headers-7.3.3-300.fc45.x86_64.rpm
libgcc-16.2.1-3.fc45.x86_64.rpm
libstdc++-16.2.1-3.fc45.x86_64.rpm
libstdc++-devel-16.2.1-3.fc45.x86_64.rpm
libxcrypt-4.5.2-4.fc45.x86_64.rpm
libxcrypt-devel-4.5.2-4.fc45.x86_64.rpm
```

### Build Environment: cmake + Ninja

```bash
cmake-4.3.0-7.fc45.x86_64.rpm
cmake-data-4.3.0-7.fc45.noarch.rpm
ninja-build-1.13.2-6.fc45.x86_64.rpm
rhash-1.4.5-5.fc45.x86_64.rpm
```

### llama source rpm

Download source rpm:
```bash
# Get existing metalinks
dnf --dump-repo-config="updates-source" | grep metalink
dnf --dump-repo-config="fedora-source" | grep metalink
# Verify these metalinks correlate
dnf --setopt updates-source.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-source-f45&arch=x86_64&protocol=https' --setopt fedora-source.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-source-45&arch=x86_64&protocol=https' download --source llama-cpp
# Check signature
rpm --checksig *.rpm
```
- Tested source version:
```bash
llama-cpp-b9840-2.fc45.src.rpm
```

## cmake

> [!TIP]
> Required WA for C++:

```bash
ln -s /usr/lib64/libstdc++.so.6 /var/tmp/isolation/sysroot/usr/lib64/libstdc++.so
```

- Extract llama source rpm to a source folder:

```bash
mkdir llama-cpp-extract
cd llama-cpp-extract

rpm2cpio ../llama-cpp-b9840-2.fc45.src.rpm | cpio -idmv

tar --verbose -xf llama.cpp-b9840.tar.gz
```

> [!CAUTION]
> Omiting *_UI flags may cause UI build using npm

```bash

llama-cpp-extract% mkdir build
llama-cpp-extract% cd build
llama-cpp-extract/build%

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/packages/llama-cpp-extract/llama.cpp-b9840 /llama.cpp-b9840 \
  --bind /var/tmp/isolation/packages/llama-cpp-extract/build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/cmake -B /build -S /llama.cpp-b9840 -G Ninja \
    -DCMAKE_C_COMPILER=/sysroot/usr/bin/clang \
    -DCMAKE_CXX_COMPILER=/sysroot/usr/bin/clang++ \
    -DCMAKE_SYSROOT=/sysroot \
    -DCMAKE_BUILD_TYPE=Release \
    -DGGML_HIP=OFF \
    -DGGML_VULKAN=OFF \
    -DLLAMA_CURL=OFF \
    -DLLAMA_BUILD_UI=OFF \
    -DLLAMA_USE_PREBUILT_UI=OFF \
    -DLLAMA_BUILD_EXAMPLES=ON \
    -DCMAKE_C_FLAGS="-O3 -fstack-protector-strong -fstack-clash-protection -fcf-protection -D_FORTIFY_SOURCE=3 -D_GLIBCXX_ASSERTIONS" \
    -DCMAKE_CXX_FLAGS="-O3 -fstack-protector-strong -fstack-clash-protection -fcf-protection -D_FORTIFY_SOURCE=3 -D_GLIBCXX_ASSERTIONS" \
    -DCMAKE_EXE_LINKER_FLAGS="-Wl,-z,relro -Wl,-z,now" \
    -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-z,relro -Wl,-z,now"

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/packages/llama-cpp-extract/llama.cpp-b9840 /llama.cpp-b9840 \
  --bind /var/tmp/isolation/packages/llama-cpp-extract/build /build \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/cmake --build /build --parallel $(nproc)
```

> [!NOTE]
> SERVER is required
> UI is not

> [!WARNING]
> llama.cpp probably tries to get pre-built UI from the network.
> Build on isolated no network process or risk using pre-built code.
> Code probably includes: cpp-httplib
> It is preffered to limit network connection to Professional browser (Firefox) or restrictive page reciever (urllib-inspector)

- Extract a specific file from the source file:

```bash
tar --verbose -xf done_src/llama.cpp-b9840.tar.gz  "llama.cpp-b9840/app/llama.cpp"
```

- Compilation ending:

```
[531/531] Linking CXX executable bin/llama
Completed.
```

## Testing compiled llama-cli

> [!NOTE]
> bwrap offers both network isolation and file access isolation
> Reducing the attack surface


```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/packages/llama-cpp-extract/build /build \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /build/bin:/sysroot/usr/lib64 \
  /build/bin/llama --help
Usage: /build/bin/llama <command> [options]

Available commands:
  serve           HTTP API server
  cli             Command-line interactive interface
  download        Download a model
  version         Show version
  licenses        Show third-party licenses
  help            Show available commands

Run '/build/bin/llama help all' to show additional commands.
Run '/build/bin/llama <command> --help' for command-specific usage.
```

## Downloading Granite model , granite-4.2-3b-Q4_K_M.gguf (~ 2GB)

> [!TIP]
> [Official model selector page on ibm.com](https://www.ibm.com/granite/playground/model-selector/models/)

- Prepare `/var/tmp/models` if missing:
```bash
cd /var/tmp
# Verify there is no model folder
ls -alh models
# create if missing
mkdir models

cd models
```

- Acquiring model:
```bash
/var/tmp/models% env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF/resolve/main/granite-4.2-3b-Q4_K_M.gguf" > out_temp

  X-Linked-Size: 2244011552
  X-Linked-ETag: "e0406663965846ae22a403456eb826ccce5f450840491f71952f18a7cb78e7d5"

/var/tmp/models% env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://...&Hash-Algorithm=SHA256" > granite-4.2-3b-Q4_K_M.gguf

[↓] Downloading: 2140.06 MB / 2140.06 MB (100.0%)
[*] Request successful!
    Status Code: 200 OK

```

## Downloading 5GB granite-4.2-8b-Q4_K_M.gguf (did not run on my CPU)

```bash
env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-8b-GGUF/resolve/main/granite-4.2-8b-Q4_K_M.gguf" > out_temp_8b


  X-Linked-Size: 5347917952
# sha256sum
  X-Linked-ETag: "16a9369d0805f80b7377d25d87f937a90c05dc04ad79173a52001e42c9aab311"

env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "<Location url>" > granite-4.2-8b-Q4_K_M.gguf

```

- Download link granite-4.2-8b-Q3_K_M.gguf (did not run on my CPU):

```bash
env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3 /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-8b-GGUF/resolve/main/granite-4.2-8b-Q3_K_M.gguf" > out_temp_8b_q3
    Status Code: 302 Found

  X-Linked-Size: 4347052160
  X-Linked-ETag: "921fd8b015a34420607300831cf70ed306581b9bf33742ae804e42b894a2ca9a"
```

Tests (granite-4.2-3b-Q4_K_M.gguf):

```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/packages/llama-cpp-extract/build /build \
  --ro-bind /var/tmp/models /models \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /build/bin/llama-cli \
    -m /models/granite-4.2-3b-Q4_K_M.gguf \
    --jinja \
    -t 2 \
    -c 30000 \
    --mlock \
    --cache-type-k q8_0 \
    --cache-type-v q8_0 \
    -n 20000 \
    --temp 1.0 \
    --parallel 1 \
    --multiline-input \
    -sys "Be concise and direct. Skip greetings, emojis, and usage examples. Focus only on bugs, security, and edge cases." \
    --top-p 0.95
```

* Tests results:
- it is best to remain at t=2. Even though the CPU usage reaches 100%, the bound is memory bandwidth, transfering full 2GB model in memory for each token.
- Reducing cache from 8_0 to 4_0 may hurt precision and cause drifts in thinking, making the computation much longer.
- Whenever asking of a new topic, best to refresh the model to avoid former context related answers.

- Test:

```prompt

> /clear

Chat history cleared.

> When was your last trainig data session ?
[Start thinking]
Okay, the user is asking, "When was your last training data session?" I need to answer concisely without extra details.

I should state that I don't have access to specific dates of training sessions. Keep it brief.

[End thinking]

I don't have access to the exact date or time of my last training data session. My training data cutoff is [current date/time], but I don't track individual session timestamps. If you have a specific concern about data freshness, edge cases, or security, please provide details for a precise response.

[ Prompt: 18.0 t/s | Generation: 5.2 t/s ]

>
```

```prompt
> /clear

Chat history cleared.

> Can you review code ?

[Start thinking]
We need to respond: The user asks "Can you review code ?" We should ask for the code to review, perhaps ask to provide the code snippet. Keep concise. No extra fluff.

[End thinking]

Sure. Please paste the code you’d like me to review.

[ Prompt: 20.4 t/s | Generation: 5.4 t/s ]

>
```
