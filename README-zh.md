# etaf-css - PostCSS 的 Emacs Lisp 实现

etaf-css 是 [PostCSS](https://postcss.org/) 的 Emacs Lisp 版本实现。它提供了在 Emacs 中解析、转换和序列化 CSS 的核心功能。

## 功能特性

- ✅ **CSS 解析**: 将 CSS 字符串解析为抽象语法树 (AST)
- ✅ **AST 遍历**: 遍历和检查 AST 中的所有节点
- ✅ **CSS 生成**: 将 AST 序列化回格式化的 CSS 字符串
- ✅ **节点操作**: 创建、修改和操作 CSS AST 节点
- ✅ **格式化工具**: 提供交互式 CSS 格式化命令

## 核心概念

### AST 节点类型

etaf-css 支持以下 CSS AST 节点类型：

1. **Root (根节点)**: 代表整个 CSS 文档
2. **Rule (规则)**: CSS 选择器规则，如 `a { color: red; }`
3. **Declaration (声明)**: CSS 属性声明，如 `color: red`
4. **AtRule (@规则)**: CSS @规则，如 `@media screen { ... }`
5. **Comment (注释)**: CSS 注释，如 `/* comment */`

### 工作流程

```
CSS 字符串  →  词法分析  →  语法分析  →  AST  →  转换  →  序列化  →  CSS 字符串
   输入      (Tokenize)   (Parse)   (树结构)  (可选)  (Stringify)   输出
```

## 安装

将 `etaf-css.el` 文件放入你的 Emacs `load-path` 目录中，然后在配置文件中添加：

```elisp
(require 'etaf-css)
```

## 使用示例

### 基本解析和序列化

```elisp
;; 解析 CSS 字符串
(setq ast (etaf-css-parse "a { color: red; margin: 10px; }"))

;; 将 AST 转换回 CSS
(etaf-css-stringify ast)
;; => "a {
;;       color: red;
;;       margin: 10px;
;;     }"
```

### 创建 AST 节点

```elisp
;; 创建声明
(setq color-decl (etaf-css-create-declaration "color" "red"))
(setq margin-decl (etaf-css-create-declaration "margin" "10px"))

;; 创建规则
(setq rule (etaf-css-create-rule "a" (list color-decl margin-decl)))

;; 创建根节点
(setq root (etaf-css-create-root (list rule)))

;; 生成 CSS
(etaf-css-stringify root)
```

### 遍历和修改 AST

```elisp
;; 解析 CSS
(setq ast (etaf-css-parse "a { color: red; } p { color: blue; }"))

;; 遍历所有声明
(etaf-css-walk-nodes ast
  (lambda (node)
    (when (etaf-css-declaration-p node)
      (message "属性: %s, 值: %s"
               (etaf-css-declaration-prop node)
               (etaf-css-declaration-value node)))))

;; 输出:
;; 属性: color, 值: red
;; 属性: color, 值: blue
```

### 查找特定节点

```elisp
;; 查找所有颜色声明
(setq ast (etaf-css-parse "a { color: red; margin: 10px; } p { color: blue; }"))

(let ((color-values '()))
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (and (etaf-css-declaration-p node)
                 (string= (etaf-css-declaration-prop node) "color"))
        (push (etaf-css-declaration-value node) color-values))))
  (nreverse color-values))
;; => ("red" "blue")
```

### 修改 AST

```elisp
;; 将所有颜色值改为绿色
(setq ast (etaf-css-parse "a { color: red; } p { color: blue; }"))

(etaf-css-walk-nodes ast
  (lambda (node)
    (when (and (etaf-css-declaration-p node)
               (string= (etaf-css-declaration-prop node) "color"))
      (setf (etaf-css-declaration-value node) "green"))))

(etaf-css-stringify ast)
;; => "a {
;;       color: green;
;;     }
;;     p {
;;       color: green;
;;     }"
```

### 处理 @规则

```elisp
;; 解析包含 @media 的 CSS
(setq css "@media screen {
  a { color: red; }
}")

(setq ast (etaf-css-parse css))

;; 遍历找到 @规则
(etaf-css-walk-nodes ast
  (lambda (node)
    (when (etaf-css-at-rule-p node)
      (message "@规则: %s, 参数: %s"
               (etaf-css-at-rule-name node)
               (etaf-css-at-rule-params node)))))
```

### 处理注释

```elisp
;; 创建带注释的 CSS
(setq comment (etaf-css-create-comment "这是一个注释"))
(setq rule (etaf-css-create-rule "a"
             (list (etaf-css-create-declaration "color" "red"))))
(setq root (etaf-css-create-root (list comment rule)))

(etaf-css-stringify root)
;; => "/* 这是一个注释 */
;;     a {
;;       color: red;
;;     }"
```

### 交互式格式化

在 Emacs 中，你可以使用以下交互式命令：

```elisp
;; 格式化选中的 CSS 区域
M-x etaf-css-format-region

;; 格式化整个缓冲区的 CSS
M-x etaf-css-format-buffer
```

## API 参考

### 解析和序列化

#### `(etaf-css-parse css-string)`

解析 CSS 字符串为 AST。

- **参数**: `css-string` - 要解析的 CSS 字符串
- **返回**: `etaf-css-root` 结构体

#### `(etaf-css-stringify node &optional indent-level)`

将 AST 节点序列化为 CSS 字符串。

- **参数**:
  - `node` - 要序列化的 AST 节点
  - `indent-level` - 可选的缩进级别
- **返回**: CSS 字符串

#### `(etaf-css-process css-string)`

便捷函数：解析 CSS 并重新格式化。

- **参数**: `css-string` - 要处理的 CSS 字符串
- **返回**: 格式化后的 CSS 字符串

### 节点创建

#### `(etaf-css-create-root &optional nodes)`

创建根节点。

- **参数**: `nodes` - 可选的子节点列表
- **返回**: `etaf-css-root` 结构体

#### `(etaf-css-create-rule selector &optional nodes)`

创建规则节点。

- **参数**:
  - `selector` - 选择器字符串
  - `nodes` - 可选的子节点列表（声明）
- **返回**: `etaf-css-rule` 结构体

#### `(etaf-css-create-declaration prop value &optional important)`

创建声明节点。

- **参数**:
  - `prop` - 属性名
  - `value` - 属性值
  - `important` - 可选的 !important 标记
- **返回**: `etaf-css-declaration` 结构体

#### `(etaf-css-create-at-rule name &optional params nodes)`

创建 @规则节点。

- **参数**:
  - `name` - @规则名称（不含 @ 符号）
  - `params` - 可选的参数
  - `nodes` - 可选的子节点列表
- **返回**: `etaf-css-at-rule` 结构体

#### `(etaf-css-create-comment text)`

创建注释节点。

- **参数**: `text` - 注释内容
- **返回**: `etaf-css-comment` 结构体

### 节点操作

#### `(etaf-css-node-has-children-p node)`

检查节点是否可以包含子节点。

- **参数**: `node` - 要检查的节点
- **返回**: `t` 或 `nil`

#### `(etaf-css-node-children node)`

获取节点的子节点列表。

- **参数**: `node` - 父节点
- **返回**: 子节点列表

#### `(etaf-css-node-append node child)`

向节点添加子节点。

- **参数**:
  - `node` - 父节点
  - `child` - 要添加的子节点

#### `(etaf-css-walk-nodes node fn)`

递归遍历节点及其所有后代。

- **参数**:
  - `node` - 起始节点
  - `fn` - 对每个节点调用的函数

### 节点类型判断

所有节点类型都有对应的判断函数：

- `(etaf-css-root-p node)` - 是否为根节点
- `(etaf-css-rule-p node)` - 是否为规则节点
- `(etaf-css-declaration-p node)` - 是否为声明节点
- `(etaf-css-at-rule-p node)` - 是否为 @规则节点
- `(etaf-css-comment-p node)` - 是否为注释节点

## 架构说明

### 词法分析 (Tokenizer)

`etaf-css-tokenize` 函数负责将 CSS 字符串分解为 token 流。支持的 token 类型包括：

- `word` - 标识符和数字
- `space` - 空白字符
- `string` - 字符串字面量
- `comment` - 注释
- `open-brace`, `close-brace` - 花括号 `{` `}`
- `colon` - 冒号 `:`
- `semicolon` - 分号 `;`
- `at-keyword` - @关键字
- `open-paren`, `close-paren` - 圆括号 `(` `)`
- `open-bracket`, `close-bracket` - 方括号 `[` `]`

### 语法分析 (Parser)

`etaf-css-parse` 函数将 token 流转换为 AST。它使用递归下降解析器，支持：

- 顶层规则和 @规则
- 嵌套的声明块
- 注释
- 字符串和标识符
- `!important` 标记

### 序列化 (Stringifier)

`etaf-css-stringify` 函数将 AST 转换回格式良好的 CSS 字符串。它会自动处理：

- 适当的缩进
- 空白和换行
- 注释格式
- 选择器和声明的间距

## 实现细节

### 数据结构

所有 AST 节点都使用 Emacs Lisp 的 `cl-defstruct` 定义，提供：

- 类型安全的结构体
- 自动生成的构造函数和访问器
- 继承支持（所有节点都继承自 `etaf-css-node`）

### 节点属性

所有节点都包含以下基础属性：

- `type` - 节点类型（symbol）
- `parent` - 父节点引用
- `source` - 源位置信息
- `raws` - 原始格式信息（用于保留原始格式）

### 性能考虑

- 使用简单的递归遍历，适合中小型 CSS 文件
- Token 列表在内存中构建，对于大型文件可能需要优化
- 字符串操作使用 Emacs 内置函数，性能良好

## 与 PostCSS 的对比

这是一个简化的 PostCSS 核心实现，专注于最重要的功能：

| 特性 | PostCSS | etaf-css |
|------|---------|----------|
| CSS 解析 | ✅ | ✅ |
| AST 操作 | ✅ | ✅ |
| CSS 生成 | ✅ | ✅ |
| 插件系统 | ✅ | ⚠️ 基础支持 |
| Source Maps | ✅ | ❌ |
| 语法扩展 | ✅ | ❌ |
| 错误恢复 | ✅ | ⚠️ 基础支持 |
| SCSS/LESS | ✅ | ❌ |

## 使用场景

etaf-css 适合以下使用场景：

1. **Emacs 中的 CSS 工具**: 构建 CSS 相关的 Emacs 工具和扩展
2. **CSS 格式化**: 自动格式化 CSS 代码
3. **CSS 分析**: 分析和提取 CSS 信息
4. **CSS 转换**: 批量修改 CSS 属性
5. **学习目的**: 了解 CSS 解析器的工作原理

## 示例：实用工具

### 提取所有颜色值

```elisp
(defun etaf-css-extract-colors (css-string)
  "从 CSS 中提取所有颜色值。"
  (let ((ast (etaf-css-parse css-string))
        (colors '()))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (and (etaf-css-declaration-p node)
                   (string-match-p "color\\|background" 
                                   (etaf-css-declaration-prop node)))
          (push (etaf-css-declaration-value node) colors))))
    (delete-dups (nreverse colors))))

;; 使用
(etaf-css-extract-colors "a { color: red; } p { background: blue; color: red; }")
;; => ("red" "blue")
```

### 添加浏览器前缀

```elisp
(defun etaf-css-add-vendor-prefix (css-string prop-name)
  "为指定属性添加浏览器厂商前缀。"
  (let ((ast (etaf-css-parse css-string)))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (and (etaf-css-declaration-p node)
                   (string= (etaf-css-declaration-prop node) prop-name))
          (let* ((parent (etaf-css-node-parent node))
                 (value (etaf-css-declaration-value node))
                 (prefixes '("-webkit-" "-moz-" "-ms-")))
            (when (etaf-css-rule-p parent)
              (dolist (prefix prefixes)
                (let ((new-decl (etaf-css-create-declaration
                                 (concat prefix prop-name)
                                 value)))
                  (etaf-css-node-append parent new-decl))))))))
    (etaf-css-stringify ast)))

;; 使用
(etaf-css-add-vendor-prefix "a { transform: rotate(45deg); }" "transform")
```

### 统计 CSS 规则数量

```elisp
(defun etaf-css-count-rules (css-string)
  "统计 CSS 中的规则数量。"
  (let ((ast (etaf-css-parse css-string))
        (count 0))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (setq count (1+ count)))))
    count))

;; 使用
(etaf-css-count-rules "a { color: red; } p { margin: 0; } div { padding: 10px; }")
;; => 3
```

## 扩展和贡献

欢迎提交问题报告和功能建议！如果你想贡献代码：

1. Fork 这个项目
2. 创建你的特性分支
3. 提交你的更改
4. 推送到分支
5. 创建一个 Pull Request

## 许可证

本项目遵循 MIT 许可证。详见 LICENSE 文件。

## 相关链接

- [PostCSS 官方网站](https://postcss.org/)
- [PostCSS GitHub](https://github.com/postcss/postcss)
- [Emacs Lisp 手册](https://www.gnu.org/software/emacs/manual/elisp.html)

## 作者

etaf-css 是 PostCSS 的 Emacs Lisp 实现版本，灵感来自原始的 PostCSS 项目。

## 更新日志

### v0.1.0 (2024)

- ✅ 初始版本发布
- ✅ 实现基本的 CSS 解析功能
- ✅ 实现 AST 节点创建和操作
- ✅ 实现 CSS 序列化功能
- ✅ 添加交互式格式化命令
- ✅ 完整的中文文档
