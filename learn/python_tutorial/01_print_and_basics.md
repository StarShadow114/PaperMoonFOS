# 第 1 讲　从 print 开始：Python 的哲学与基础语法

> 本讲目标：理解 Python 和 C 的根本差异，掌握变量、输入输出、注释与缩进规则。

---

## 1.1 Python 与 C：两种完全不同的世界观

如果你学过 C，第一次写 Python 会觉得"这不可能吧"：

```python
print("Hello, World!")
```

没有 `#include`，没有 `main`，没有分号，没有类型声明，没有大括号。**一行就够了。**

为什么会这样？因为两者的设计目标根本不同：

| | C | Python |
|---|---|---|
| 定位 | 贴近硬件的系统语言 | 贴近人类的脚本语言 |
| 类型 | 静态、需声明 | 动态、自动推断 |
| 内存 | 手动 malloc/free | 自动垃圾回收 |
| 速度 | 快（编译成机器码） | 慢（解释执行） |
| 代码量 | 多 | 少（约 C 的 1/5） |

一句话：**C 让你控制机器，Python 让机器迁就你。**

运行方式：

```bash
$ python hello.py          # 直接运行
$ python -i hello.py       # 运行后进入交互模式
```

---

## 1.2 print：你的第一个函数

```python
print("Hello, World!")
print("我叫", "小明", 20)          # 多个值，默认用空格隔开
print("年龄", 20, sep=":", end="!\n")   # sep 改分隔符，end 改结尾
```

`print` 的完整签名是：

```python
print(*objects, sep=' ', end='\n', file=sys.stdout, flush=False)
```

- `sep`：多个对象之间的分隔，默认一个空格
- `end`：结束字符，默认换行
- `file`：输出目标，默认是屏幕，可以改成文件

```python
print("不换行哦", end="")
print("接在后面")

with open("log.txt", "w", encoding="utf-8") as f:
    print("写进文件", file=f)
```

### f-string：现代 Python 最舒服的特性

```python
name = "小明"
age = 20
print(f"我叫{name}，今年{age}岁，明年{age+1}岁")
```

f-string（Python 3.6+）在字符串前加 `f`，大括号里直接写表达式。它比 `%` 格式化和 `str.format()` 都更快更清晰：

```python
pi = 3.1415926
print(f"圆周率：{pi:.2f}")          # 圆周率：3.14
print(f"{'右对齐':>10}|")           #      右对齐|
print(f"{255:#x}")                  # 0xff
```

---

## 1.3 变量：不用声明类型，但有类型

```python
a = 10              # int
b = 3.14            # float
c = "hello"         # str
d = True            # bool
e = None            # NoneType，表示"没有值"
```

**Python 变量没有"声明"，只有"绑定"**。`a = 10` 的含义是：创建一个整数对象 10，然后把名字 `a` 贴到它身上。

所以变量可以随时换类型：

```python
x = 10
x = "现在我是字符串了"      # 合法，C 里绝对不行
```

用 `type()` 查看类型，`id()` 查看对象身份（类似地址）：

```python
print(type(10))        # <class 'int'>
print(id(10))          # 对象在内存中的唯一编号
```

### 变量命名的铁律

```python
name = "ok"            # ✅
_name = "私有约定"      # ✅ 单下划线开头有特殊含义
__age = 18             # ✅ 双下划线会触发名称改写
1name = "x"            # ❌ 不能数字开头
class = "x"            # ❌ 不能用关键字
我的变量 = 1            # ✅ Python 3 支持中文（但不推荐）
```

---

## 1.4 【重点】Python 全部关键字总览

Python 3.11 一共 **35 个关键字**。本套教程会逐个讲完，这里是地图：

```python
>>> import keyword
>>> print(len(keyword.kwlist), keyword.kwlist)
35 ['False', 'None', 'True', 'and', 'as', 'assert', 'async', 'await',
    'break', 'class', 'continue', 'def', 'del', 'elif', 'else',
    'except', 'finally', 'for', 'from', 'global', 'if', 'import', 'in',
    'is', 'lambda', 'nonlocal', 'not', 'or', 'pass', 'raise', 'return',
    'try', 'while', 'with', 'yield']
```

按功能分类（✅ 表示本讲涉及，其余在后续讲）：

| 类别 | 关键字 | 讲解位置 |
|---|---|---|
| 值 | `True` `False` `None` | ✅ 本讲 |
| 逻辑运算 | `and` `or` `not` | ✅ 本讲 |
| 成员/身份 | `in` `is` | ✅ 本讲 / 第2讲 |
| 分支 | `if` `elif` `else` | 第3讲 |
| 循环 | `for` `while` `break` `continue` | 第3讲 |
| 函数 | `def` `return` `lambda` `yield` | 第3、6讲 |
| 异常 | `try` `except` `finally` `raise` `assert` | 第5讲 |
| 模块 | `import` `from` `as` | 第5讲 |
| 作用域 | `global` `nonlocal` | 第3讲 |
| 类 | `class` | 第4讲 |
| 资源管理 | `with` | 第5讲 |
| 删除 | `del` | 第2讲 |
| 协程 | `async` `await` | 第7讲 |
| 占位 | `pass` | 第3讲 |

