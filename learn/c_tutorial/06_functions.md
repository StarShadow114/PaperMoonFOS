# 第 6 讲　函数：代码的积木，以及"值传递"这堵墙

> 本讲目标：学会定义和调用函数，彻底理解**值传递**的含义，搞清声明与定义的区别、递归的原理，以及 `main(int argc, char *argv[])` 到底怎么回事。

---

## 6.1 为什么要有函数

假设你的程序里三次用到"求两点距离"，复制粘贴三段一样的代码会怎样？

- 改一处逻辑，另外两处忘了改 → bug
- 代码越来越长，没人看得懂
- 无法复用，别人也没法用你的成果

**函数 = 给一段功能起个名字，之后可以随时按名字调用它。**

它带来三个好处：
1. **复用**：写一次，用无数次
2. **封装**：调用者不用知道内部怎么实现
3. **可分治**：大程序拆成小模块，多人协作

---

## 6.2 函数的定义与调用

```c
/* 定义 */
int add(int a, int b)      // ← 函数头：返回类型 函数名(参数列表)
{                          // ← 函数体
    return a + b;
}

/* 调用 */
#include <stdio.h>
int main(void)
{
    int r = add(3, 5);     // 把 3、5 传进去，拿回 8
    printf("%d\n", r);
    return 0;
}
```

**术语辨析（考试常考）**：

```c
int add(int a, int b)   ← a、b 是【形参】(形式参数)，是占位符
add(3, 5)               ← 3、5 是【实参】(实际参数)，是真实的值
```

### 函数原型的必要性

C 语言**从上往下**读代码。如果你把 add 写在 main 后面，又没提前声明：

```c
int main(void) { add(3,5); }        // 编译器：add 是什么？没见过！
int add(int a, int b) { return a+b; }
```

老编译器会给警告（隐式声明），新标准（C99 起）**直接报错**。解决方法是写**函数原型（声明）**：

```c
int add(int a, int b);      // ← 声明：只说"有这么个函数"，以分号结尾

int main(void) {
    printf("%d\n", add(3,5));
}
int add(int a, int b) {     // ← 定义：真正实现它
    return a + b;
}
```

> **工程惯例**：把所有函数声明放进 `.h` 头文件，实现放进 `.c` 文件。这就是 `.h/.c` 分离的根本原因。

### void 的两种用法

```c
void print_hello(void)     // 无返回值、无参数
{
    printf("Hello\n");
    // return;  ← 可省略
}
```

- `void` 作返回类型：不返回任何值
- `void` 作参数列表：明确表示"不接收参数"

> 注意：`void f()` 在 C 里表示"参数未知"，`void f(void)` 才是"无参数"。写 `f(void)` 更严谨。

---

## 6.3 【核心】值传递：C 函数最容易被误解的地方

先看这段程序，猜猜输出什么：

```c
#include <stdio.h>
void swap(int a, int b)      // 作者本意：交换 a 和 b
{
    int t = a; a = b; b = t;
    printf("swap 内：a=%d b=%d\n", a, b);
}
int main(void)
{
    int x = 3, y = 5;
    swap(x, y);
    printf("main 中：x=%d y=%d\n", x, y);
    return 0;
}
```

输出：

```
swap 内：a=3 b=5     ← 咦？根本没换过来？
main 中：x=3 y=5
```

**原因：C 语言是纯值传递（pass by value）。**

调用 `swap(x, y)` 时，发生的是：

```
main 的柜子         swap 的新柜子
 x = 3   ──复制──→   a = 3
 y = 5   ──复制──→   b = 5
```

swap 里交换的只是**副本**，main 里的原件纹丝不动。swap 函数一结束，a、b 这两个副本就被销毁了。

**这个例子就是整本 C 教程最重要的一块路标**——想让函数修改外部变量，就必须把**地址**传进去，也就是下一讲要讲的指针：

```c
void swap(int *a, int *b) {      // 接收地址
    int t = *a; *a = *b; *b = t;  // 通过地址改原件
}
int main(void) {
    int x = 3, y = 5;
    swap(&x, &y);                 // 传地址
    printf("x=%d y=%d\n", x, y);  // x=5 y=3 ✅
}
```

先记住这个"做不到"的痛，下一讲指针就顺理成章了。

---

## 6.4 数组作为函数参数

有意思的事情来了：

```c
#include <stdio.h>
void modify(int a[])          // 或写成 int *a
{
    a[0] = 999;               // 在函数里改数组
}
int main(void)
{
    int arr[] = {1, 2, 3};
    modify(arr);
    printf("%d\n", arr[0]);   // 999 ← 真的被改了！
    return 0;
}
```

为什么这里又能改了？因为**数组名会"退化"为指针**。传数组时，传的其实是**首元素地址**，函数拿到的是同一块内存，所以修改生效。

这就解释了两个此前埋下的坑：

**坑 1：函数里 `sizeof` 数不出数组长度**

```c
void f(int a[]) {
    printf("%zu\n", sizeof(a));   // 8（64位下指针大小），不是数组大小！
}
```

**坑 2：数组参数必须额外传长度**

```c
int average(int a[], int n)      // 正确写法：数组 + 长度
{
    int sum = 0;
    for (int i = 0; i < n; i++) sum += a[i];
    return sum / n;
}
```

这是 C 标准库的通用风格，比如 `printf` 旁边的 `fgets(buf, sizeof(buf), stdin)` 也是同理。

---

## 6.5 作用域、生命周期与 static

上一讲提过，这里在函数语境下彻底讲清。

### static 局部变量：函数有"记忆"

