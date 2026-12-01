# 第 4 讲　流程控制：让程序学会判断与重复

> 本讲目标：掌握 if / switch / while / for / break / continue 的全部写法与典型套路，能独立写出 100 行以内的逻辑程序。

---

## 4.1 程序执行的三种基本结构

1966 年计算机科学家证明：**任何程序**都可以只用三种结构表达：

1. **顺序**：一行行往下执行（前几讲都是这个）
2. **选择**：判断条件，走不同分支（if / switch）
3. **循环**：重复执行某段代码（for / while / do-while）

这叫**结构化程序设计**。C 的流程控制语句就是这三种结构的实现。

---

## 4.2 什么是"真"和"假"

C 语言在 C99 之前**没有 bool 类型**（C99 加了 `<stdbool.h>`）。规则极其简单：

- **0 → 假**
- **非 0 → 真**（包括负数、包括 3.14）

```c
if (5)        printf("真的\n");    // 会打印
if (-1)       printf("也是真的\n");
if (0)        printf("不会打印\n");
if (3.14)     printf("浮点也行\n");
```

使用布尔类型（推荐）：

```c
#include <stdbool.h>
bool flag = true;      // 或 false
```

---

## 4.3 if 语句的三种形态

### 形态一：单分支

```c
if (score >= 60) {
    printf("及格\n");
}
```

### 形态二：双分支

```c
if (score >= 60) {
    printf("及格\n");
} else {
    printf("不及格\n");
}
```

### 形态三：多分支

```c
if (score >= 90)      printf("A\n");
else if (score >= 80) printf("B\n");
else if (score >= 70) printf("C\n");
else if (score >= 60) printf("D\n");
else                  printf("F\n");
```

注意这里是**从上往下**匹配，一旦命中就结束。所以顺序写反了会出 bug：

```c
if (score >= 60) printf("及格");      // 95 分也会命中这里！
else if (score >= 90) printf("优秀");  // 永远走不到
```

### 悬垂 else 问题（经典陷阱）

```c
if (a > 0)
    if (b > 0)
        printf("1\n");
else
    printf("2\n");   // 这个 else 属于哪个 if？
```

**答案：属于最近的那个 `if (b > 0)`**。这叫"就近匹配"。即使你缩进成上面的样子，编译器也这么理解。

> **铁律：永远给 if/else 加大括号**，哪怕只有一行。
> ```c
> if (a > 0) {
>     if (b > 0) { printf("1\n"); }
> } else {
>     printf("2\n");
> }
> ```

---

## 4.4 switch：多路分支的整洁写法

当判断的是**同一个变量的多个取值**时，switch 比一长串 if-else 清晰得多。

```c
#include <stdio.h>
int main(void)
{
    int day;
    printf("输入 1-7：");
    scanf("%d", &day);

    switch (day) {
        case 1: printf("星期一\n"); break;
        case 2: printf("星期二\n"); break;
        case 3: printf("星期三\n"); break;
        case 4: printf("星期四\n"); break;
        case 5: printf("星期五\n"); break;
        case 6: printf("星期六\n"); break;
        case 7: printf("星期日\n"); break;
        default: printf("输入错误！\n"); break;
    }
    return 0;
}
```

### break 为什么必须的？—— 穿透（fall-through）

**如果漏写 break，程序会继续往下执行下一个 case**，这叫穿透。它有时候是有意利用的特性：

```c
switch (month) {
    case 1: case 3: case 5: case 7: case 8: case 10: case 12:
        days = 31; break;
    case 4: case 6: case 9: case 11:
        days = 30; break;
    case 2:
        days = 28; break;
    default:
        days = 0;
}
```

多个 case 共用一段代码，非常优雅。但**绝大多数时候漏写 break 是 bug**，建议打开编译警告 `-Wimplicit-fallthrough`。

### switch 的硬性限制

```c
switch (x) {           // x 必须是整型（int/char/enum），不能是 float、double、字符串
    case 1.5: ...      // ❌ 编译错误：case 必须是整型常量表达式
    case a > 3: ...    // ❌ 错误：不能写范围或条件
}
```

---

## 4.5 while 循环：先判断后执行

```c
// 打印 1 到 10
int i = 1;              // ① 初始化
while (i <= 10) {       // ② 条件判断
    printf("%d ", i);
    i++;                // ③ 状态更新
}
```

循环三要素：**初始化、条件、更新**。少了任何一个，不是死循环就是错误结果。

**经典例子：求 1+2+...+100**

```c
int sum = 0, i = 1;
while (i <= 100) {
    sum += i;
    i++;
}
printf("总和 = %d\n", sum);   // 5050
```

**经典例子：判断素数**

```c
#include <stdio.h>
int main(void)
{
    int n, i = 2;
    scanf("%d", &n);
    while (i * i <= n) {        // 只需要试到 √n
        if (n % i == 0) break;  // 能整除 → 不是素数
        i++;
    }
    if (n > 1 && i * i > n)
        printf("%d 是素数\n", n);
    else
        printf("%d 不是素数\n", n);
    return 0;
}
```

---

## 4.6 do-while：先执行一次再判断

