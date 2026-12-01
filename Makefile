# ============================================================
# 超级无敌战神 Makefile —— 一套统治所有 C/C++ 项目的终极模板
# 支持：可执行文件 / 共享库 / 静态库 / 混合输出
# 自动扫描源文件 / 自动生成依赖 / 一键 init / 跨平台兼容
# ============================================================

# ---------- 项目配置（改这里就够了）----------
PROJECT_NAME    ?= PaperMoonFOS
TARGET_TYPE     ?= shared          # exe | shared | static | mixed
EXECUTABLE      ?= main         # TARGET_TYPE=exe 时的输出文件名
SHARED_LIB      ?= KERNEL.so    # TARGET_TYPE=shared 时的 .so 名
STATIC_LIB      ?= foo.a     # TARGET_TYPE=static 时的 .a 名

# 源文件目录（自动递归扫描）
SRC_DIRS        ?= src
INC_DIRS        ?= src/include
BUILD_DIR       ?= build

# 编译器与标准
CC              ?= gcc
CXX             ?= g++
STDC            ?= c17
STDCXX          ?= c++20
CFLAGS          ?= -Wall -Wextra -Wpedantic -Wshadow -Wformat=2 \
                   -Wstrict-overflow=5 -Wconversion -Wcast-qual
CXXFLAGS        ?= $(CFLAGS) -Wold-style-cast -Wnon-virtual-dtor

# 优化与调试（Debug: make DEBUG=1）
ifeq ($(DEBUG),1)
    OPTFLAGS    := -O0 -g3 -fsanitize=address,undefined -fno-omit-frame-pointer
    LDFLAGS     += -fsanitize=address,undefined
else
    OPTFLAGS    := -O2 -march=native -flto -DNDEBUG
    LDFLAGS     += -flto
endif

# ---------- 自动推导（不用手动改）----------
rwildcard       = $(foreach d,$(wildcard $(1:=/*)),$(call rwildcard,$d,$2) $(filter $(subst *,%,$2),$d))

C_SRCS          := $(call rwildcard,$(SRC_DIRS),*.c)
CPP_SRCS        := $(call rwildcard,$(SRC_DIRS),*.cpp)
ALL_SRCS        := $(C_SRCS) $(CPP_SRCS)

C_OBJS          := $(patsubst %.c,$(BUILD_DIR)/obj/%.o,$(C_SRCS))
CPP_OBJS        := $(patsubst %.cpp,$(BUILD_DIR)/obj/%.o,$(CPP_SRCS))
ALL_OBJS        := $(C_OBJS) $(CPP_OBJS)

DEPS            := $(ALL_OBJS:.o=.d)

# 头文件路径
INC_FLAGS       := $(addprefix -I,$(INC_DIRS)) $(addprefix -I,$(sort $(dir $(ALL_SRCS))))

# ---------- 目标定义 ----------
.PHONY: all init clean cleanall rebuild info

# 根据 TARGET_TYPE 决定构建目标
ifeq ($(TARGET_TYPE),exe)
    TARGET      := $(BUILD_DIR)/bin/$(EXECUTABLE)
    LINK_EXEC   := yes
else ifeq ($(TARGET_TYPE),shared)
    TARGET      := $(BUILD_DIR)/lib/$(SHARED_LIB)
    LINK_SHARED := yes
else ifeq ($(TARGET_TYPE),static)
    TARGET      := $(BUILD_DIR)/lib/$(STATIC_LIB)
    LINK_STATIC := yes
else ifeq ($(TARGET_TYPE),mixed)
    TARGET      := $(BUILD_DIR)/bin/$(EXECUTABLE) \
                   $(BUILD_DIR)/lib/$(SHARED_LIB) \
                   $(BUILD_DIR)/lib/$(STATIC_LIB)
    LINK_EXEC   := yes
    LINK_SHARED := yes
    LINK_STATIC := yes
endif

all: $(TARGET)

# ---------- 编译规则 ----------
# C 文件编译
$(BUILD_DIR)/obj/%.o: %.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(OPTFLAGS) $(INC_FLAGS) -MMD -MP -c $< -o $@

# C++ 文件编译
$(BUILD_DIR)/obj/%.o: %.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) $(OPTFLAGS) $(INC_FLAGS) -MMD -MP -c $< -o $@

# ---------- 链接规则 ----------
# 可执行文件
ifeq ($(LINK_EXEC),yes)
$(BUILD_DIR)/bin/$(EXECUTABLE): $(ALL_OBJS)
	@mkdir -p $(BUILD_DIR)/bin
	$(CXX) $(ALL_OBJS) $(LDFLAGS) -o $@
	@echo "✅ 可执行文件: $@"
endif

# 共享库（.so）
ifeq ($(LINK_SHARED),yes)
$(BUILD_DIR)/lib/$(SHARED_LIB): $(ALL_OBJS)
	@mkdir -p $(BUILD_DIR)/lib
	$(CC) -shared $(ALL_OBJS) $(LDFLAGS) -o $@
	@echo "✅ 共享库: $@"
endif

# 静态库（.a）
ifeq ($(LINK_STATIC),yes)
$(BUILD_DIR)/lib/$(STATIC_LIB): $(ALL_OBJS)
	@mkdir -p $(BUILD_DIR)/lib
	ar rcs $@ $(ALL_OBJS)
	@echo "✅ 静态库: $@"
endif

# ---------- 辅助命令 ----------
# 一键创建 build 目录结构
init:
	@mkdir -p $(BUILD_DIR)/bin
	@mkdir -p $(BUILD_DIR)/obj
	@mkdir -p $(BUILD_DIR)/lib
	@echo "📁 build 目录结构已创建"

# 清理编译产物（保留目录结构）
clean:
	rm -rf $(BUILD_DIR)/obj/*
	rm -f $(BUILD_DIR)/bin/*
	rm -f $(BUILD_DIR)/lib/*
	@echo "🧹 清理完成"

# 彻底删除 build 目录
cleanall:
	rm -rf $(BUILD_DIR)
	@echo "💀 build 目录已删除"

# 显示项目信息
info:
	@echo "═══════════════════════════════"
	@echo "  📦 项目: $(PROJECT_NAME)"
	@echo "  🎯 类型: $(TARGET_TYPE)"
	@echo "  🔧 编译器: $(shell $(CC) --version | head -1)"
	@echo "  📂 源文件数: $(words $(ALL_SRCS))"
	@echo "  📄 头文件路径: $(INC_DIRS)"
	@echo "  ⚙️  优化: $(if $(DEBUG),Debug (ASan+UBSan),Release (O2+LTO))"
	@echo "═══════════════════════════════"

# 重新构建
rebuild: clean all

# ---------- 包含自动生成的依赖 ----------
-include $(DEPS)
