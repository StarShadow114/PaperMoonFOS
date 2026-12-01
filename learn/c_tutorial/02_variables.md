# 第 2 讲　变量、常量与数据类型：内存是一排带编号的柜子

> 本讲目标：彻底搞懂"变量到底是什么"，以及为什么 C 有那么多种 int。

---

## 2.1 变量的三要素：名字、类型、值

上一讲说过，内存像一排柜子。那么：

- **变量** = 给某个柜子起了个**名字**
- **类型** = 这个柜子的**大小和能装的东西**
- **值** = 柜子里实际装的**内容**

```c
int age = 20;
```

这一行干了三件事：

1. 向内存申请一块能放下 `int` 的空间（通常 4 字节）；
2. 给这块空间起名为 `age`；
3. 把 `20` 这个二进制数放进去。

> **一句话定义（请背下来）**：变量是**有名字的内存空间**，类型决定了这块空间的**大小**和**解释方式**。

---

## 2.2 基本数据类型全家福

### 整型家族

| 类型 | 典型字节数 | 取值范围 | 格式符 |
|---|---|---|---|
| `char` | 1 | -128 ~ 127 | `%c` / `%d` |
| `short` | 2 | ±3.2 万 | `%hd` |
| `int` | 4 | ±21 亿 | `%d` |
| `long` | 4/8 | 更大 | `%ld` |
| `long long` | 8 | ±9.2×10¹⁸ | `%lld` |

**为什么要有这么多种？** 因为内存有限。存一个人的年龄用 `char`（1 字节）就够了，用 `long long`（8 字节）是浪费八倍空间。嵌入式开发里这件事生死攸关。

**unsigned 前缀**：表示无符号，只存非负数，范围翻倍。

```c
unsigned int a = 4000000000;   // 普通 int 存不下，unsigned 可以
```

```c
#include <stdio.h>
int main(void)
{
    unsigned char c = 255;
    printf("%u\n", c);      // 255
    c = c + 1;
    printf("%u\n", c);      // 0  ← 溢出了！绕回来了
    return 0;
}
```

> **坑：整数溢出不报错**。C 语言信任程序员，溢出时它悄悄把高位扔掉。这是无数安全漏洞的源头。

用 `<limits.h>` 可以查到各类型边界：

```c
#include <stdio.h>
#include <limits.h>
int main(void)
{
    printf("int 范围：%d ~ %d\n", INT_MIN, INT_MAX);
    printf("long long 最大：%lld\n", LLONG_MAX);
    return 0;
}
```

### 浮点家族

| 类型 | 字节 | 精度 | 格式符 |
|---|---|---|---|
| `float` | 4 | 约 7 位有效数字 | `%f` |
| `double` | 8 | 约 15 位 | `%lf`（printf 里 `%f` 也行） |
| `long double` | 16 | 更高 | `%Lf` |

```c
float f = 3.14159265358979f;    // 注意末尾的 f
double d = 3.14159265358979;
printf("float : %.10f\n", f);   // 3.1415927410 ← 后面全是误差
printf("double: %.10f\n", d);   // 3.1415926536
```

> **浮点数不能精确相等比较**，这是计算机科学的常识，也是面试高频题：
> ```c
> double a = 0.1 + 0.2;
> if (a == 0.3)  printf("相等\n");   // 不会打印！
> if (a - 0.3 < 1e-9) printf("约等\n"); // 正确写法
> ```

### 字符型 char

`char` 本质是**一个字节的整数**，存的是字符的 ASCII 编码。

```c
char c = 'A';
printf("%c 的编码是 %d\n", c, c);   // A 的编码是 65
printf("%c\n", 66);                 // B
```

记住三个常用 ASCII 值：`'A'=65`、`'a'=97`、`'0'=48`。于是有这招：

```c
char digit = 7;
putchar(digit + '0');    // 输出字符 '7'
char upper = 'd' - 32;   // 小写转大写 → 'D'
```

---

## 2.3 变量的定义、声明与初始化

```c
int a;              // 定义，未初始化（值是垃圾！）
int b = 10;         // 定义 + 初始化
int c = b, d = c;   // 一行定义多个
```

> **超级重要的坑：未初始化的局部变量，值是随机的内存垃圾。**
> ```c
> int x;
> printf("%d\n", x);   // 每次运行可能都不一样
> ```
> 养成习惯：**定义即初始化**，哪怕写 `int x = 0;`。

而**全局变量**（定义在所有函数外面的）会被自动清零：

```c
#include <stdio.h>
int g;                 // 全局变量，自动初始化为 0
int main(void)
{
    int l;             // 局部变量，垃圾值
    printf("g=%d, l=%d\n", g, l);
    return 0;
}
```

---

## 2.4 const：把变量变成常量

```c
const double PI = 3.1415926;
// PI = 3.0;      ← 编译错误！只读
```

**为什么不用 `#define`？** `#define` 只是文本替换（无类型、无作用域、难调试），而 `const` 变量有类型检查，更安全。现代 C 推荐优先用 const。

