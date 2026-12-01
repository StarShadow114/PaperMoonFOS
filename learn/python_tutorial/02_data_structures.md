# 第 2 讲　六大内置数据结构：列表、元组、字典、集合、字符串、字节

> 本讲目标：把 Python 最常用的容器吃透，并讲清 `in`、`is`、`del` 三个关键字的真实用法。

---

## 2.1 列表 list：Python 的"万能数组"

C 的数组定长、同类型、不能扩容。Python 的列表：**变长、可装任意类型、自带一堆方法**。

```python
nums = [1, 3, 5, 7, 9]
mixed = [1, "hello", 3.14, True, [1, 2]]    # 什么都能装
empty = []
```

### 下标与切片（Python 的独门绝技）

```python
a = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]

print(a[0])        # 0
print(a[-1])       # 9  ← 负数表示从末尾数！C 里越界，Python 里合法
print(a[2:5])      # [2, 3, 4]   左闭右开
print(a[:3])       # [0, 1, 2]
print(a[7:])       # [7, 8, 9]
print(a[::-1])     # [9,...,0]   ← 一行反转列表！
print(a[::2])      # [0,2,4,6,8] 步长 2
```

切片完整语法是 `a[起:止:步长]`。**这是 Python 比 C 高效十倍的地方**——反转数组，C 要写循环，Python 写 `[::-1]`。

### 列表的增删查改

```python
a = [1, 2, 3]

a.append(4)            # 末尾加 → [1,2,3,4]
a.insert(0, 99)        # 下标0插入 → [99,1,2,3,4]
a.extend([5, 6])       # 合并另一个列表
a.pop()                # 删末尾并返回
a.pop(0)               # 删指定下标
a.remove(3)            # 按【值】删除第一个 3
del a[0]               # ← del 关键字：删下标
del a[1:3]             # 删一段
a.clear()              # 清空

print(a.index(2))      # 查下标
print(a.count(1))      # 统计出现次数
a.sort()               # 原地排序
a.reverse()            # 原地反转
```

> **`del` 关键字**：它不只能删列表元素，能删**任何名字**：
> ```python
> x = 10
> del x                # 删除变量，之后再访问会 NameError
> del my_dict["key"]   # 删字典项
> ```

### 列表推导式（Python 的标志性语法）

```python
squares = [x**2 for x in range(10)]
print(squares)        # [0,1,4,9,16,25,36,49,64,81]

evens = [x for x in range(20) if x % 2 == 0]
pairs = [(x, y) for x in range(3) for y in range(2)]
```

对比 C 写同样的事需要 5 行循环——这就是"人生苦短，我用 Python"的由来。

---

## 2.2 元组 tuple：不可变的列表

```python
t = (1, 2, 3)
t[0]                # ✅ 能读
# t[0] = 99         # ❌ TypeError: 元组不支持赋值
```

**为什么需要不能改的列表？**

1. **安全**：常量集合不会被误改
2. **能当字典的 key**（列表不行，因为可变的不能哈希）
3. **更快**，占用内存更少

```python
point = (3, 5)
x, y = point                  # 元组解包
a, b = b, a                   # 交换变量！不用临时变量，比 C 的 swap 优雅太多
```

> **坑**：单元素元组必须写逗号：
> ```python
> t = (1)       # 这是整数 1！
> t = (1,)      # 这才是元组
> ```

---

## 2.3 字典 dict：Python 的灵魂

C 没有内置哈希表，要自己实现。Python 直接给你 `dict`，而且性能极好。

```python
scores = {"Alice": 95, "Bob": 88, "Charlie": 92}

print(scores["Alice"])        # 95
scores["David"] = 100         # 新增
scores["Bob"] = 90            # 修改
del scores["Charlie"]         # 删除

print(scores.get("Eve", 0))   # 0 ← 不存在时给默认值，不报错
print("Alice" in scores)      # True ← in 关键字：判断 key 是否存在
```

### 遍历字典

```python
for k in scores:                        # 默认遍历 key
    print(k, scores[k])

for k, v in scores.items():             # 推荐：同时拿键值对
    print(f"{k}: {v}")

for v in scores.values(): ...
for k in scores.keys(): ...
```

### 字典推导式

```python
squares = {x: x**2 for x in range(1, 6)}
# {1:1, 2:4, 3:9, 4:16, 5:25}
```

---

## 2.4 集合 set：去重与数学运算

```python
s = {1, 2, 3, 2, 1}
print(s)          # {1, 2, 3} ← 自动去重！

nums = [1, 2, 2, 3, 3, 3]
unique = list(set(nums))      # 一行去重
```

集合运算（这是 set 的独有价值）：

```python
a = {1, 2, 3, 4}
b = {3, 4, 5, 6}

print(a | b)      # 并集 {1,2,3,4,5,6}
print(a & b)      # 交集 {3,4}
print(a - b)      # 差集 {1,2}
print(a ^ b)      # 对称差集 {1,2,5,6}
```

