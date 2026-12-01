# 第 3 讲　流程控制与函数：if / for / while / def / lambda / global 全解

> 本讲目标：讲完分支与循环的全部关键字，深入函数参数机制、作用域规则与 lambda。

---

## 3.1 分支：`if` / `elif` / `else`

```python
score = 85

if score >= 90:
    grade = "A"
elif score >= 80:
    grade = "B"
elif score >= 70:
    grade = "C"
else:
    grade = "D"
```

**和 C 的三点区别**：

1. **条件不用括号**：`if x > 0:` 而不是 `if (x > 0)`
2. **末尾必须有冒号**，然后缩进
3. **没有 switch**（Python 3.10 才有 `match`，见第 7 讲）

### Python 的真值测试（truthiness）

Python 的 `if` 不只接受布尔值，**任何对象都能当条件**：

```python
if []:             print("空列表是假")
if "":             print("空串是假")
if 0:              print("0 是假")
if None:           print("不会执行")
if [1, 2]:         print("非空列表是真")
```

**判假清单**：`False`、`None`、`0`、`0.0`、`""`、`[]`、`{}`、`set()`、空容器。

于是有了 Pythonic 写法：

```python
name = input("名字：")
if name:                    # 等价于 if name != "":
    print(f"你好 {name}")
else:
    print("你没输入名字")

if not users:               # 等价于 if len(users) == 0:
    print("暂无用户")
```

### 三元表达式

```python
status = "成年" if age >= 18 else "未成年"
maxab = a if a > b else b
```

---

## 3.2 循环：`for` / `while` / `break` / `continue` / `pass`

### for：遍历任何可迭代对象

Python 的 `for` 和 C 的 `for` **完全不是一回事**。它是"**从容器里一个个取**"，不是"计数"。

```python
for i in range(5):          # 0,1,2,3,4
    print(i)

for ch in "Python":         # 遍历字符串
    print(ch)

for k, v in {"a": 1}.items():   # 同时解包
    print(k, v)
```

`range` 的三种用法：

```python
range(5)              # 0~4
range(1, 11)          # 1~10
range(0, 100, 5)      # 0,5,10,...,95
range(10, 0, -1)      # 10→1，倒序
```

**enumerate：带下标的遍历**（比 C 的 `for(i=0;...)` 更好用）

```python
fruits = ["apple", "banana", "cherry"]
for i, f in enumerate(fruits, start=1):
    print(f"{i}. {f}")
```

**zip：并行遍历多个序列**

```python
names = ["Alice", "Bob"]
scores = [95, 88]
for n, s in zip(names, scores):
    print(f"{n}: {s}")
```

### while：条件循环

```python
n = 5
while n > 0:
    print(n)
    n -= 1          # Python 没有 n-- 和 ++n！
print("发射！")
```

> **注意**：Python **没有 `++` / `--` 运算符**，只能写 `n -= 1`。这是刻意设计——`i++` 是很多 bug 的来源。

### break / continue

```python
for i in range(10):
    if i == 3:
        continue        # 跳过 3
    if i == 7:
        break           # 到 7 停
    print(i)
```

### 【Python 独有】循环的 else 分支

这是很多 Python 老手都不知道的特性：**循环正常结束（没被 break）时，执行 else**。

```python
for n in range(2, 10):
    for x in range(2, n):
        if n % x == 0:
            break
    else:
        print(f"{n} 是素数")      # 只有没 break 时才执行
```

一句话记忆：**else 在循环后 = "没被 break 打断才执行"**。

### `pass`：什么都不做的占位符

```python
def todo_later():
    pass             # 语法上需要有语句，但暂时不想写

if x > 0:
    pass             # 占位，后续补逻辑
```

`pass` 是**空操作**，纯粹为了满足语法。类似 C 里写一个空的分号 `;`。

---

## 3.3 函数：`def` 与 `return`

```python
def add(a, b):
    """返回两数之和"""
    return a + b
```

**参数机制（重点）**：Python 是 **"传对象引用"（pass by object reference）**：

- 传**不可变对象**（int、str、tuple）→ 函数内改不影响外面，效果像值传递
- 传**可变对象**（list、dict、set）→ 函数内能改内容，效果像传地址

```python
def f(n, lst):
    n += 1            # int 不可变 → 产生新对象，外面不受影响
    lst.append(99)    # list 可变 → 外面的列表真的被改了

x = 1
a = [1, 2]
f(x, a)
print(x, a)           # 1 [1, 2, 99]
```

这个行为比 C 更统一：**一切皆对象，变量只是标签**。

### 四种参数形式

```python
# ① 默认值参数
def greet(name, greeting="你好"):
    print(f"{greeting}，{name}")

# ② 关键字参数（调用时指定名字）
greet(name="小明", greeting="早上好")

# ③ *args：任意多个位置参数（收到元组）
def avg(*args):
    return sum(args) / len(args) if args else 0
print(avg(1, 2, 3, 4))       # 2.5

# ④ **kwargs：任意多个关键字参数（收到字典）
def print_info(**kwargs):
    for k, v in kwargs.items():
        print(f"{k} = {v}")
print_info(姓名="小明", 年龄=20)
```

参数顺序铁律：**位置参数 → *args → 默认值 → **kwargs**