另一种老式常量写法：

```c
#define MAX_SIZE 100      // 注意：没有分号！
```

---

## 2.5 sizeof：量一量柜子多大

`sizeof` 是**运算符**（不是函数），用来求类型或变量占的字节数：

```c
#include <stdio.h>
int main(void)
{
    printf("char  : %zu 字节\n", sizeof(char));
    printf("int   : %zu 字节\n", sizeof(int));
    printf("double: %zu 字节\n", sizeof(double));
    int arr[10];
    printf("数组 arr 共 %zu 字节\n", sizeof(arr));        // 40
    printf("每个元素 %zu 字节\n", sizeof(arr[0]));        // 4
    printf("元素个数 %zu 个\n", sizeof(arr)/sizeof(arr[0])); // 10
    return 0;
}
```

> `sizeof` 的格式符是 `%zu`（size_t 类型）。`sizeof(arr)/sizeof(arr[0])` 是**求数组长度的标准写法**，后面数组那讲会反复用。

---

## 2.6 变量的作用域与生命周期

这两个概念新手必混，其实很好分：

- **作用域**：这段代码里，**这个名字能被看见吗**（编译期概念）
- **生命周期**：这个变量**什么时候诞生、什么时候销毁**（运行期概念）

```c
#include <stdio.h>

int g = 100;                 // ① 全局变量：全文件可见，程序启动时创建，结束时销毁

void foo(void)
{
    int x = 1;               // ② 局部变量：只在 foo 内可见，每次调用 foo 时创建、返回时销毁
    printf("foo: x=%d\n", x);
}

int main(void)
{
    int x = 2;               // ③ 和 foo 里的 x 不是同一个！
    printf("main: x=%d\n", x);
    foo();

    {                        // ④ 一个独立代码块
        int x = 3;
        printf("块内: x=%d\n", x);   // 屏蔽外层的 x
    }
    printf("出块后: x=%d\n", x);     // 又是 2
    return 0;
}
```

输出：

```
main: x=2
foo: x=1
块内: x=3
出块后: x=2
```

> **同名变量，内层屏蔽外层**。这是很多诡异 bug 的来源，所以别偷懒起重名。

---

## 2.7 类型转换：隐式与显式

### 隐式转换（编译器自动做）

```c
int a = 10;
double b = a;        // int → double，安全
printf("%f\n", b);   // 10.000000

double c = 3.99;
int d = c;           // double → int，直接砍掉小数（不是四舍五入！）
printf("%d\n", d);   // 3
```

混合运算时遵循"**向更宽的类型提升**"：

```c
int a = 5;
double b = 2.0;
printf("%f\n", a / b);    // 2.500000
printf("%d\n", 5 / 2);    // 2  ← 整数除法！两个 int 相除结果还是 int
```

> **经典大坑**：`int x = 5/2;` 得到 2 而不是 2.5。想要小数，至少一边写成小数：`5.0/2`。

### 显式转换（强制类型转换）

```c
int a = 5, b = 2;
double r = (double)a / b;    // 先把 a 变成 double
printf("%.2f\n", r);         // 2.50
```

写法是 `(目标类型)表达式`。这是一个**运算符**，优先级高于加减。

---

## 2.8 综合示例：摄氏温度转换表

```c
#include <stdio.h>

int main(void)
{
    const double STEP = 10.0;      // 常量：步长
    double celsius;

    printf("摄氏  华氏\n");
    for (celsius = 0; celsius <= 100; celsius += STEP) {
        double fahr = celsius * 9.0 / 5.0 + 32.0;
        printf("%5.1f  %6.1f\n", celsius, fahr);
    }
    return 0;
}
```

这里已经用到了下一讲要讲的 `for` 循环，先感受一下"声明 + 计算 + 格式化输出"的完整流程。

---

## 本讲要点回顾

- 变量 = 有名字的内存空间，类型决定**大小**和**解释方式**
- 整型有 `char/short/int/long/long long`，`unsigned` 扩大非负范围，**溢出不报错**
- 浮点数**不精确**，不要用 `==` 比较
- 局部变量不初始化就是垃圾值，**定义即初始化**
- `const` 优于 `#define`
- `sizeof` 是运算符，`sizeof(arr)/sizeof(arr[0])` 求数组长度
- 作用域看"能不能看见"，生命周期看"活多久"
- `5/2 == 2`，想要小数必须有一边是浮点

---

## 课后练习

1. 写程序求一个 `int` 和 `long long` 各占几字节，并在注释里写出你的机器结果。
2. 定义 `char c = 'M';`，用三种方式输出它：作为字符、作为十进制整数、作为十六进制。
3. 不借助第三个变量，交换两个 int 的值（提示：加减法 or 异或）。
4. 解释为什么 `(int)3.99999` 结果是 3 而不是 4。

---

**下一讲预告**：运算符与输入输出——有了数据，我们终于要开始"运算"了。