### 本讲先讲这几个

**`True` / `False`**：布尔值，首字母必须大写（C 里是小写 true/false）。

**`None`**：表示"什么都没有"，等价于 C 的 NULL。判断时**必须用 `is`**：

```python
x = None
if x is None:        # ✅ 正确
    print("空")
if x == None:        # ⚠️ 能跑但不规范
    pass
```

**`and` / `or` / `not`**：逻辑运算，但和 C 不同，它们返回的是**值**而不是 True/False：

```python
print(3 and 5)        # 5    → 都真，返回最后一个
print(0 and 5)        # 0    → 遇假返回假的
print(3 or 5)         # 3    → 遇真返回真的
print(0 or "默认")    # "默认"  ← 常用技巧：给默认值
```

这个特性催生了 Python 的经典写法：

```python
name = input_name or "匿名用户"      # 空字符串就用默认值
```

**`is` vs `==`**：`==` 比内容，`is` 比身份（是不是同一个对象）。

```python
a = [1, 2]
b = [1, 2]
print(a == b)     # True，内容一样
print(a is b)     # False，两个不同对象
c = a
print(a is c)     # True
```

---

## 1.5 缩进：Python 最独特的语法

C 用 `{}` 划分代码块，Python 用**缩进**：

```python
age = 20
if age >= 18:
    print("成年人")        # ← 缩进 4 个空格，属于 if
    print("可以投票")
print("程序结束")          # ← 不缩进，在 if 外面
```

**规则**：

1. 同一代码块缩进必须一致（**强烈建议 4 个空格**）
2. 冒号 `:` 之后必须缩进
3. **不要混用 Tab 和空格**（会报 `TabError`）

```python
if True:
print("错！")        # IndentationError: expected an indented block
```

这是 Python 最优雅也最让人抓狂的设计——优雅在于代码天然整齐，抓狂在于复制粘贴常常缩进错乱。

---

## 1.6 注释与 docstring

```python
# 这是单行注释

"""
这是多行字符串，
常被当作多行注释用，
实际上是文档字符串（docstring）。
"""
```

```python
def add(a, b):
    """返回两数之和。

    Args:
        a: 第一个数
        b: 第二个数
    """
    return a + b

print(add.__doc__)     # 可以读取文档
help(add)              # 交互式查看
```

---

## 1.7 input：读取用户输入

```python
name = input("请输入你的名字：")
print(f"你好，{name}")
```

**关键：input 永远返回字符串**，做数学运算必须转换：

```python
age = int(input("年龄："))           # 转整数
height = float(input("身高(米)："))  # 转小数
```

```python
# 安全的输入
try:
    n = int(input("请输入数字："))
except ValueError:
    print("你输入的不是数字！")
```

**对比 C**：Python 的 `input` 不需要 `&`，不需要格式符，不会缓冲区溢出——C 那四个 scanf 的坑，Python 一个都没有。

---

## 1.8 第一个完整程序：BMI 计算器

```python
# -*- coding: utf-8 -*-
"""BMI 指数计算器"""

name = input("姓名：")
height = float(input("身高（米）："))
weight = float(input("体重（公斤）："))

bmi = weight / (height ** 2)      # ** 是幂运算符，C 里要写 pow()

print(f"\n{name} 的 BMI 值为 {bmi:.1f}")

if bmi < 18.5:
    print("偏瘦")
elif bmi < 24:
    print("正常")
elif bmi < 28:
    print("偏胖")
else:
    print("肥胖")
```

注意几个 Python 特色：

- `**` 表示幂（`2**10 == 1024`）
- `//` 表示整除（`5//2 == 2`）
- `/` 永远返回浮点数（`4/2 == 2.0`，和 C 完全不同！）
- `elif` 是 `else if` 的缩写

---

## 本讲要点回顾

- Python 代码更短，因为类型、内存都由解释器管理
- `print` 用 `sep`/`end` 控制格式，f-string 是首选格式化方式
- 变量是"名字绑定到对象"，可以随时换类型
- 35 个关键字，本讲讲了 `True/False/None/and/or/not/is`
- `and`/`or` 返回**值**，不只是布尔
- 缩进代替大括号，4 个空格
- `input()` 永远返回字符串
- `/` 是真除法，`//` 是整除，`**` 是幂

---

## 课后练习

1. 写一个程序，输入华氏温度，输出摄氏温度（C = (F-32)×5/9）。
2. 用 f-string 打印一个商品小票：商品名、单价、数量、总价（保留两位小数）。
3. 验证 `0 or "默认"` 和 `3 and 5` 的结果，并解释为什么。
4. 用 `keyword` 模块打印全部 35 个关键字，数一数认得几个。

---

**下一讲预告**：Python 的六大内置数据结构——列表、元组、字典、集合、字符串、字节。它们是你之后 90% 代码的主角。
