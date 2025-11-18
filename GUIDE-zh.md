# etaf-css 使用指南

本文档详细介绍 etaf-css 的使用方法、最佳实践和高级技巧。

## 目录

1. [快速开始](#快速开始)
2. [核心概念](#核心概念)
3. [基本用法](#基本用法)
4. [高级用法](#高级用法)
5. [实用工具](#实用工具)
6. [最佳实践](#最佳实践)
7. [常见问题](#常见问题)

## 快速开始

### 安装

1. 下载 `etaf-css.el` 文件
2. 将其放入 Emacs 的 `load-path` 目录
3. 在 Emacs 配置文件中添加：

```elisp
(require 'etaf-css)
```

### 第一个例子

```elisp
;; 解析 CSS
(setq my-css "a { color: red; }")
(setq ast (etaf-css-parse my-css))

;; 生成格式化的 CSS
(etaf-css-stringify ast)
;; => "a {
;;       color: red;
;;     }"
```

## 核心概念

### AST（抽象语法树）

etaf-css 将 CSS 转换为树形结构，称为抽象语法树（AST）。每个 CSS 元素都表示为一个节点。

```
CSS:                  AST:
a {                   Root
  color: red;         └── Rule (selector: "a")
  margin: 10px;           ├── Declaration (prop: "color", value: "red")
}                         └── Declaration (prop: "margin", value: "10px")
```

### 节点类型

| 节点类型 | 说明 | 示例 |
|---------|------|------|
| Root | 根节点，包含所有顶层元素 | 整个 CSS 文档 |
| Rule | CSS 规则 | `a { ... }` |
| Declaration | CSS 声明 | `color: red` |
| AtRule | @规则 | `@media screen { ... }` |
| Comment | 注释 | `/* comment */` |

### 工作流程

```
[CSS 字符串] → [Tokenize] → [Parse] → [AST] → [Transform] → [Stringify] → [CSS 字符串]
```

## 基本用法

### 解析 CSS

#### 简单解析

```elisp
(setq css "a { color: red; }")
(setq ast (etaf-css-parse css))
```

#### 解析复杂 CSS

```elisp
(setq css "
  /* 导航栏样式 */
  .navbar {
    background: #333;
    padding: 10px;
  }
  
  .navbar a {
    color: white;
    text-decoration: none;
  }
  
  @media screen and (max-width: 600px) {
    .navbar {
      padding: 5px;
    }
  }
")

(setq ast (etaf-css-parse css))
```

### 序列化 AST

#### 基本序列化

```elisp
(etaf-css-stringify ast)
```

#### 自定义缩进

虽然当前版本使用固定的 2 空格缩进，但你可以通过修改序列化逻辑来自定义。

### 创建 AST 节点

#### 手动构建样式

```elisp
;; 创建声明
(setq bg-decl (etaf-css-create-declaration "background" "blue"))
(setq padding-decl (etaf-css-create-declaration "padding" "20px"))

;; 创建规则
(setq button-rule (etaf-css-create-rule ".button" 
                                          (list bg-decl padding-decl)))

;; 创建根节点并生成 CSS
(setq root (etaf-css-create-root (list button-rule)))
(etaf-css-stringify root)
;; => ".button {
;;       background: blue;
;;       padding: 20px;
;;     }"
```

#### 创建带注释的样式

```elisp
(setq comment (etaf-css-create-comment "按钮样式"))
(setq rule (etaf-css-create-rule ".btn" 
                                   (list (etaf-css-create-declaration "color" "white"))))
(setq root (etaf-css-create-root (list comment rule)))

(etaf-css-stringify root)
;; => "/* 按钮样式 */
;;     .btn {
;;       color: white;
;;     }"
```

### 遍历 AST

#### 遍历所有节点

```elisp
(etaf-css-walk-nodes ast
  (lambda (node)
    (message "节点类型: %s" (etaf-css-node-type node))))
```

#### 查找特定类型的节点

```elisp
;; 查找所有规则
(let ((rules '()))
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (etaf-css-rule-p node)
        (push node rules))))
  (nreverse rules))

;; 查找所有声明
(let ((declarations '()))
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (etaf-css-declaration-p node)
        (push node declarations))))
  (nreverse declarations))
```

## 高级用法

### 条件过滤

#### 查找特定属性

```elisp
(defun find-property-values (ast property-name)
  "查找指定属性的所有值。"
  (let ((values '()))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (and (etaf-css-declaration-p node)
                   (string= (etaf-css-declaration-prop node) property-name))
          (push (etaf-css-declaration-value node) values))))
    (nreverse values)))

;; 使用
(find-property-values ast "color")
;; => ("red" "blue" "green")
```

#### 查找特定选择器的规则

```elisp
(defun find-rules-by-selector (ast selector-pattern)
  "查找匹配特定模式的选择器规则。"
  (let ((matching-rules '()))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (and (etaf-css-rule-p node)
                   (string-match-p selector-pattern 
                                   (etaf-css-rule-selector node)))
          (push node matching-rules))))
    (nreverse matching-rules)))

;; 使用
(find-rules-by-selector ast "^\\.")  ;; 查找所有类选择器
(find-rules-by-selector ast "^#")    ;; 查找所有 ID 选择器
```

### 修改 AST

#### 批量修改属性值

```elisp
(defun replace-property-value (ast prop old-value new-value)
  "替换指定属性的值。"
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (and (etaf-css-declaration-p node)
                 (string= (etaf-css-declaration-prop node) prop)
                 (string= (etaf-css-declaration-value node) old-value))
        (setf (etaf-css-declaration-value node) new-value)))))

;; 使用
(replace-property-value ast "color" "red" "crimson")
```

#### 添加新声明

```elisp
(defun add-declaration-to-rules (ast prop value)
  "向所有规则添加新声明。"
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (etaf-css-rule-p node)
        (let ((new-decl (etaf-css-create-declaration prop value)))
          (etaf-css-node-append node new-decl))))))

;; 使用
(add-declaration-to-rules ast "box-sizing" "border-box")
```

#### 删除特定声明

```elisp
(defun remove-declarations (ast prop-name)
  "删除指定属性的所有声明。"
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (etaf-css-rule-p node)
        (let ((filtered-nodes 
               (cl-remove-if 
                (lambda (child)
                  (and (etaf-css-declaration-p child)
                       (string= (etaf-css-declaration-prop child) prop-name)))
                (etaf-css-rule-nodes node))))
          (etaf-css-node-set-children node filtered-nodes))))))

;; 使用
(remove-declarations ast "margin")
```

### 转换和优化

#### 合并相同选择器的规则

```elisp
(defun merge-duplicate-selectors (ast)
  "合并具有相同选择器的规则。"
  (let ((selector-map (make-hash-table :test 'equal))
        (new-rules '()))
    ;; 收集所有规则
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (let* ((selector (etaf-css-rule-selector node))
                 (existing (gethash selector selector-map)))
            (if existing
                ;; 合并声明
                (setf (etaf-css-rule-nodes existing)
                      (append (etaf-css-rule-nodes existing)
                              (etaf-css-rule-nodes node)))
              ;; 新选择器
              (puthash selector node selector-map))))))
    ;; 创建新的根节点
    (maphash (lambda (k v) (push v new-rules)) selector-map)
    (etaf-css-create-root (nreverse new-rules))))
```

#### 移除空规则

```elisp
(defun remove-empty-rules (ast)
  "移除没有声明的规则。"
  (let ((non-empty-rules '()))
    (dolist (node (etaf-css-root-nodes ast))
      (when (or (not (etaf-css-rule-p node))
                (> (length (etaf-css-rule-nodes node)) 0))
        (push node non-empty-rules)))
    (etaf-css-create-root (nreverse non-empty-rules))))
```

## 实用工具

### 颜色工具

#### 提取所有颜色

```elisp
(defun extract-all-colors (css-string)
  "提取 CSS 中的所有颜色值。"
  (let ((ast (etaf-css-parse css-string))
        (colors '()))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-declaration-p node)
          (let ((prop (etaf-css-declaration-prop node))
                (value (etaf-css-declaration-value node)))
            (when (string-match-p "color\\|background\\|border" prop)
              (push value colors))))))
    (delete-dups (nreverse colors))))

;; 使用
(extract-all-colors "
  a { color: red; }
  p { background-color: blue; }
  div { border-color: red; }
")
;; => ("red" "blue")
```

#### 替换颜色

```elisp
(defun replace-color (css-string old-color new-color)
  "替换 CSS 中的颜色。"
  (let ((ast (etaf-css-parse css-string)))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-declaration-p node)
          (let ((value (etaf-css-declaration-value node)))
            (when (string-match-p old-color value)
              (setf (etaf-css-declaration-value node)
                    (replace-regexp-in-string old-color new-color value)))))))
    (etaf-css-stringify ast)))

;; 使用
(replace-color "a { color: red; background: red; }" "red" "blue")
```

### 选择器工具

#### 添加前缀

```elisp
(defun add-selector-prefix (css-string prefix)
  "为所有选择器添加前缀。"
  (let ((ast (etaf-css-parse css-string)))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (setf (etaf-css-rule-selector node)
                (concat prefix " " (etaf-css-rule-selector node))))))
    (etaf-css-stringify ast)))

;; 使用
(add-selector-prefix "a { color: red; }" ".container")
;; => ".container a {
;;       color: red;
;;     }"
```

#### 转换选择器

```elisp
(defun transform-selectors (css-string transform-fn)
  "使用自定义函数转换所有选择器。"
  (let ((ast (etaf-css-parse css-string)))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (setf (etaf-css-rule-selector node)
                (funcall transform-fn (etaf-css-rule-selector node))))))
    (etaf-css-stringify ast)))

;; 使用
(transform-selectors 
  "a { color: red; } p { margin: 0; }"
  (lambda (sel) (upcase sel)))
;; => "A {
;;       color: red;
;;     }
;;     P {
;;       margin: 0;
;;     }"
```

### 分析工具

#### 统计信息

```elisp
(defun analyze-css (css-string)
  "分析 CSS 文件的统计信息。"
  (let ((ast (etaf-css-parse css-string))
        (stats '(:rules 0 :declarations 0 :at-rules 0 :comments 0 
                :selectors nil :properties nil)))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (cond
         ((etaf-css-rule-p node)
          (cl-incf (plist-get stats :rules))
          (push (etaf-css-rule-selector node) 
                (plist-get stats :selectors)))
         ((etaf-css-declaration-p node)
          (cl-incf (plist-get stats :declarations))
          (push (etaf-css-declaration-prop node) 
                (plist-get stats :properties)))
         ((etaf-css-at-rule-p node)
          (cl-incf (plist-get stats :at-rules)))
         ((etaf-css-comment-p node)
          (cl-incf (plist-get stats :comments))))))
    
    ;; 去重并统计
    (plist-put stats :selectors 
               (length (delete-dups (plist-get stats :selectors))))
    (plist-put stats :properties 
               (length (delete-dups (plist-get stats :properties))))
    stats))

;; 使用
(analyze-css "
  a { color: red; margin: 10px; }
  p { color: blue; }
  @media screen { a { padding: 5px; } }
")
;; => (:rules 2 :declarations 4 :at-rules 1 :comments 0 
;;     :selectors 2 :properties 3)
```

#### 查找未使用的选择器

```elisp
(defun find-unused-selectors (css-string html-content)
  "查找 CSS 中未在 HTML 中使用的选择器。"
  (let ((ast (etaf-css-parse css-string))
        (unused '()))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (let ((selector (etaf-css-rule-selector node)))
            ;; 简化检查：查找类名和 ID
            (when (string-match "\\([.#][a-zA-Z0-9_-]+\\)" selector)
              (let ((id-or-class (match-string 1 selector)))
                (unless (string-match-p id-or-class html-content)
                  (push selector unused))))))))
    (delete-dups (nreverse unused))))
```

### 格式化工具

#### 压缩 CSS

```elisp
(defun minify-css (css-string)
  "压缩 CSS（移除不必要的空白）。"
  (let ((ast (etaf-css-parse css-string)))
    ;; 简单的压缩：生成后移除多余空白
    (replace-regexp-in-string 
     "[ \t\n\r]+" " "
     (replace-regexp-in-string 
      " *\\([{}:;]\\) *" "\\1"
      (etaf-css-stringify ast)))))
```

#### 美化 CSS

```elisp
(defun beautify-css (css-string)
  "美化 CSS 格式。"
  (let ((ast (etaf-css-parse css-string)))
    (etaf-css-stringify ast)))

;; 使用
(beautify-css "a{color:red;margin:10px;}p{color:blue;}")
```

## 最佳实践

### 1. 错误处理

```elisp
(defun safe-parse-css (css-string)
  "安全地解析 CSS，处理错误。"
  (condition-case err
      (etaf-css-parse css-string)
    (error
     (message "CSS 解析错误: %s" (error-message-string err))
     nil)))
```

### 2. 性能优化

对于大型 CSS 文件：

```elisp
;; 不要频繁调用 stringify，在所有修改完成后再调用
(let ((ast (etaf-css-parse large-css)))
  ;; 进行多次修改
  (modify-ast-1 ast)
  (modify-ast-2 ast)
  (modify-ast-3 ast)
  ;; 最后一次性生成
  (etaf-css-stringify ast))
```

### 3. 代码组织

将 CSS 转换逻辑组织为独立函数：

```elisp
(defun my-css-transform-pipeline (css-string)
  "CSS 转换管道。"
  (let ((ast (etaf-css-parse css-string)))
    ;; 步骤 1: 移除空规则
    (setq ast (remove-empty-rules ast))
    ;; 步骤 2: 合并重复选择器
    (setq ast (merge-duplicate-selectors ast))
    ;; 步骤 3: 添加前缀
    (add-selector-prefix-to-ast ast ".scoped")
    ;; 返回结果
    (etaf-css-stringify ast)))
```

### 4. 测试

为你的转换编写测试：

```elisp
(ert-deftest test-my-color-replacement ()
  (let* ((input "a { color: red; }")
         (expected "a { color: blue; }")
         (result (replace-color input "red" "blue")))
    (should (string-match-p "blue" result))))
```

## 常见问题

### Q: 如何处理无效的 CSS？

A: 当前版本的解析器会尽力解析，但可能不会完全处理所有无效语法。建议先验证 CSS 的有效性。

### Q: 支持 SCSS 或 LESS 吗？

A: 不支持。etaf-css 只支持标准 CSS。如果需要处理 SCSS/LESS，请先转换为 CSS。

### Q: 如何保留原始格式？

A: 当前版本的 stringify 会生成标准格式。`raws` 字段预留用于未来保留原始格式。

### Q: 性能如何？

A: 对于中小型 CSS 文件（< 10000 行）性能良好。超大文件可能需要优化。

### Q: 如何调试？

A: 使用 `(message "%S" ast)` 打印 AST 结构，或使用 Emacs 调试器。

### Q: 可以用于生产环境吗？

A: etaf-css 主要用于 Emacs 内部的 CSS 处理工具。对于生产级 CSS 处理，建议使用 PostCSS。

## 扩展阅读

- [PostCSS 官方文档](https://postcss.org/)
- [Emacs Lisp 参考手册](https://www.gnu.org/software/emacs/manual/elisp.html)
- [CSS 规范](https://www.w3.org/Style/CSS/)

## 贡献

欢迎贡献代码、报告问题或提出建议！

---

最后更新: 2024
