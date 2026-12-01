# 第 2 讲　优化、调试、架构与高级旋钮

> 本讲目标：掌握优化级别的选择逻辑、调试信息的用法、四大 Sanitizer、CPU 架构参数、链接时优化、安全加固，以及 C++ 专属选项，最后给出三套可直接复制的编译模板。
> 学完你能回答：`-O2` 和 `-O3` 差在哪？`-Og` 是干嘛的？ASan 为什么比 Valgrind 快？`-march=native` 发布的程序为什么在别人机器上崩？LTO 有什么代价？

---

## 2.1 优化级别：-O0 到 -Ofast

```bash
-O0    # 不优化，默认。每语句独立，调试体验最好，最慢
-O1    # 基础优化，编译快
-O2    # 推荐发布级别：几乎全部不改变语义的优化
-O3    # 更激进：循环展开、向量化、内联更多。可能变大、变慢
-Os    # 优化体积（嵌入式/WebAssembly 常用）
-Oz    # clang，极致压体积
-Ofast # = -O3 + 打破 IEEE 浮点规则，数值计算慎用
-Og    # 调试优化：开不影响调试的优化，调试构建首选
```

### 关键区别

- **`-O2` vs `-O3`**：`-O3` 会做更激进的循环展开和自动向量化，代码体积明显增大，指令缓存压力上升，**有时反而更慢**。基准测试再决定。
- **`-Ofast`**：隐含 `-ffast-math`，会让 `a+b+c` 重排、`x/x` 当 1、NaN/Inf 行为改变。**科学计算、金融、任何在意精度的地方都不要用。**
- **`-Og`**：调试时的最佳选择，变量不会被优化掉，单步不会乱跳，同时比 `-O0` 快不少。

### 单独控制优化项

```bash
-fno-inline-small-functions
-funroll-loops
-fomit-frame-pointer        # 省一个寄存器，但栈回溯可能坏
-fno-strict-aliasing        # 代码大量违反严格别名时的救生圈
-fstrict-overflow
-ffast-math                 # 一组激进浮点假设
```

也可以对单个函数调整：

```c
__attribute__((optimize("O0"))) void debug_me(void) { }
#pragma GCC optimize("O3")
```

---

## 2.2 调试信息：-g 的三个级别

```bash
-g            # 默认级别（等同 -g2）
-g1           # 最少：函数与外部变量，无行号
-g2           # 默认：行号、局部变量
-g3           # 额外包含宏定义（想用 gdb 的 macro 命令就得它）
-ggdb         # 生成 gdb 扩展调试信息
-ggdb3        # gdb + 宏
-gline-tables-only   # 只保留行号表：能回溯，体积小（发布推荐）
```

### 调试版与发布版可以共存

```bash
gcc -O2 -g -c main.c -o main.o     # 既优化又有调试信息
```

现代 gdb 能较好地调试 `-O1/-Og` 的代码。推荐调试构建：

```bash
gcc -Og -g3 -Wall main.c -o app_debug
```

### 分离调试符号（发布最佳实践）

```bash
objcopy --only-keep-debug app app.debug      # 抽出符号
objcopy --strip-debug app                    # 剥离主程序
objcopy --add-gnu-debuglink=app.debug app    # 建立关联
```

这样线上二进制很小，出 core dump 时拿 `app.debug` 回溯即可。也可用 `debuginfo-install` / `.ddeb` 包管理。

---

## 2.3 四大 Sanitizer：现代 C/C++ 调试神器

Sanitizer 在编译时插桩，运行时检测内存与并发错误，**比 Valgrind 快 5～10 倍**（Valgrind 慢 20 倍）。

### ASan（AddressSanitizer）— 内存错误

检测：堆/栈/全局越界、use-after-free、double-free、内存泄漏。

```bash
gcc -fsanitize=address -fno-omit-frame-pointer -g -O1 main.c -o app
ASAN_OPTIONS=detect_leaks=1:halt_on_error=0 ./app
```

典型输出会告诉你：错误类型、哪一行、分配栈、释放栈。

**配合 `-fsanitize=undefined`** 一起开，覆盖更全。

### UBSan（UndefinedBehaviorSanitizer）— 未定义行为

检测：有符号溢出、空指针、除零、错位指针、越界移位。

```bash
-fsanitize=undefined -fsanitize-undefined-trap-on-error
```

### TSan（ThreadSanitizer）— 数据竞争

```bash
-fsanitize=thread -g -O1
```

