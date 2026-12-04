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
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' download --arch=x86_64 <package>
rpm --checksig *.rpm
```

## Extracting rpm to /dev/shm/sysroot

> [!NOTE]
> Assuming extract destination /dev/shm/sysroot

```bash
for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D /dev/shm/sysroot ; done
```

- Manual soft links:

> [!CAUTION]
> This loop generates symlinks containing hardcoded absolute paths (`/dev/shm/sysroot/...`). This may be adequate for ephemeral, short-lived sysroots in `/dev/shm` and will break if the sysroot directory is relocated.

```bash
for F in /dev/shm/sysroot/usr/lib64/libc*.so*  /dev/shm/sysroot/usr/lib64/ld-linux*.so* ; do echo $F ; ln -sn $F /dev/shm/sysroot/lib64/`basename $F` ; done
```

- Compilation command:

```bash
/dev/shm/sysroot/usr/bin/clang --sysroot=/dev/shm/sysroot -B/dev/shm/sysroot/usr/bin /dev/shm/main.c -o /dev/shm/test_bin
```

# llama.cpp Review

```bash
# llama-cpp-b9840-2.fc45.x86_64.rpm
env LD_LIBRARY_PATH=./usr/lib64 ./usr/bin/llama-cli --version
```

- readelf Example

```bash
env LD_LIBRARY_PATH=./usr/lib64 ./usr/bin/readelf -d ./usr/bin/llama-cli ./usr/lib64/libggml*.so* ./usr/lib64/libllama*.so* | grep NEEDED | grep hip
env LD_LIBRARY_PATH=./usr/lib64 ./usr/bin/readelf -sW --dyn-syms ./usr/lib64/libggml-hip.so.0 | awk '/UND/ && /hip/ {print $8}' | sort -u

hipblasCreate
hipblasDestroy
hipblasGemmBatchedEx
hipblasGemmEx
hipblasGemmStridedBatchedEx
hipblasSetStream
hipblasSgemm
hipblasSgemmBatched
hipblasSgemmStridedBatched
...

```

- Prepare stub with empty functions (did not work):


```bash
cat << 'EOF' > /dev/shm/hip.map\nhip_4.2 { global: _stub_hip_4_2; };\nhip_4.3 { global: _stub_hip_4_3; } hip_4.2;\nhip_4.5 { global: _stub_hip_4_5; } hip_4.3;\nhip_6.0 { global: _stub_hip_6_0; } hip_4.5;\nEOF

echo 'void _stub_hip_4_2(void){} void _stub_hip_4_3(void){} void _stub_hip_4_5(void){} void _stub_hip_6_0(void){}' | \\n  env LD_LIBRARY_PATH=./usr/lib64 ./usr/bin/clang --sysroot=/dev/shm/sysroot -B./usr/bin \\n    -shared -fPIC -x c - \\n    -Wl,-soname,libamdhip64.so.7 \\n    -Wl,--version-script=/dev/shm/hip.map \\n    -o ./usr/lib64/libamdhip64.so.7\n

```

# llama.cpp + clang - Building from source

## Requirements


### clang dependencies:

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

```bash
llama-cpp-b9840-2.fc45.src.rpm
```

## cmake

Requirements:

1. rhash
1. ninja-build
1. cmake
1. cmake-data

Required WA for C++:

```bash
/dev/shm/sysroot/usr/lib64% ln -s libstdc++.so.6.0.36 libstdc++.so
```

- Without these flags seems to try and build UI using npm

```bash

unshare --net --user --map-current-user /dev/shm/sysroot/usr/bin/cmake ../llama.cpp-b9840 -G Ninja -DCMAKE_C_COMPILER=/dev/shm/sysroot/usr/bin/clang -DCMAKE_CXX_COMPILER=/dev/shm/sysroot/usr/bin/clang++ -DCMAKE_SYSROOT=/dev/shm/sysroot -DCMAKE_BUILD_TYPE=Release -DGGML_HIP=OFF -DGGML_VULKAN=OFF -DCMAKE_C_FLAGS="-O3 -march=native -fstack-protector-strong -fstack-clash-protection -fcf-protection -D_FORTIFY_SOURCE=3 -D_GLIBCXX_ASSERTIONS" -DCMAKE_CXX_FLAGS="-O3 -march=native -fstack-protector-strong -fstack-clash-protection -fcf-protection -D_FORTIFY_SOURCE=3 -D_GLIBCXX_ASSERTIONS" -DCMAKE_EXE_LINKER_FLAGS="-Wl,-z,relro -Wl,-z,now" -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-z,relro -Wl,-z,now" -DLLAMA_BUILD_UI=OFF -DLLAMA_USE_PREBUILT_UI=OFF -DLLAMA_BUILD_EXAMPLES=ON