```c
#include <stdio.h>
void counter(void)
{
    static int count = 0;    // static：只初始化一次，存活到程序结束
    count++;
    printf("被调用了 %d 次\n", count);
}
int main(void)
{
    counter();   // 1
    counter();   // 2
    counter();   // 3
    return 0;
}
```

如果去掉 `static`，每次调用都会重新创建 count，输出永远是 1。

`static` 的三个含义（语境不同，效果不同）：

| 用法 | 效果 |
|---|---|
| 函数内局部变量前 | 生命周期延长到整个程序，值被保留 |
| 全局变量前 | 限制为**本文件私有**，其他文件用不了 |
| 函数前 | 限制为**本文件私有** |

### extern：跨文件共享

```c
// a.c
int g_count = 0;                 // 定义

// b.c
extern int g_count;              // 声明：这个变量在别的文件里
void f(void) { g_count++; }
```

---

## 6.6 递归：自己调用自己

递归是"大问题化成同类的更小问题"，两个要素缺一不可：

1. **递归出口**（base case）：什么时候停止
2. **递归体**：把问题缩小一层

### 阶乘

```c
long long fact(int n)
{
    if (n <= 1) return 1;          // ← 出口
    return n * fact(n - 1);        // ← 递推
}
```

`fact(5)` 的展开过程：

```
fact(5) = 5 * fact(4)
        = 5 * 4 * fact(3)
        = 5 * 4 * 3 * fact(2)
        = 5 * 4 * 3 * 2 * fact(1)
        = 5 * 4 * 3 * 2 * 1 = 120
```

### 汉诺塔（递归的教科书案例）

```c
void hanoi(int n, char from, char aux, char to)
{
    if (n == 1) {
        printf("%c → %c\n", from, to);
        return;
    }
    hanoi(n - 1, from, to, aux);          // 把 n-1 个挪到辅助柱
    printf("%c → %c\n", from, to);        // 最大的挪过去
    hanoi(n - 1, aux, from, to);          // 再把 n-1 个挪过来
}
```

### 递归的风险

每次调用都会在**栈**上开一块新空间。递归太深 → **栈溢出（stack overflow）** 直接崩溃。所以能写成循环时优先用循环，递归的深度要有上限意识。

---

## 6.7 命令行参数：main 的完整形态

```c
int main(int argc, char *argv[])
```

- `argc`（argument count）：参数个数，**程序名本身算第 1 个**
- `argv`（argument vector）：字符串数组，存每个参数

```c
#include <stdio.h>
int main(int argc, char *argv[])
{
    printf("共 %d 个参数：\n", argc);
    for (int i = 0; i < argc; i++) {
        printf("argv[%d] = %s\n", i, argv[i]);
    }
    return 0;
}
```

```bash
$ ./demo hello 123
共 3 个参数：
argv[0] = ./demo
argv[1] = hello
argv[2] = 123
```

**实战小工具：命令行加法器**

```c
#include <stdlib.h>
int main(int argc, char *argv[])
{
    if (argc != 3) {
        printf("用法：%s <数字1> <数字2>\n", argv[0]);
        return 1;
    }
    double a = atof(argv[1]);      // 字符串 → 浮点数
    double b = atof(argv[2]);
    printf("%.2f\n", a + b);
    return 0;
}
```

常用转换函数：`atoi`（转 int）、`atof`（转 double）、`atol`（转 long），都在 `<stdlib.h>`。

---

## 6.8 函数指针：C 的高级武器

函数在内存里也有地址，所以可以用指针指向它：

```c
#include <stdio.h>
int add(int a, int b) { return a + b; }
int sub(int a, int b) { return a - b; }

int main(void)
{
    int (*op)(int, int);      // 定义一个函数指针：指向"接收两个 int 返回 int"的函数
    op = add;
    printf("%d\n", op(3, 4)); // 7
    op = sub;
    printf("%d\n", op(3, 4)); // -1
    return 0;
}
```

**用法示例：把函数当参数传（回调的雏形）**

```c
int calc(int a, int b, int (*op)(int,int))
{
    return op(a, b);
}
```

标准库里的 `qsort` 就是靠函数指针实现"自定义比较规则"的：

```c
#include <stdlib.h>
int cmp(const void *a, const void *b)      // qsort 要求的比较函数签名
{
    return *(int *)a - *(int *)b;          // 升序
}
int main(void)
{
    int a[] = {3, 1, 4, 1, 5};
    qsort(a, 5, sizeof(int), cmp);
}
```

---

## 本讲要点回顾

- 形参 = 占位符；实参 = 真实值
- 声明（原型）以分号结尾，定义有大括号；先声明后调用
- **C 永远是值传递**，swap 换不动就是最直接的证据 → 需要指针
- 数组传参会退化为指针，必须额外传长度
- `static` 局部变量有记忆；`static` 全局/函数限本文件
- 递归 = 出口 + 递推，太深会栈溢出
- `argc/argv` 处理命令行参数，argv[0] 是程序名
- 函数指针让 C 也能写回调

---

## 课后练习

1. 写函数 `int is_prime(int n)` 判断素数，并在 main 里打印 1~100 的所有素数。
2. 写函数 `int gcd(int a, int b)` 用辗转相除求最大公约数（递归版 + 循环版各一份）。
3. 写函数求数组最大值，通过返回值返回；再写一个通过指针参数返回最大值和最小值。
4. 用递归实现斐波那契，然后观察 n=45 时有多慢，思考为什么。
5. 写一个命令行程序，接收文件名作为参数并打印它。

---

**下一讲预告**：指针——C 语言的心脏。学完它，前面所有"做不到"的事都会变成"原来如此"。