**不能与 ASan 同时使用。** 输出会列出两个冲突访问的调用栈。

### MSan（MemorySanitizer）— 使用未初始化内存

**仅 Clang 支持**，且需要全程序（含 libc++）都插桩，否则大量误报：

```bash
clang -fsanitize=memory -fsanitize-memory-track-origins=2 -g -O1
```

### 其他实用插桩

```bash
-fsanitize=leak            # 只查泄漏，比 ASan 轻
-fsanitize=cfi             # 控制流完整性（需 LTO）
-fsanitize=safe-stack
-fstack-protector-strong   # 栈金丝雀，防栈溢出攻击（发布必开）
-fstack-check
```

> **一句话**：开发期 ASan+UBSan，多线程 bug 上 TSan，发布版至少留 `-fstack-protector-strong`。

---

## 2.4 性能分析与覆盖率

```bash
# gprof：函数级耗时
gcc -pg main.c -o app && ./app && gprof app gmon.out

# gcov：行覆盖率
gcc --coverage main.c -o app && ./app && gcov main.c && lcov --capture .

# perf（系统级，无需重编，但加 -g 更好）
perf record ./app && perf report

# clang 源码级覆盖率
clang -fprofile-instr-generate -fcoverage-mapping main.c
LLVM_PROFILE_FILE=p.profraw ./app && llvm-profdata merge p.profraw -o p.profdata
llvm-cov show ./app -instr-profile=p.profdata
```

### PGO（按性能反馈优化）

两阶段编译，真实负载下可提升 10～30%：

```bash
gcc -O2 -fprofile-generate main.c -o app      # 插桩版
./app                                         # 跑真实负载，生成 .gcda
gcc -O2 -fprofile-use -fprofile-correction main.c -o app   # 用数据重编
```

Clang 对应：`-fprofile-instr-generate` / `-fprofile-instr-use`。

---

## 2.5 CPU 架构与向量化

```bash
-march=native      # 按本机 CPU 开启全部可用指令集（AVX2/AVX-512…）
-mtune=native      # 只调调度，不增加指令集要求
-mavx2 -msse4.2    # 手动指定
-m64 / -m32        # 位宽
```

> **大坑**：`-march=native` 编出的程序在**其他 CPU 上可能非法指令崩溃**，也可能因 AVX-512 降频反而更慢。发布通用二进制请用 `-mtune=generic`，或做多版本分发（glibc 的 `IFUNC` / 运行时 CPU 特性检测）。

### 向量化诊断

```bash
-fopt-info-vec-optimized     # 告诉你说哪些循环被向量化了
-fopt-info-vec-missed        # 哪些没向量化及原因（调性能必看）
-fopt-info-inline
```

```bash
gcc -O3 -march=native -fopt-info-vec-missed -c loop.c
```

输出「loop not vectorized: data dependence」时，就要改数据结构或加 `#pragma GCC ivdep`。

---

## 2.6 链接时优化、链接器与体积

### LTO（Link Time Optimization）

跨文件内联与死代码消除：

```bash
gcc -O2 -flto main.c util.c -o app
ar rcs libx.a *.o          # 静态库也保留 GIMPLE 字节码
gcc -O2 -flto main.c libx.a -o app
```

代价：**链接变慢、内存占用高**。可 `-flto=8` 并行，或 `-flto=thin`（clang 的 ThinLTO，快很多）。

### 用更快的链接器

```bash
-fuse-ld=mold      # 最快，推荐（需装 mold）
-fuse-ld=lld       # LLVM 链接器，快且稳
-fuse-ld=gold      # GNU 老牌替代品
```

链接 10 万目标：ld 几十秒，lld 几秒，mold 1～2 秒。

### 体积与符号

```bash
strip app                  # 去符号
-Wl,--gc-sections -ffunction-sections -fdata-sections   # 删未用函数
-Wl,--as-needed            # 不链用不到的库
```

---

## 2.7 安全加固（发布版建议）

```bash
-fstack-protector-strong       # 栈溢出检测
-D_FORTIFY_SOURCE=2            # 用安全版本替换 memcpy 等（需 -O1 以上）
-fPIE -pie                     # 位置无关可执行文件（ASLR 基础）
-Wl,-z,relro,-z,now            # GOT 只读、立即绑定
-Wl,-z,noexecstack             # 栈不可执行
-fcf-protection=full           # Intel CET 控制流保护
```

完整安全编译行：

