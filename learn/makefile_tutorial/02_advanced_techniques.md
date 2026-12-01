# 第 2 讲　Makefile 进阶：自动依赖、多目录、函数与工程化模板

> 本讲目标：解决上一讲遗留的「头文件改了不重编」问题，掌握自动依赖生成、子目录组织、文本函数、静默输出、并行安全、二次展开，并最终得到一份可直接用的工程模板。
> 学完你能回答：`-MMD -MP` 各自做什么？`wildcard` 和 `shell` 有什么区别？并行 make 为什么会丢文件？`override` 什么时候用？

---

## 2.1 自动依赖：彻底解决头文件问题

### 问题复现

```makefile
main.o: main.c util.h
```

手写依赖意味着：**每加一个 `#include` 就要改 Makefile**，很快就会漏，于是出现「改了头文件却没重编，程序行为诡异」的经典 bug。

### 编译器能替我们生成依赖

GCC/Clang 有专门的选项：

| 选项 | 作用 |
|---|---|
| `-M` | 输出所有依赖（含系统头文件） |
| `-MM` | 只输出用户头文件（**我们要这个**） |
| `-MD` | 编译时同时生成 `.d`，不单独跑预处理 |
| `-MMD` | 同上，但忽略系统头文件 |
| `-MP` | 为每个头文件生成一个空规则，防止头文件被删后报错 |
| `-MT name` | 指定 `.d` 文件里的目标名 |

```bash
gcc -MM main.c
# main.o: main.c util.h
```

### 标准写法

```makefile
CFLAGS += -MMD -MP
OBJS := $(SRCS:.c=.o)
DEPS := $(OBJS:.o=.d)

-include $(DEPS)
```

原理：
1. 编译时 `gcc -MMD -MP -c main.c -o main.o` 顺带生成 `main.d`
2. `main.d` 内容就是 `main.o: main.c util.h defs.h`
3. `-include` 把这些规则拉进来，于是改任一头文件都会触发重编
4. `-` 前缀保证首次编译时 `.d` 还不存在也不报错

**`-MP` 为什么重要**：如果你删掉了 `util.h`，而某个 `.d` 里还写着依赖它，make 会报 `No rule to make target 'util.h'`。`-MP` 会额外生成：

```makefile
util.h:
```

这个空规则让 make 知道「头文件没了不算错，直接重编」。

---

## 2.2 多目录工程

### 目录结构

```
project/
├── Makefile
├── src/
│   ├── main.c
│   └── util/
│       └── util.c
├── include/
│   └── util.h
└── build/          # 所有产物放这里
```

### 正确写法（对象文件不污染源码目录）

```makefile
BUILD  := build
SRCDIR := src
INCDIR := include

SRCS := $(shell find $(SRCDIR) -name '*.c')
OBJS := $(patsubst $(SRCDIR)/%.c,$(BUILD)/%.o,$(SRCS))
DEPS := $(OBJS:.o=.d)

CFLAGS := -Wall -O2 -I$(INCDIR) -MMD -MP

$(BUILD)/%.o: $(SRCDIR)/%.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@
```

关键点：

- `find` 递归找源文件；也可用 `$(wildcard $(SRCDIR)/*.c)`，但它**不递归**
- `patsubst` 把 `src/util/util.c` 映射成 `build/util/util.o`
- `@mkdir -p $(dir $@)` 保证子目录存在；`$(dir $@)` 取目录部分
- 模式规则里源和目标在不同目录，**两边都要写路径**

> 注意 `build/%.o: src/%.c` 这种写法无法匹配 `src/util/util.c`（`%` 不跨 `/`）。用 `find` + 显式规则，或用 `vpath`：

```makefile
vpath %.c src:src/util
```

`vpath` 告诉 make 去哪些目录找先决条件。

---

## 2.3 递归 make 还是包含式

### 递归 make（不推荐）

```makefile
sub:
	$(MAKE) -C sub
```

问题：父子 make 无法共享依赖图，**并行构建（`make -j`）会失效或出错**，而且变量传递麻烦。

### 包含式（推荐）

子目录只提供「片段」`.mk`，主 Makefile `include` 进来，全局只有一张依赖图，并行构建才能正确工作。

---

## 2.4 文本处理函数大全

```makefile
$(wildcard src/*.c)                 # 匹配实际存在的文件
$(shell find src -name '*.c')       # 跑 shell 命令（更灵活但更慢）
$(patsubst %.c,%.o,$(SRCS))         # 模式替换
$(SRCS:.c=.o)                       # 简写的后缀替换
$(notdir src/main.c)                # main.c
$(dir src/main.c)                   # src/
$(basename main.c)                  # main
$(suffix main.c)                    # .c
$(addprefix build/,a.o b.o)         # build/a.o build/b.o
$(addsuffix .o,a b)                 # a.o b.o
$(filter %.c,$(FILES))              # 只保留 .c
$(filter-out %.o,$(FILES))          # 去掉 .o
$(sort a b a)                       # 排序并去重
$(strip  a  b  )                    # 去掉多余空格
$(subst from,to,text)               # 字符串替换
$(if $(DEBUG),-g,-O2)               # 条件
$(foreach f,$(SRCS),$(info $f))     # 循环
$(call myfunc,a,b)                  # 调用自定义宏
```

### 自定义宏

```makefile
define compile_template
$(1): $(2)
	$$(CC) $$(CFLAGS) -c $$< -o $$@
endef

$(eval $(call compile_template,build/foo.o,src/foo.c))
```

注意宏体里的 `$` 要写 `$$`（延迟展开）。`$(eval)` 把文本当作 Makefile 再解析一次，是高级技巧的核心。

---

## 2.5 静默与彩色输出

默认每行命令都回显，刷屏严重。