unshare --net --user --map-current-user /dev/shm/sysroot/usr/bin/cmake --build . --parallel $(nproc)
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

## Troubleshooting

> [!CAUTION]
> Troubleshooting: if llama.cpp binary is also installed on the sysroot (not recommended)
> And you cant start a fresh environment
> These files may interfere with the locally build cause unresolved symbols:

```
/dev/shm/sysroot/usr/lib64/libamdhip64.so.7
/dev/shm/sysroot/usr/lib64/libhipblas.so.3
/dev/shm/sysroot/usr/lib64/libggml-hip.so.0.15.3
/dev/shm/sysroot/usr/lib64/libggml-hip.so.0
```


> [!NOTE]
> bwrap offers both network isolation and file access isolation
> Reducing the attack surface


```bash
/dev/shm/packages/src/build% bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /dev/shm/sysroot /sysroot \
  --bind /dev/shm/packages/src/build /build \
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


```bash
/dev/shm/models_dl% env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://us.aws.cdn.hf.co/xet-bridge-us/6a7c9835272e740d259a45b0/e05369c3babbfda67c9e8c3871c86b9308a88fa4be4b11448354b744c34c8aee?user_id=public&xip=mQOrO3XgTwI&X-Xet-Cas-Uid=public&response-content-disposition=inline%3B+filename*%3DUTF-8%27%27granite-4.2-3b-Q4_K_M.gguf%3B+filename%3D%22granite-4.2-3b-Q4_K_M.gguf%22%3B&Expires=1796335925&Policy=eyJTdGF0ZW1lbnQiOlt7IlJlc291cmNlIjoiaHR0cHM6Ly91cy5hd3MuY2RuLmhmLmNvL3hldC1icmlkZ2UtdXMvNmE3Yzk4MzUyNzJlNzQwZDI1OWE0NWIwL2UwNTM2OWMzYmFiYmZkYTY3YzllOGMzODcxYzg2YjkzMDhhODhmYTRiZTRiMTE0NDgzNTRiNzQ0YzM0YzhhZWVcXD91c2VyX2lkPXB1YmxpYyZ4aXA9bVFPck8zWGdUd0kmWC1YZXQtQ2FzLVVpZD1wdWJsaWMmcmVzcG9uc2UtY29udGVudC1kaXNwb3NpdGlvbj1pbmxpbmUlM0IrZmlsZW5hbWUlMkElM0RVVEYtOCUyNyUyN2dyYW5pdGUtNC4yLTNiLVE0X0tfTS5nZ3VmJTNCK2ZpbGVuYW1lJTNEJTIyZ3Jhbml0ZS00LjItM2ItUTRfS19NLmdndWYlMjIlM0IiLCJDb25kaXRpb24iOnsiRGF0ZUxlc3NUaGFuIjp7IkVwb2NoVGltZSI6MTc5NjMzNTkyNX19fV19&Signature=MEUCIQDArPCb5n58aa3E8U-J-XUcgOsAqXGmU-rfb7Qu3lRTIgIgbi-DMFrVjXl6oQ2Y%7ElKMr5-3vb4BFoNAEh64BzTHjcw_&Key-Pair-Id=01KXEF4KZ1B6FV465MAWR4M21F&Hash-Algorithm=SHA256" > ~/Models/granite-4.2-3b-Q4_K_M.gguf
[↓] Downloading: 2140.06 MB / 2140.06 MB (100.0%)
[*] Request successful!
    Status Code: 200 OK

--- Response Headers ---
  content-type: application/octet-stream
  accept-ranges: bytes
  etag: "e05369c3babbfda67c9e8c3871c86b9308a88fa4be4b11448354b744c34c8aee"
  content-length: 2244011552

--- Binary Payload (application/octet-stream, 2244011552 bytes) ---

```

- Acquiring model:

```bash
/dev/shm/models_dl% env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF/resolve/main/granite-4.2-3b-Q4_K_M.gguf" > out_temp
[!] HTTP Status received (Redirect/Error):
    Status Code: 302 Found
    Effective URL: https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF/resolve/main/granite-4.2-3b-Q4_K_M.gguf