```bash
gcc -O2 -D_FORTIFY_SOURCE=2 -fstack-protector-strong -fPIE -pie \
    -Wl,-z,relro,-z,now,-z,noexecstack main.c -o app
```

---

## 2.8 交叉编译与多目标

```bash
sudo apt install gcc-aarch64-linux-gnu
aarch64-linux-gnu-gcc main.c -o app_arm64
```

Clang 自带多目标：

```bash
clang --target=aarch64-linux-gnu --sysroot=/path/to/sysroot main.c
```

常用：

```bash
--target=x86_64-w64-mingw32     # 编 Windows exe
--target=armv7m-none-eabi       # 裸机嵌入式
```

查看目标三元组：`gcc -dumpmachine`、`clang -print-targets`。

---

## 2.9 C++ 专属选项

```bash
-std=c++20
-fno-exceptions        # 禁异常（嵌入式/游戏常用，减小体积）
-fno-rtti              # 禁运行时类型信息（dynamic_cast/typeid 不可用）
-fno-threadsafe-statics# 局部静态初始化不加锁，略快
-ftemplate-depth=1024  # 模板递归深度
-fconcepts -fcoroutines# 老版本开启新特性
-Wnon-virtual-dtor -Woverloaded-virtual -Wold-style-cast -Wextra-semi
```

`-fno-exceptions` 下要用 `-fno-unwind-tables -fno-asynchronous-unwind-tables` 才能显著瘦身。

---

## 2.10 三套黄金模板

### 开发调试版

```bash
clang -std=c17 -Wall -Wextra -Wpedantic -Wshadow -Wformat=2 \
      -g3 -Og -DDEBUG \
      -fsanitize=address,undefined -fno-omit-frame-pointer \
      src/*.c -o app_debug
```

### 发布版

```bash
gcc -std=c17 -Wall -Wextra -O2 -DNDEBUG \
    -march=x86-64-v3 -mtune=generic \
    -flto -ffunction-sections -fdata-sections \
    -fstack-protector-strong -D_FORTIFY_SOURCE=2 \
    -Wl,--gc-sections,-z,relro,-z,now \
    src/*.c -o app
```

### 共享库版

```bash
gcc -std=c17 -O2 -fPIC -fvisibility=hidden \
    -Wl,-soname,libmylib.so.1 -shared \
    -Wl,--version-script=exports.map \
    src/*.c -o libmylib.so.1.0
```

配合源码里显式导出：

```c
__attribute__((visibility("default"))) int api_func(int);
```

`-fvisibility=hidden` 能显著减少导出符号、加快加载、避免符号冲突。

---

## 速查表（贴墙用）

```bash
# 阶段
-E 预处理 | -S 汇编 | -c 目标文件 | -o 输出
# 搜索
-I 头文件 | -L 库目录 | -l 库名 | -D 宏
# 标准
-std=c17 / c++20 | -pedantic
# 警告
-Wall -Wextra -Wshadow -Wformat=2 -Werror
# 优化
-O0 -Og -O1 -O2 -O3 -Os -Ofast | -march=native | -flto
# 调试
-g -g3 -ggdb3 -save-temps -H -v
# Sanitizer
-fsanitize=address,undefined | =thread | =memory(clang)
# 安全
-fstack-protector-strong -D_FORTIFY_SOURCE=2 -fPIE -pie -Wl,-z,relro
# 链接器
-fuse-ld=mold | -Wl,-rpath,'$ORIGIN' | -Wl,--gc-sections
```

## 本讲要点回顾

1. 发布用 `-O2`，调试用 `-Og -g3`，禁止随便上 `-Ofast`
2. Sanitizer 是现代调试首选：ASan+UBSan 日常，TSan 查竞争
3. `-march=native` 只用于本机运行，发布用 `-mtune=generic`
4. LTO + mold/lld 兼顾性能与链接速度
5. 发布二进制要加栈保护、FORTIFY、RELRO 等加固
6. C++ 可用 `-fno-exceptions/-fno-rtti` 换体积

## 课后练习

1. 用 `-O0/-O2/-O3/-Ofast` 编译同一个数值循环，记录耗时与结果差异（观察 fast-math 破坏精度）。
2. 故意写越界和 use-after-free，用 ASan 编译运行，读懂它的错误报告。
3. 写两个线程竞争同一变量，用 TSan 抓出来并修复。
4. 用 `-fopt-info-vec-missed` 找一段没被向量化的循环，改写后让它向量化。
5. 对同一程序比较 ld / lld / mold 的链接耗时，以及 `-flto` 前后的运行耗时。