```python
def f(a, b, *args, c=0, **kwargs):
    print(a, b, args, c, kwargs)
```

### 多返回值（C 做不到的优雅）

```python
def minmax(nums):
    return min(nums), max(nums)      # 实际返回的是元组

lo, hi = minmax([3, 1, 4, 1, 5])
print(lo, hi)          # 1 5
```

---

## 3.4 【必看】可变默认参数的经典大坑

```python
def bad_append(item, lst=[]):      # ❌ 危险！
    lst.append(item)
    return lst

print(bad_append(1))    # [1]
print(bad_append(2))    # [1, 2]  ← 不是 [2]！
print(bad_append(3))    # [1, 2, 3]
```

**原因**：默认参数在函数**定义时**创建一次，之后所有调用共用同一个列表。

**正确写法**：

```python
def good_append(item, lst=None):
    if lst is None:
        lst = []               # 每次调用新建
    lst.append(item)
    return lst
```

这个坑几乎每个 Python 程序员都踩过一次，记住它。

---

## 3.5 作用域：`global` 与 `nonlocal`

### LEGB 规则

Python 查找变量名的顺序：

```
L Local       函数内部
E Enclosing   外层函数（闭包）
G Global      模块全局
B Built-in    内置（print、len 等）
```

```python
x = "global"

def outer():
    x = "enclosing"
    def inner():
        x = "local"           # 不写 global/nonlocal 就是新建局部变量
        print(x)
    inner()
```

### `global`：函数内修改全局变量

```python
count = 0

def inc():
    global count         # 声明：我要用的是全局那个 count
    count += 1

inc(); inc()
print(count)             # 2
```

不加 `global` 会报错 `UnboundLocalError`——因为 Python 看到函数里有 `count += 1`，就认定 count 是局部变量，但读取时它还没赋值。

### `nonlocal`：修改外层函数的变量（闭包专用）

```python
def counter():
    n = 0
    def inc():
        nonlocal n       # 不是全局，是【外层函数】的 n
        n += 1
        return n
    return inc           # 返回闭包

c = counter()
print(c(), c(), c())     # 1 2 3，n 被记住了
```

对比 C 的 `static` 局部变量——这行代码实现了同样的"记忆"效果，但比 C 更灵活。

---

## 3.6 `lambda`：匿名函数

```python
add = lambda a, b: a + b
print(add(3, 5))          # 8
```

lambda 只能写**一个表达式**，不能写多条语句。它的价值在于**作为参数传递**：

```python
nums = [3, 1, 4, 1, 5]
nums.sort(key=lambda x: -x)          # 按降序排
print(nums)                          # [5,4,3,1,1]

students = [("Alice", 95), ("Bob", 88)]
students.sort(key=lambda s: s[1])    # 按成绩排
```

对比 C 的 `qsort` + 函数指针，Python 的 `key=lambda` 简洁得像魔法。

---

## 3.7 装饰器预备（第 6 讲详述）

函数是一等对象，可以当参数、当返回值：

```python
def log(func):
    def wrapper(*a, **kw):
        print(f"调用 {func.__name__}")
        return func(*a, **kw)
    return wrapper
```

---

## 3.8 综合示例：命令行待办事项

```python
def show(tasks):
    if not tasks:
        print("（空）")
    for i, t in enumerate(tasks, 1):
        print(f"{i}. {t}")

def main():
    tasks = []
    while True:
        print("\n1.查看 2.添加 3.删除 0.退出")
        choice = input("选择：").strip()
        if choice == "1":
            show(tasks)
        elif choice == "2":
            tasks.append(input("内容："))
        elif choice == "3":
            show(tasks)
            i = int(input("删除第几项：")) - 1
            if 0 <= i < len(tasks):
                tasks.pop(i)
        elif choice == "0":
            break
        else:
            print("无效选择")

if __name__ == "__main__":
    main()
```

`if __name__ == "__main__":` 的含义：只有直接运行本文件时才执行，被 import 时不执行——这是 Python 模块的标准入口，类似 C 的 `main`。

---

## 本讲要点回顾

- `if/elif/else` 不用括号但要冒号；空容器、0、None 都是假
- `for` 是遍历容器，配 `range`/`enumerate`/`zip` 使用
- Python 没有 `++`/`--`
- 循环可以带 `else`：没被 break 才执行
- `pass` 是语法占位符
- 可变对象作默认参数是经典大坑，要用 `None` 兜底
- 传参规则：不可变像值传递，可变像传地址
- `global` 改全局，`nonlocal` 改外层函数变量
- `lambda` 用于排序 key 等短回调

---

## 课后练习

1. 用 `for + else` 找出 2~100 的所有素数。
2. 写一个函数 `def stats(*nums)`，返回（个数, 总和, 平均, 最大, 最小）。
3. 用 `nonlocal` 实现一个可重置的计数器（`c()` 加一，`c.reset()` 归零）。
4. 解释为什么 `def f(x=[])` 有风险，并写出正确版本。
5. 用 lambda + sort 对 `["apple","kiwi","banana"]` 按字符串长度排序。

---

**下一讲预告**：面向对象——`class` 关键字、魔术方法、继承、多态、property，Python 的 OOP 比 C++ 简洁得多。