```makefile
V ?= 0
ifeq ($(V),0)
    Q := @
    SILENT := --silent --no-print-directory
else
    Q :=
endif

$(BUILD)/%.o: $(SRCDIR)/%.c
	@echo "  CC      $@"
	$(Q)$(CC) $(CFLAGS) -c $< -o $@
```

```bash
make            # 只显示 "  CC build/main.o"
make V=1        # 显示完整命令
```

彩色：

```makefile
GREEN := \033[32m
RESET := \033[0m
	@echo -e "$(GREEN)[OK]$(RESET) $@"
```

---

## 2.6 并行构建与顺序依赖

```bash
make -j$(nproc)
```

### 并行安全的三条纪律

1. **目录要先建**：用 `order-only prerequisite`（顺序依赖）   —— `|` 右边的东西更新不触发重编，但保证先执行：

```makefile
$(BUILD)/%.o: $(SRCDIR)/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD):
	mkdir -p $@
```

2. **不要有两个规则写同一个文件**
3. **递归 make 会破坏并行**，避免 `make -C`

### `.NOTPARALLEL` 与 `.WAIT`

```makefile
.NOTPARALLEL: clean distclean      # 某些目标不并行
```

---

## 2.7 二次展开 .SECONDEXPANSION

想让依赖列表根据目标动态计算：

```makefile
.SECONDEXPANSION:

$(BUILD)/%.o: $(SRCDIR)/%.c | $$(dir $$@)
	$(CC) $(CFLAGS) -c $< -o $@
```

开启后，`$$@` 在第一阶段保留，第二阶段才展开成真实目标名。

---

## 2.8 静态库与多目标

```makefile
LIB := libutil.a
$(LIB): $(OBJS)
	$(AR) rcs $@ $^
	ranlib $@

app: main.o $(LIB)
	$(CC) main.o -L. -lutil -o $@
```

`ar rcs`：r=插入、c=创建、s=写索引。

---

## 2.9 安装、测试与打包

```makefile
PREFIX ?= /usr/local
BINDIR := $(PREFIX)/bin

install: app
	install -d $(DESTDIR)$(BINDIR)
	install -m 755 app $(DESTDIR)$(BINDIR)/app

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/app

test: app
	./app --selftest

format:
	find src -name '*.[ch]' | xargs clang-format -i

lint:
	clang-tidy src/*.c -- $(CFLAGS)
```

`DESTDIR` 是打包的标准约定（`make install DESTDIR=/tmp/pkg`）。

---

## 2.10 终极模板（可直接复制使用）

```makefile
# ---------- 用户可覆盖 ----------
TARGET  := app
BUILD  ?= build
SRCDIR := src
INCDIR := include
CC     := gcc
DEBUG  ?= 0

# ---------- 编译参数 ----------
CFLAGS := -Wall -Wextra -Wpedantic -std=c17 -I$(INCDIR) -MMD -MP
ifeq ($(DEBUG),1)
    CFLAGS += -O0 -g -fsanitize=address,undefined -DDEBUG
    LDFLAGS += -fsanitize=address,undefined
else
    CFLAGS += -O2 -DNDEBUG
endif
LDLIBS := -lm

# ---------- 自动收集 ----------
SRCS := $(shell find $(SRCDIR) -name '*.c')
OBJS := $(patsubst $(SRCDIR)/%.c,$(BUILD)/%.o,$(SRCS))
DEPS := $(OBJS:.o=.d)

.PHONY: all clean run install test format
all: $(TARGET)

$(TARGET): $(OBJS)
	@echo "  LINK    $@"
	$(CC) $^ $(LDFLAGS) $(LDLIBS) -o $@

$(BUILD)/%.o: $(SRCDIR)/%.c | $(BUILD)
	@echo "  CC      $@"
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD):
	@mkdir -p $@

run: all
	./$(TARGET)

test: all
	./$(TARGET) --test

clean:
	rm -rf $(BUILD) $(TARGET)

-include $(DEPS)
```

这份模板具备：自动依赖、子目录、Debug/Release 开关、ASan 消毒器、静默美化输出、并行安全。

---

## 2.11 什么时候该放弃 Makefile

Makefile 适合「编译 C/C++」。如果你的项目是：

- 大型 C++ 跨平台工程 → **CMake**（生成 Makefile/Ninja/Xcode）
- 追求极速增量构建 → **Ninja**
- Rust → Cargo；Go → go build；Python → pyproject.toml

但懂得 Makefile 依然有价值：**CMake 生成的就是构建图，Ninja 文件的语义与 Makefile 高度同源**，调试它们时你会感谢自己学过 make。

---

## 本讲要点回顾

1. `-MMD -MP` + `-include $(DEPS)` 是自动依赖的标准答案
2. 多目录用 `patsubst` + `$(dir $@)` + order-only 依赖建目录
3. `wildcard` 不递归，`shell find` 递归；`$(eval)`/`$(call)` 实现元编程
4. 并行构建要避免递归 make、保证目录先建、不重复写同一文件
5. `V=0/1` 控制静默输出，`DESTDIR/PREFIX` 是安装约定
6. 大项目交给 CMake，但底层原理一样

## 课后练习

1. 把第 1 讲的 Makefile 改造成自动依赖版，删除 `util.h` 验证不报错。
2. 建立 `src/`、`src/math/`、`include/`、`build/` 四级目录，让 `make -j8` 正确并行构建。
3. 实现 `make release` 与 `make debug`（后者带 ASan），并用 ASan 抓一个真实的越界 bug。
4. 添加 `make dist` 把源码和产物打成 `tar.gz`，用 `$(shell git describe)` 命名版本。
5. 对比 `make` 与 `ninja` 在 1000 个文件增量编译时的耗时。
