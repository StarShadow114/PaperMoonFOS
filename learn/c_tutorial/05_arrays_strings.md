# 第 5 讲　数组与字符串：成批数据的第一次尝试

> 本讲目标：理解数组在内存中的真实排布，掌握一维/二维数组与 C 风格字符串的全部常用操作，并认识"越界"这个 C 语言最大的魔鬼。

---

## 5.1 为什么需要数组

如果要存 100 个学生的成绩，难道要写 100 个变量 `score1, score2, ... score100`？显然不行。

**数组 = 一整块连续内存中，存放的若干个相同类型的元素。**

```c
int scores[100];      // 100 个 int，连续排列
```

两个关键词请画重点：**连续**、**同类型**。这两个特性决定了数组一切的优点和缺点。

---

## 5.2 一维数组的定义与使用

```c
int a[5] = {10, 20, 30, 40, 50};
```

内存里长这样（假设 int 为 4 字节，起始地址 0x100）：

```
地址:   0x100  0x104  0x108  0x10C  0x110
值:     [ 10 ][ 20 ][ 30 ][ 40 ][ 50 ]
下标:     0     1     2     3     4
```

**三条铁律**：

1. **下标从 0 开始**（不是 1！）→ 5 个元素的合法下标是 0~4
2. **数组长度必须是常量**（C99 之前；C99 支持变长数组 VLA）
3. **数组名 `a` 就是首元素地址**，即 `a == &a[0]`

### 各种初始化方式

```c
int a[5] = {1, 2, 3, 4, 5};   // 全部赋值
int b[5] = {1, 2};            // 其余自动补 0 → {1,2,0,0,0}
int c[5] = {0};               // 全部为 0（这是清零的标准写法）
int d[]  = {1, 2, 3};         // 长度由编译器推断为 3
```

### 访问与遍历

```c
#include <stdio.h>
int main(void)
{
    int a[] = {3, 1, 4, 1, 5};
    int n = sizeof(a) / sizeof(a[0]);      // 元素个数 = 5

    for (int i = 0; i < n; i++) {
        printf("a[%d] = %d\n", i, a[i]);
    }
    return 0;
}
```

> **注意**：这个 `sizeof` 技巧**只在数组定义所在的作用域有效**。一旦数组作为函数参数传进去，它就退化成指针，`sizeof` 得到的是指针大小——这是第 6、7 讲的核心坑，先埋个伏笔。

---

## 5.3 越界：C 语言最危险的自由

```c
int a[5] = {0};
a[10] = 99;        // 编译通过！运行可能崩溃，也可能"正常"但污染了别的变量
```

C **不做任何下标检查**。越界写入会踩到别的变量的内存，产生的 bug 极难定位——可能程序在几十行之后才莫名其妙崩溃。

```c
#include <stdio.h>
int main(void)
{
    int a[3] = {0};
    int flag = 100;
    a[3] = 999;                 // 越界一格，恰好踩到 flag
    printf("flag = %d\n", flag);  // 可能输出 999！
    return 0;
}
```

用 `-fsanitize=address` 编译（AddressSanitizer）能抓到这类错误，这是现代 C 开发的必备手段：

```bash
gcc -fsanitize=address -g demo.c && ./a.out
# 会直接报出 heap-buffer-overflow 和具体行号
```

---

## 5.4 数组的经典算法

### 求最大值、最小值、平均值

```c
#include <stdio.h>
int main(void)
{
    int a[] = {72, 88, 95, 60, 100};
    int n = sizeof(a) / sizeof(a[0]);
    int max = a[0], min = a[0], sum = 0;

    for (int i = 0; i < n; i++) {
        if (a[i] > max) max = a[i];
        if (a[i] < min) min = a[i];
        sum += a[i];
    }
    printf("最大 %d，最小 %d，平均 %.2f\n", max, min, (double)sum / n);
    return 0;
}
```

技巧：**max/min 先初始化为 `a[0]`**，而不是 0，否则全负数时会出错。

### 冒泡排序（必学必会）

思想：相邻两个比较，大的往后换，一轮下来最大的就"冒"到了最后。

```c
#include <stdio.h>
int main(void)
{
    int a[] = {5, 2, 9, 1, 5, 6};
    int n = sizeof(a) / sizeof(a[0]);

    for (int i = 0; i < n - 1; i++) {              // 走 n-1 轮
        for (int j = 0; j < n - 1 - i; j++) {      // 每轮不用管已排好的尾部
            if (a[j] > a[j + 1]) {
                int t = a[j]; a[j] = a[j + 1]; a[j + 1] = t;   // 交换
            }
        }
    }
    for (int i = 0; i < n; i++) printf("%d ", a[i]);
    return 0;
}
```

### 二分查找（数组必须已排序）

```c
int binary_search(int a[], int n, int target)
{
    int left = 0, right = n - 1;
    while (left <= right) {
        int mid = left + (right - left) / 2;   // 防溢出写法，等价于 (left+right)/2
        if (a[mid] == target) return mid;
        if (a[mid] < target)  left = mid + 1;
        else                  right = mid - 1;
    }
    return -1;    // 没找到
}
```

时间复杂度 O(log n)，在 10 亿个数里找只要 30 次比较。

---

## 5.5 二维数组：数组的数组

```c
int m[3][4] = {
    {1,  2,  3,  4},
    {5,  6,  7,  8},
    {9, 10, 11, 12}
};
```

内存里其实是**一条直线**排下来的（行优先存储）：

```
1 2 3 4 5 6 7 8 9 10 11 12
```