---

## 2.5 字符串 str：不可变的字符序列

```python
s = "Hello, Python"
print(s[0])        # H
print(s[-1])       # n
print(s[0:5])      # Hello
print(len(s))      # 13
```

### 常用方法（一定要熟）

```python
s.upper()          # 全大写
s.lower()          # 全小写
s.strip()          # 去两端空白（清理 input 的利器）
s.split(",")       # 按逗号切分成列表
"-".join(["a","b"]) # → "a-b"
s.replace("o","0") # 替换
s.startswith("He") # True
s.find("Py")       # 返回下标，找不到返回 -1
"123".isdigit()    # 判断是否全是数字
```

### 格式化三种方式（演进史）

```python
name, age = "小明", 20

"我叫%s，今年%d岁" % (name, age)              # ① C 风格（老）
"我叫{}，今年{}岁".format(name, age)          # ② format 方法
f"我叫{name}，今年{age}岁"                     # ③ f-string（推荐）
```

---

## 2.6 bytes 与 bytearray：处理二进制

和 C 打交道（见《C/CPP 与蟒蛇的合作》那本）时必须懂：

```python
b = b"hello"                  # bytes 字面量，前面加 b
print(type(b))                # <class 'bytes'>
print(b[0])                   # 104（int，不是字符）

s = "你好"
raw = s.encode("utf-8")       # str → bytes：b'\xe4\xbd\xa0\xe5\xa5\xbd'
back = raw.decode("utf-8")    # bytes → str

buf = bytearray(10)           # 可变的字节数组，类似 C 的 unsigned char buf[10]
```

---

## 2.7 关键字深讲：`in` 和 `is`

### `in`：成员检测，四种用法

```python
3 in [1, 2, 3]             # True，列表
"a" in "abc"               # True，子串
"key" in my_dict           # True，查 key（O(1)，极快）
3 in {1, 2, 3}             # True，集合（O(1)）
```

`not in` 是反过来：

```python
if username not in banned_list:
    print("允许登录")
```

> **性能知识**：`x in list` 是 O(n)，`x in set/dict` 是 O(1)。数据量大的查询，一定要用集合或字典。

### `is`：身份比较

```python
a = [1, 2]
b = a
print(a is b)      # True，同一个对象
print(a == b)      # True，内容也相同

# 小整数缓存（CPython 实现细节）
x = 100; y = 100
print(x is y)      # True（-5~256 被缓存）
x = 1000; y = 1000
print(x is y)      # False（在函数中）→ 所以数字永远用 == 比较
```

**结论**：`is` 只用于和 `None`、`True`、`False` 比较；比较值一律用 `==`。

---

## 2.8 可变 vs 不可变（理解 Python 的钥匙）

| 类型 | 可变？ |
|---|---|
| list / dict / set / bytearray | ✅ 可变 |
| int / float / bool / str / tuple / bytes / frozenset | ❌ 不可变 |

**为什么字符串不可变会影响你？**

```python
s = "hello"
s += " world"        # 不是"追加"，而是创建了新字符串！
```

所以拼接大量字符串时，正确的是：

```python
parts = []
for i in range(10000):
    parts.append(str(i))
result = "".join(parts)      # ✅ 快
```

**可变对象作默认参数的经典坑**（第 3 讲详述）：

```python
def bad(a=[]):        # ❌ 默认列表在函数定义时创建，所有调用共享它
    a.append(1)
    return a
```

---

## 本讲要点回顾

- list 用切片 `a[起:止:步]`，`[::-1]` 一行反转
- 列表推导式 `[x for x in ... if ...]` 是 Python 灵魂
- tuple 不可变，能当 dict 的 key；交换变量 `a,b=b,a`
- dict 的 `get(key, 默认)` 和 `in` 判断是日常主力
- set 自动去重，支持 `| & - ^` 集合运算
- `in` 查 list 是 O(n)，查 set/dict 是 O(1)
- `is` 只用于 None/True/False，其他用 `==`
- `del` 能删变量、元素、字典项
- 字符串不可变，大量拼接用 `"".join(list)`

---

## 课后练习

1. 用列表推导式生成 1~100 中所有能被 3 或 5 整除的数。
2. 输入一段英文，用字典统计每个单词出现次数，并按次数降序输出。
3. 用集合求两个列表的交集、并集、差集。
4. 写一个函数，用 `del` 删除列表中所有偶数（提示：倒序遍历）。
5. 验证 `"".join()` 和 `+=` 拼接一万个字符串的速度差异（用 `time` 模块）。

---

**下一讲预告**：流程控制与函数——把 Python 的 `if/for/while`、`def/return/lambda/global/nonlocal` 关键字一次讲完。