--- Response Headers ---

  Location: https://us.aws.cdn.hf.co/xet-bridge-us/6a7c9835272e740d259a45b0/e05369c3babbfda67c9e8c3871c86b9308a88fa4be4b11448354b744c34c8aee?user_id=public&xip=mQOrO3XgTwI&X-Xet-Cas-Uid=public&response-content-disposition=inline%3B+filename*%3DUTF-8%27%27granite-4.2-3b-Q4_K_M.gguf%3B+filename%3D%22granite-4.2-3b-Q4_K_M.gguf%22%3B&Expires=1796335925&Policy=eyJTdGF0ZW1lbnQiOlt7IlJlc291cmNlIjoiaHR0cHM6Ly91cy5hd3MuY2RuLmhmLmNvL3hldC1icmlkZ2UtdXMvNmE3Yzk4MzUyNzJlNzQwZDI1OWE0NWIwL2UwNTM2OWMzYmFiYmZkYTY3YzllOGMzODcxYzg2YjkzMDhhODhmYTRiZTRiMTE0NDgzNTRiNzQ0YzM0YzhhZWVcXD91c2VyX2lkPXB1YmxpYyZ4aXA9bVFPck8zWGdUd0kmWC1YZXQtQ2FzLVVpZD1wdWJsaWMmcmVzcG9uc2UtY29udGVudC1kaXNwb3NpdGlvbj1pbmxpbmUlM0IrZmlsZW5hbWUlMkElM0RVVEYtOCUyNyUyN2dyYW5pdGUtNC4yLTNiLVE0X0tfTS5nZ3VmJTNCK2ZpbGVuYW1lJTNEJTIyZ3Jhbml0ZS00LjItM2ItUTRfS19NLmdndWYlMjIlM0IiLCJDb25kaXRpb24iOnsiRGF0ZUxlc3NUaGFuIjp7IkVwb2NoVGltZSI6MTc5NjMzNTkyNX19fV19&Signature=MEUCIQDArPCb5n58aa3E8U-J-XUcgOsAqXGmU-rfb7Qu3lRTIgIgbi-DMFrVjXl6oQ2Y%7ElKMr5-3vb4BFoNAEh64BzTHjcw_&Key-Pair-Id=01KXEF4KZ1B6FV465MAWR4M21F&Hash-Algorithm=SHA256

  Accept-Ranges: bytes
  X-Linked-Size: 2244011552

  X-Linked-ETag: "e0406663965846ae22a403456eb826ccce5f450840491f71952f18a7cb78e7d5"
    [sha256sum]
```


bwrap Unittests:


```bash
bwrap network isolation unittest (should fail) :

/dev/shm/clones/urllib-inspector (main)%   bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /usr/lib64 /usr/lib64 --ro-bind /usr/bin /usr/bin \
  --ro-bind /lib64 /lib64 \
  --ro-bind /dev/shm/clones /clones \
  --clearenv \
  --setenv PATH /bin:/usr/bin \
  --setenv PYTHONPATH /clones/urllib-inspector \
  python3 /clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF/resolve/main/granite-4.2-3b-Q4_K_M.gguf" > out_temp

# Expected: [!] Network or URL Error: [Errno -3] Temporary failure in name resolution
```


- llama.cpp + granite-4.2-3b-Q4_K_M.gguf Working Example:

```bash
/dev/shm/packages/src/build% bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /dev/shm/sysroot /sysroot \
  --bind /dev/shm/packages/src/build /build \
  --ro-bind /home/twitch1/Models /models \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /build/bin:/sysroot/usr/lib64 \
  /build/bin/llama-cli \
    -m /models/granite-4.2-3b-Q4_K_M.gguf \
    -t 4 \
    -c 2048 \
    -n 512 \
    --temp 1.0 \
    --top-p 0.95 \
    -p "1+1=?"
```

## Downloading 5GB granite-4.2-8b-Q4_K_M.gguf

```bash
env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-8b-GGUF/resolve/main/granite-4.2-8b-Q4_K_M.gguf" > out_temp_8b


  X-Linked-Size: 5347917952
# sha256sum
  X-Linked-ETag: "16a9369d0805f80b7377d25d87f937a90c05dc04ad79173a52001e42c9aab311"

env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "<Location url>" > ~/Models/granite-4.2-8b-Q4_K_M.gguf

```


- llama.cpp + granite-4.2-8b-Q4_K_M.gguf Working Example:

```bash
/dev/shm/packages/src/build% bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --ro-bind /dev/shm/sysroot /sysroot \
  --ro-bind /dev/shm/packages/src/build /build \
  --ro-bind /home/twitch1/Models /models \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /build/bin:/sysroot/usr/lib64 \
  /build/bin/llama-cli \
    -m /models/granite-4.2-8b-Q4_K_M.gguf \
    -t 3 \
    -c 2048 \
    -n 512 \
    --temp 1.0 \
    --top-p 0.95 \
    -p "1+1=?"