```c
int n;
do {
    printf("请输入一个正数：");
    scanf("%d", &n);
} while (n <= 0);
```

和 while 的唯一区别：**循环体至少执行一次**。适合"菜单/重试"这类场景。

> **语法坑**：`do { } while (条件);` —— 末尾的分号**不能省**，这是 do-while 独有的。

---

## 4.7 for 循环：C 里最常用的循环

```c
for (初始化; 条件; 更新) {
    循环体
}
```

把上一节的 while 改写成 for：

```c
for (int i = 1; i <= 10; i++) {
    printf("%d ", i);
}
```

执行顺序（请记住这个流程）：

```
初始化(只做一次) → 判断条件 → 真→执行循环体 → 执行更新 → 回到判断
                          → 假→退出循环
```

### for 的各种变形（合法但要有分寸）

```c
for (;;)          // 无限循环，等价于 while(1)
for (; i < 10; )  // 省略初始化和更新，等价于 while(i<10)
for (int i = 0, j = 10; i < j; i++, j--)   // 多个变量
```

### 九九乘法表（for 嵌套的经典）

```c
#include <stdio.h>
int main(void)
{
    for (int i = 1; i <= 9; i++) {
        for (int j = 1; j <= i; j++) {
            printf("%d×%d=%-2d ", j, i, i * j);
        }
        putchar('\n');     // 每行结束换行
    }
    return 0;
}
```

外层循环控制行，内层循环控制列。**任何二维图形打印都是这个套路。**

---

## 4.8 break / continue / goto

### break：跳出**当前这一层**循环或 switch

```c
for (int i = 0; i < 100; i++) {
    if (i == 5) break;      // i 到 5 就彻底结束循环
    printf("%d ", i);       // 输出 0 1 2 3 4
}
```

### continue：跳过本次，进入下一轮

```c
for (int i = 1; i <= 10; i++) {
    if (i % 2 == 0) continue;   // 跳过偶数
    printf("%d ", i);           // 1 3 5 7 9
}
```

### goto：跳转到标签（慎用但要知道）

```c
for (int i = 0; i < 10; i++) {
    for (int j = 0; j < 10; j++) {
        if (i * j == 12) goto found;   // 一次跳出两层循环
    }
}
found:
printf("找到了\n");
```

> goto 在内核代码里用来统一做错误清理（`goto cleanup;`）是公认的好用法，其他场合别用。

---

## 4.9 死循环的正确写法

```c
while (1) {
    // 做点事
    if (条件满足) break;
}
```

这是**嵌入式和服务器程序的主力结构**（主循环）。Ctrl+C 可以强制终止。

> 如果不小心写出了死循环，终端里按 **Ctrl + C** 就能杀掉程序。

---

## 4.10 综合示例：简易计算器 & 猜数字

### 例 1：带菜单的计算器

```c
#include <stdio.h>

int main(void)
{
    double a, b;
    char op;

    printf("输入算式（如 3 + 4）：");
    scanf("%lf %c %lf", &a, &op, &b);

    switch (op) {
        case '+': printf("= %.2f\n", a + b); break;
        case '-': printf("= %.2f\n", a - b); break;
        case '*': printf("= %.2f\n", a * b); break;
        case '/':
            if (b == 0) printf("错误：除数不能为 0\n");
            else printf("= %.2f\n", a / b);
            break;
        default: printf("不支持的运算符：%c\n", op);
    }
    return 0;
}
```

### 例 2：猜数字游戏

```c
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

int main(void)
{
    srand((unsigned)time(NULL));        // 用当前时间播种随机数
    int answer = rand() % 100 + 1;      // 1 ~ 100
    int guess = 0, count = 0;

    printf("我想了一个 1-100 的数，猜猜看：\n");
    while (guess != answer) {
        printf("第 %d 次猜测：", ++count);
        scanf("%d", &guess);
        if (guess > answer)      printf("太大了！\n");
        else if (guess < answer) printf("太小了！\n");
        else                     printf("恭喜！你用了 %d 次猜中，答案是 %d\n", count, answer);
    }
    return 0;
}
```

这个小程序用到了：`srand/rand` 随机数、while 循环、if-else 多分支、自增运算符——是本讲的综合检阅。

---

## 本讲要点回顾

- C 里 **0 为假，非 0 为真**
- if/else 一律加大括号，避免悬垂 else
- switch 只能用于整型，`break` 漏写会穿透
- 循环三要素：初始化、条件、更新
- `do-while` 末尾必须加分号，至少执行一次
- `break` 跳出本层循环，`continue` 跳过本轮
- 死循环用 `while(1)`，Ctrl+C 终止

---

## 课后练习

1. 输出 100 以内所有能被 3 整除但不能被 5 整除的数。
2. 输入一个年份，判断是否为闰年（能被 4 整除且不能被 100 整除，或能被 400 整除）。
3. 打印斐波那契数列前 20 项。
4. 输入一个正整数，输出它的各位数字之和（12345 → 15）。
5. 用循环打印菱形（高度由用户输入）。

---

**下一讲预告**：数组与字符串——我们终于可以一次性处理成批的数据了。