访问 `m[i][j]` 的地址计算公式：`基地址 + (i * 列数 + j) * sizeof(int)`。这就是为什么**函数传二维数组时必须写明列数**。

### 遍历二维数组

```c
for (int i = 0; i < 3; i++) {
    for (int j = 0; j < 4; j++) {
        printf("%2d ", m[i][j]);
    }
    putchar('\n');
}
```

### 实战：矩阵转置

```c
int src[3][4] = {...};
int dst[4][3];
for (int i = 0; i < 3; i++)
    for (int j = 0; j < 4; j++)
        dst[j][i] = src[i][j];
```

---

## 5.6 字符数组与字符串：C 的特色地狱

### C 没有字符串类型

C 里的"字符串"就是**以 `\0` 结尾的字符数组**。

```c
char s1[] = {'h', 'e', 'l', 'l', 'o', '\0'};   // 手动加结束符
char s2[] = "hello";                            // 自动加 '\0'，长度 6
```

`"hello"` 在内存里是：

```
| h | e | l | l | o | \0 |
```

那个 `\0`（ASCII 0）是**哨兵**，所有字符串函数都靠它知道"到这儿就停了"。

> **经典坑**：忘了留 `\0` 的位置。
> ```c
> char s[5] = "hello";    // ❌ 需要 6 字节，只给了 5 个，没有 \0
> printf("%s\n", s);      // 会一直打印内存直到碰巧遇到 0
> ```

### 字符串输入输出

```c
char name[20];
printf("你的名字：");
scanf("%19s", name);        // 限制长度防溢出，且遇空格就停
printf("你好，%s\n", name);
```

读带空格的整行，用 `fgets`：

```c
char line[100];
fgets(line, sizeof(line), stdin);   // 会把换行符 \n 也读进来
line[strcspn(line, "\n")] = '\0';    // 去掉末尾换行
```

---

## 5.7 常用字符串函数（`<string.h>`）

```c
#include <string.h>
```

| 函数 | 作用 | 示例 |
|---|---|---|
| `strlen(s)` | 长度（不含 `\0`） | `strlen("hi")` → 2 |
| `strcpy(d, s)` | 拷贝 | 把 s 复制到 d |
| `strncpy(d,s,n)` | 限长拷贝 | 更安全 |
| `strcat(d, s)` | 拼接 | `"ab"+"cd"` → `"abcd"` |
| `strcmp(a, b)` | 比较 | 相等返回 **0** |
| `strstr(s, sub)` | 找子串 | 返回指针或 NULL |
| `strchr(s, c)` | 找字符 | — |

### 手动实现三个（面试常考）

```c
/* 求长度 */
size_t my_strlen(const char *s)
{
    size_t n = 0;
    while (s[n] != '\0') n++;
    return n;
}

/* 拷贝 */
char *my_strcpy(char *dest, const char *src)
{
    char *p = dest;
    while ((*p++ = *src++) != '\0') ;   // 连赋值带判断，C 的经典写法
    return dest;
}

/* 比较：返回 0 表示相等 */
int my_strcmp(const char *a, const char *b)
{
    while (*a && *a == *b) { a++; b++; }
    return *(unsigned char *)a - *(unsigned char *)b;
}
```

> **注意**：`strcmp` 返回 0 表示相等！写 `if (strcmp(a,b))` 意思是"不相等"，这个反直觉设计坑了无数人。

### 字符串比较的错误示范

```c
char a[] = "abc", b[] = "abc";
if (a == b)  ...      // ❌ 比较的是两个数组的地址，永远假
if (strcmp(a,b)==0) ...  // ✅ 正确
```

---

## 5.8 综合示例：统计一段英文的单词数与字符频率

```c
#include <stdio.h>
#include <ctype.h>

int main(void)
{
    char line[256];
    int freq[26] = {0};       // 26 个字母的计数器，全清零
    int words = 0, in_word = 0;

    fgets(line, sizeof(line), stdin);

    for (int i = 0; line[i] != '\0'; i++) {
        char c = line[i];
        if (isalpha(c)) {
            freq[tolower(c) - 'a']++;     // 妙用：字母 → 0~25 的下标
            if (!in_word) { words++; in_word = 1; }
        } else {
            in_word = 0;
        }
    }

    printf("单词数：%d\n", words);
    for (int i = 0; i < 26; i++) {
        if (freq[i]) printf("%c: %d 次\n", 'a' + i, freq[i]);
    }
    return 0;
}
```

`tolower(c) - 'a'` 这个技巧非常重要：**用字符本身当下标**，是很多算法题的关键一步。

---

## 本讲要点回顾

- 数组：**连续内存 + 同类型**，下标从 0 开始
- `sizeof(a)/sizeof(a[0])` 求元素个数（仅限定义作用域内）
- C **不检查越界**，用 AddressSanitizer 抓
- 二维数组行优先存储，传参必须写列数
- C 字符串 = 字符数组 + `\0` 结尾
- `strcmp` 相等返回 **0**
- 字符串不能用 `==` 比较，数组名是地址

---

## 课后练习

1. 输入 10 个整数，用选择排序排序输出。
2. 实现一个函数 `void reverse(char s[])`，原地反转字符串。
3. 输入一个 3×3 矩阵，求主对角线元素之和与最大值。
4. 写程序统计一句话中元音字母 a/e/i/o/u 各出现几次。
5. 手写 `strcat`（提示：先找到 dest 的 `\0`，再从那里开始拷）。

---

**下一讲预告**：函数——把代码拆成可复用的积木，同时揭开"值传递"这个理解指针前的最后一道门。