# => Exhaust memory on my 16 GB system.

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /dev/shm/sysroot /sysroot \
  --ro-bind /dev/shm/packages/src/build /build \
  --ro-bind /home/twitch1/Models /models \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /build/bin:/sysroot/usr/lib64 \
  /build/bin/llama-cli \
    -m /models/granite-4.2-8b-Q4_K_M.gguf \
    --jinja \
    -t 3 \
    -c 4096 \
    --cache-type-k q4_0 \
    --cache-type-v q4_0 \
    -n 4096 \
    --temp 1.0 \
    --top-p 0.95 \
    -p "1+1=?"
```


Recommmended:


```bash
--cache-type-k q8_0 protects the model's "compass" (attention routing).
--cache-type-v q4_0 compresses the model's "cargo" (the actual content vectors) where 4-bit loss hurts reasoning the least.
```

## Next model: Q3_K_M

```doc
Pick Q3_K_M first: ~4.1 GB is still ~1.25 GB lighter than your current Q4_K_M (~5.35 GB), which already puts you well clear of the swap wall when paired with -c 2048 and --cache-type-k q8_0 --cache-type-v q4_0.

Only fall back to Q3_K_S if: After loading Q3_K_M with --mlock, you still hit out-of-memory errors because background host/VM processes leave less than ~4.8 GB of free physical RAM.
```

```bash
env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-8b-GGUF/resolve/main/granite-4.2-8b-Q4_K_M.gguf" > out_temp_8b


  X-Linked-Size: 5347917952
# sha256sum
  X-Linked-ETag: "16a9369d0805f80b7377d25d87f937a90c05dc04ad79173a52001e42c9aab311"

env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3  /dev/shm/clones/urllib-inspector/urllib_inspector.py "<Location url>" > ~/Models/granite-4.2-8b-Q4_K_M.gguf

```

- Download link:

```bash
env PYTHONPATH=/dev/shm/clones/urllib-inspector/ python3 /dev/shm/clones/urllib-inspector/urllib_inspector.py "https://huggingface.co/ibm-granite/granite-4.2-8b-GGUF/resolve/main/granite-4.2-8b-Q3_K_M.gguf" > out_temp_8b_q3
    Status Code: 302 Found

  X-Linked-Size: 4347052160
  X-Linked-ETag: "921fd8b015a34420607300831cf70ed306581b9bf33742ae804e42b894a2ca9a"
```

Test:

-- TODO: increase n to increase answer length (stops mid-generation)

```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /scratch \
  --ro-bind /dev/shm/sysroot /sysroot \
  --ro-bind /dev/shm/packages/src/build /build \
  --ro-bind /home/twitch1/Models /models \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /build/bin:/sysroot/usr/lib64 \
  --setenv HOME /scratch \
  /build/bin/llama-cli \
    -m /models/granite-4.2-8b-Q3_K_M.gguf \
    --jinja \
    -t 3 \
    -c 2500 \
    --mlock \
    --cache-type-k q8_0 \
    --cache-type-v q4_0 \
    -n 1024 \
    --temp 1.0 \
    --parallel 1 \
    --multiline-input \
    --chat-template-kwargs '{"reasoning_effort": "low"}' \
    -sys "Be concise and direct. Skip greetings, emojis, and usage examples. Focus only on bugs, security, and edge cases." \
    --top-p 0.95
```

- `--tmpfs /scratch` paired with `--setenv HOME /scratch` creates a temporary, isolated in-memory home directory

- Test:

```prompt
> When was your last trainig data session ?

[Start thinking]
Okay, the user is asking about my last training data session. I need to recall that I'm a large language model from IBM, trained by IBM Research. My knowledge cutoff is October 2023. I should state that clearly without being too technical. Keep it simple and accurate.

[End thinking]

My training data cutoff date is **October 2023**. I do not have access to events, data, or updates occurring after that date, and I cannot provide real-time information (e.g., current date, recent releases, or post-cutoff facts).

This is the definitive, accurate answer based on my configuration. No further details are available or inferable.

[ Prompt: 4.9 t/s | Generation: 2.2 t/s ]
```

```prompt
> Can you review code ?

> Can you review code ?
[Start thinking]
Okay, the user is asking if I can review code. I need to respond concisely and directly, no greetings or examples. They want only bugs, security, and edge cases.

I should say I can review code but need the code and specific concerns. Keep it short. Don't add extra stuff.

[End thinking]

Yes. Provide the code and specify:
- What it should do (briefly)
- Any known concerns (e.g., "security", "edge case with X", "unexpected behavior when Y")

I will review for bugs, security issues, and edge-case failures only. No explanations beyond findings. Send the code and concerns.

[ Prompt: 5.6 t/s | Generation: 2.7 t/s ]
```
