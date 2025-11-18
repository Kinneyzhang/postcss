;;; etaf-css.el --- CSS 解析和转换工具 (Emacs Lisp 版 PostCSS) -*- lexical-binding: t; -*-

;; Copyright (C) 2024

;; Author: PostCSS Emacs Lisp Implementation
;; Version: 0.1.0
;; Package-Requires: ((emacs "26.1"))
;; Keywords: css, parser, stylesheet, postcss
;; URL: https://github.com/Kinneyzhang/postcss

;;; Commentary:

;; etaf-css 是 PostCSS 的 Emacs Lisp 实现版本。
;;
;; PostCSS 是一个用于转换 CSS 的工具，通过 JavaScript 插件来分析和修改 CSS。
;; 这个 Emacs Lisp 版本提供了相同的核心功能：
;;
;; 1. 解析 CSS 字符串为抽象语法树 (AST)
;; 2. 遍历和修改 AST
;; 3. 将 AST 序列化回 CSS 字符串
;;
;; 主要功能：
;;
;; - `etaf-css-parse': 解析 CSS 字符串为 AST
;; - `etaf-css-stringify': 将 AST 转换回 CSS 字符串
;; - `etaf-css-process': 处理 CSS（解析、转换、序列化）
;;
;; 使用示例：
;;
;;   ;; 解析 CSS
;;   (setq ast (etaf-css-parse "a { color: red; }"))
;;
;;   ;; 遍历节点
;;   (etaf-css-walk-nodes ast
;;     (lambda (node)
;;       (when (etaf-css-declaration-p node)
;;         (message "找到声明: %s" (etaf-css-node-prop node)))))
;;
;;   ;; 序列化回 CSS
;;   (etaf-css-stringify ast)

;;; Code:

(require 'cl-lib)

;;; 常量定义

(defconst etaf-css-version "0.1.0"
  "etaf-css 的版本号。")

;;; 数据结构定义

;; 节点类型常量
(defconst etaf-css-node-types
  '(root rule declaration at-rule comment)
  "支持的 CSS AST 节点类型列表。")

;; Node 结构体 - 所有 AST 节点的基础结构
(cl-defstruct (etaf-css-node (:constructor etaf-css-node--create)
                              (:copier etaf-css-node--copy))
  "CSS AST 节点的基础结构。

所有的 CSS 节点（规则、声明、注释等）都基于这个结构。

槽位说明：
  type      - 节点类型（symbol）: root, rule, declaration, at-rule, comment
  parent    - 父节点引用
  source    - 源位置信息 (alist: (start . (line . column)) (end . (line . column)))
  raws      - 原始格式信息（用于保持原始格式）"
  type
  parent
  source
  raws)

;; Root 节点 - 代表整个 CSS 文档
(cl-defstruct (etaf-css-root (:include etaf-css-node
                                        (type 'root))
                              (:constructor etaf-css-root--create))
  "CSS 根节点，代表整个 CSS 文档。

槽位说明：
  nodes - 子节点列表（规则、@规则、注释等）"
  nodes)

;; Rule 节点 - CSS 选择器规则
(cl-defstruct (etaf-css-rule (:include etaf-css-node
                                        (type 'rule))
                              (:constructor etaf-css-rule--create))
  "CSS 规则节点，如: a { color: red; }

槽位说明：
  selector - 选择器字符串（如 'a', '.class', '#id'）
  nodes    - 子节点列表（声明、注释等）"
  selector
  nodes)

;; Declaration 节点 - CSS 属性声明
(cl-defstruct (etaf-css-declaration (:include etaf-css-node
                                               (type 'declaration))
                                     (:constructor etaf-css-declaration--create))
  "CSS 声明节点，如: color: red

槽位说明：
  prop      - 属性名（如 'color', 'margin'）
  value     - 属性值（如 'red', '10px'）
  important - 是否有 !important 标记"
  prop
  value
  important)

;; AtRule 节点 - CSS @规则
(cl-defstruct (etaf-css-at-rule (:include etaf-css-node
                                          (type 'at-rule))
                                 (:constructor etaf-css-at-rule--create))
  "CSS @规则节点，如: @media screen { ... }

槽位说明：
  name   - @规则名称（如 'media', 'import', 'keyframes'）
  params - 参数字符串（如 'screen', '\"file.css\"'）
  nodes  - 子节点列表（如果有代码块）"
  name
  params
  nodes)

;; Comment 节点 - CSS 注释
(cl-defstruct (etaf-css-comment (:include etaf-css-node
                                          (type 'comment))
                                 (:constructor etaf-css-comment--create))
  "CSS 注释节点，如: /* comment */

槽位说明：
  text - 注释内容文本"
  text)

;;; 构造函数

(defun etaf-css-create-root (&optional nodes)
  "创建一个新的根节点。

可选参数 NODES 是子节点列表。

返回: 新创建的 etaf-css-root 结构体。"
  (etaf-css-root--create :nodes (or nodes '())))

(defun etaf-css-create-rule (selector &optional nodes)
  "创建一个新的规则节点。

参数:
  SELECTOR - 选择器字符串
  NODES    - 可选的子节点列表

返回: 新创建的 etaf-css-rule 结构体。"
  (etaf-css-rule--create :selector selector :nodes (or nodes '())))

(defun etaf-css-create-declaration (prop value &optional important)
  "创建一个新的声明节点。

参数:
  PROP      - 属性名
  VALUE     - 属性值
  IMPORTANT - 可选，是否有 !important

返回: 新创建的 etaf-css-declaration 结构体。"
  (etaf-css-declaration--create :prop prop :value value :important important))

(defun etaf-css-create-at-rule (name &optional params nodes)
  "创建一个新的 @规则节点。

参数:
  NAME   - @规则名称（不含 @ 符号）
  PARAMS - 可选的参数字符串
  NODES  - 可选的子节点列表

返回: 新创建的 etaf-css-at-rule 结构体。"
  (etaf-css-at-rule--create :name name :params params :nodes nodes))

(defun etaf-css-create-comment (text)
  "创建一个新的注释节点。

参数:
  TEXT - 注释内容

返回: 新创建的 etaf-css-comment 结构体。"
  (etaf-css-comment--create :text text))

;;; 节点操作辅助函数

(defun etaf-css-node-has-children-p (node)
  "检查节点 NODE 是否可以包含子节点。

返回: 如果节点类型支持子节点则返回 t，否则返回 nil。"
  (memq (etaf-css-node-type node) '(root rule at-rule)))

(defun etaf-css-node-children (node)
  "获取节点 NODE 的子节点列表。

返回: 子节点列表，如果节点不支持子节点则返回 nil。"
  (cond
   ((etaf-css-root-p node) (etaf-css-root-nodes node))
   ((etaf-css-rule-p node) (etaf-css-rule-nodes node))
   ((etaf-css-at-rule-p node) (etaf-css-at-rule-nodes node))
   (t nil)))

(defun etaf-css-node-set-children (node children)
  "设置节点 NODE 的子节点列表为 CHILDREN。"
  (cond
   ((etaf-css-root-p node) (setf (etaf-css-root-nodes node) children))
   ((etaf-css-rule-p node) (setf (etaf-css-rule-nodes node) children))
   ((etaf-css-at-rule-p node) (setf (etaf-css-at-rule-nodes node) children))))

(defun etaf-css-node-append (node child)
  "向节点 NODE 添加子节点 CHILD。

会自动设置子节点的 parent 属性。"
  (when (etaf-css-node-has-children-p node)
    (setf (etaf-css-node-parent child) node)
    (let ((children (etaf-css-node-children node)))
      (etaf-css-node-set-children node (append children (list child))))))

(defun etaf-css-walk-nodes (node fn)
  "递归遍历节点 NODE 及其所有后代节点，对每个节点调用函数 FN。

参数:
  NODE - 要遍历的起始节点
  FN   - 对每个节点调用的函数，接受一个参数（当前节点）"
  (funcall fn node)
  (when (etaf-css-node-has-children-p node)
    (dolist (child (etaf-css-node-children node))
      (etaf-css-walk-nodes child fn))))

;;; 词法分析器 (Tokenizer)

(defconst etaf-css-token-types
  '(word space string comment open-brace close-brace 
    colon semicolon at-keyword open-paren close-paren
    open-bracket close-bracket)
  "CSS Token 类型列表。")

(defun etaf-css-tokenize (css-string)
  "将 CSS 字符串 CSS-STRING 分解为 token 列表。

Token 格式: (type value start-pos end-pos)
  type     - token 类型 (symbol)
  value    - token 的字符串值
  start-pos - 开始位置
  end-pos   - 结束位置

返回: token 列表。"
  (let ((tokens '())
        (pos 0)
        (len (length css-string)))
    (while (< pos len)
      (let ((char (aref css-string pos))
            token-type
            token-value
            token-end)
        (cond
         ;; 空白字符
         ((memq char '(?\s ?\t ?\n ?\r))
          (setq token-end pos)
          (while (and (< token-end len)
                      (memq (aref css-string token-end) '(?\s ?\t ?\n ?\r)))
            (setq token-end (1+ token-end)))
          (setq token-type 'space
                token-value (substring css-string pos token-end)))
         
         ;; 注释 /* ... */
         ((and (eq char ?/)
               (< (1+ pos) len)
               (eq (aref css-string (1+ pos)) ?*))
          (setq token-end (+ pos 2))
          (while (and (< (1+ token-end) len)
                      (not (and (eq (aref css-string token-end) ?*)
                                (eq (aref css-string (1+ token-end)) ?/))))
            (setq token-end (1+ token-end)))
          (setq token-end (+ token-end 2)
                token-type 'comment
                token-value (substring css-string pos token-end)))
         
         ;; 字符串 "..." 或 '...'
         ((or (eq char ?\") (eq char ?\'))
          (let ((quote char))
            (setq token-end (1+ pos))
            (while (and (< token-end len)
                        (not (eq (aref css-string token-end) quote)))
              (when (eq (aref css-string token-end) ?\\)
                (setq token-end (1+ token-end)))
              (setq token-end (1+ token-end)))
            (setq token-end (1+ token-end)
                  token-type 'string
                  token-value (substring css-string pos token-end))))
         
         ;; @ 关键字
         ((eq char ?@)
          (setq token-end (1+ pos))
          (while (and (< token-end len)
                      (let ((c (aref css-string token-end)))
                        (or (and (>= c ?a) (<= c ?z))
                            (and (>= c ?A) (<= c ?Z))
                            (eq c ?-)
                            (and (>= c ?0) (<= c ?9)))))
            (setq token-end (1+ token-end)))
          (setq token-type 'at-keyword
                token-value (substring css-string pos token-end)))
         
         ;; 单字符 token
         ((eq char ?{) (setq token-type 'open-brace token-value "{" token-end (1+ pos)))
         ((eq char ?}) (setq token-type 'close-brace token-value "}" token-end (1+ pos)))
         ((eq char ?:) (setq token-type 'colon token-value ":" token-end (1+ pos)))
         ((eq char ?\;) (setq token-type 'semicolon token-value ";" token-end (1+ pos)))
         ((eq char ?\() (setq token-type 'open-paren token-value "(" token-end (1+ pos)))
         ((eq char ?\)) (setq token-type 'close-paren token-value ")" token-end (1+ pos)))
         ((eq char ?\[) (setq token-type 'open-bracket token-value "[" token-end (1+ pos)))
         ((eq char ?\]) (setq token-type 'close-bracket token-value "]" token-end (1+ pos)))
         
         ;; 单词 (标识符、数字等)
         (t
          (setq token-end pos)
          (while (and (< token-end len)
                      (let ((c (aref css-string token-end)))
                        (not (memq c '(?\s ?\t ?\n ?\r ?{ ?} ?: ?\; ?\( ?\) ?\[ ?\])))))
            (setq token-end (1+ token-end)))
          (setq token-type 'word
                token-value (substring css-string pos token-end))))
        
        (push (list token-type token-value pos token-end) tokens)
        (setq pos token-end)))
    (nreverse tokens)))

;;; 语法分析器 (Parser)

(defun etaf-css-parse (css-string)
  "解析 CSS 字符串 CSS-STRING 为 AST。

返回: etaf-css-root 结构体，代表整个 CSS 文档的 AST。

示例:
  (etaf-css-parse \"a { color: red; }\")
  => #s(etaf-css-root ...)"
  (let* ((tokens (etaf-css-tokenize css-string))
         (root (etaf-css-create-root))
         (pos 0))
    (cl-labels ((peek ()
                  "查看当前 token，不移动位置。"
                  (when (< pos (length tokens))
                    (nth pos tokens)))
                
                (next ()
                  "获取当前 token 并移动到下一个。"
                  (prog1 (peek)
                    (setq pos (1+ pos))))
                
                (skip-space ()
                  "跳过空白 token。"
                  (while (and (peek)
                              (eq (car (peek)) 'space))
                    (next)))
                
                (parse-declaration ()
                  "解析一个 CSS 声明。"
                  (let ((prop-token (next))
                        prop value important)
                    (when (eq (car prop-token) 'word)
                      (setq prop (nth 1 prop-token))
                      (skip-space)
                      ;; 跳过冒号
                      (when (and (peek) (eq (car (peek)) 'colon))
                        (next)
                        (skip-space)
                        ;; 收集值 token
                        (let ((value-parts '()))
                          (while (and (peek)
                                      (not (memq (car (peek)) '(semicolon close-brace))))
                            (let ((tok (next)))
                              (unless (eq (car tok) 'space)
                                (push (nth 1 tok) value-parts))))
                          (setq value (mapconcat 'identity (nreverse value-parts) " "))
                          ;; 检查 !important
                          (when (string-match "!important$" value)
                            (setq important t
                                  value (replace-regexp-in-string "!important$" "" value)))
                          (setq value (string-trim value))
                          ;; 跳过分号
                          (when (and (peek) (eq (car (peek)) 'semicolon))
                            (next))
                          (etaf-css-create-declaration prop value important))))))
                
                (parse-rule-body ()
                  "解析规则体内的声明。"
                  (let ((declarations '()))
                    (skip-space)
                    (while (and (peek)
                                (not (eq (car (peek)) 'close-brace)))
                      (let ((decl (parse-declaration)))
                        (when decl
                          (push decl declarations)))
                      (skip-space))
                    (nreverse declarations)))
                
                (parse-rule ()
                  "解析一个 CSS 规则。"
                  (let ((selector-parts '())
                        selector)
                    ;; 收集选择器
                    (while (and (peek)
                                (not (eq (car (peek)) 'open-brace)))
                      (let ((tok (next)))
                        (unless (eq (car tok) 'space)
                          (push (nth 1 tok) selector-parts))))
                    (setq selector (mapconcat 'identity (nreverse selector-parts) " "))
                    ;; 跳过 {
                    (when (and (peek) (eq (car (peek)) 'open-brace))
                      (next)
                      (let* ((declarations (parse-rule-body))
                             (rule (etaf-css-create-rule selector declarations)))
                        ;; 设置每个声明的 parent
                        (dolist (decl declarations)
                          (setf (etaf-css-node-parent decl) rule))
                        ;; 跳过 }
                        (when (and (peek) (eq (car (peek)) 'close-brace))
                          (next))
                        rule))))
                
                (parse-at-rule ()
                  "解析一个 @规则。"
                  (let* ((at-token (next))
                         (name (substring (nth 1 at-token) 1)) ; 去掉 @
                         (params-parts '())
                         params
                         nodes)
                    (skip-space)
                    ;; 收集参数
                    (while (and (peek)
                                (not (memq (car (peek)) '(open-brace semicolon))))
                      (let ((tok (next)))
                        (unless (eq (car tok) 'space)
                          (push (nth 1 tok) params-parts))))
                    (setq params (string-trim (mapconcat 'identity (nreverse params-parts) " ")))
                    ;; 检查是否有代码块
                    (cond
                     ((and (peek) (eq (car (peek)) 'open-brace))
                      (next)
                      ;; 简化处理：对于 @media 等，收集内部规则
                      (setq nodes (parse-rule-body))
                      (when (and (peek) (eq (car (peek)) 'close-brace))
                        (next)))
                     ((and (peek) (eq (car (peek)) 'semicolon))
                      (next)))
                    (etaf-css-create-at-rule name params nodes)))
                
                (parse-comment ()
                  "解析一个注释。"
                  (let* ((comment-token (next))
                         (text (nth 1 comment-token)))
                    ;; 去掉 /* 和 */
                    (setq text (substring text 2 (- (length text) 2)))
                    (etaf-css-create-comment text)))
                
                (parse-nodes ()
                  "解析顶层节点。"
                  (let ((nodes '()))
                    (while (peek)
                      (skip-space)
                      (when (peek)
                        (let ((token (peek))
                              node)
                          (cond
                           ((eq (car token) 'at-keyword)
                            (setq node (parse-at-rule)))
                           ((eq (car token) 'comment)
                            (setq node (parse-comment)))
                           (t
                            (setq node (parse-rule))))
                          (when node
                            (setf (etaf-css-node-parent node) root)
                            (push node nodes)))))
                    (nreverse nodes))))
      
      (setf (etaf-css-root-nodes root) (parse-nodes))
      root)))

;;; 序列化器 (Stringifier)

(defun etaf-css-stringify (node &optional indent-level)
  "将 AST 节点 NODE 序列化为 CSS 字符串。

参数:
  NODE         - 要序列化的 AST 节点
  INDENT-LEVEL - 可选的缩进级别（用于格式化）

返回: CSS 字符串。

示例:
  (etaf-css-stringify ast)
  => \"a { color: red; }\""
  (unless indent-level
    (setq indent-level 0))
  (let ((indent-str (make-string (* indent-level 2) ?\s)))
    (cond
     ;; Root 节点
     ((etaf-css-root-p node)
      (mapconcat (lambda (child)
                   (etaf-css-stringify child indent-level))
                 (etaf-css-root-nodes node)
                 "\n"))
     
     ;; Rule 节点
     ((etaf-css-rule-p node)
      (let ((declarations (etaf-css-rule-nodes node)))
        (concat indent-str
                (etaf-css-rule-selector node)
                " {\n"
                (mapconcat (lambda (child)
                             (etaf-css-stringify child (1+ indent-level)))
                           declarations
                           "\n")
                "\n"
                indent-str
                "}")))
     
     ;; Declaration 节点
     ((etaf-css-declaration-p node)
      (concat indent-str
              (etaf-css-declaration-prop node)
              ": "
              (etaf-css-declaration-value node)
              (if (etaf-css-declaration-important node) " !important" "")
              ";"))
     
     ;; AtRule 节点
     ((etaf-css-at-rule-p node)
      (let ((nodes (etaf-css-at-rule-nodes node)))
        (concat indent-str
                "@"
                (etaf-css-at-rule-name node)
                (if (and (etaf-css-at-rule-params node)
                         (not (string-empty-p (etaf-css-at-rule-params node))))
                    (concat " " (etaf-css-at-rule-params node))
                  "")
                (if nodes
                    (concat " {\n"
                            (mapconcat (lambda (child)
                                         (etaf-css-stringify child (1+ indent-level)))
                                       nodes
                                       "\n")
                            "\n"
                            indent-str
                            "}")
                  ";"))))
     
     ;; Comment 节点
     ((etaf-css-comment-p node)
      (concat indent-str
              "/* "
              (etaf-css-comment-text node)
              " */"))
     
     (t ""))))

;;; 主处理函数

(defun etaf-css-process (css-string)
  "处理 CSS 字符串。

这是一个便捷函数，组合了解析和序列化过程。
在实际使用中，你可以在解析和序列化之间插入转换步骤。

参数:
  CSS-STRING - 要处理的 CSS 字符串

返回: 处理后的 CSS 字符串。

示例:
  (etaf-css-process \"a{color:red}\")
  => \"a {\\n  color: red;\\n}\""
  (let ((ast (etaf-css-parse css-string)))
    (etaf-css-stringify ast)))

;;; 交互式函数

;;;###autoload
(defun etaf-css-format-region (start end)
  "格式化区域内的 CSS 代码。

参数:
  START - 区域起始位置
  END   - 区域结束位置

交互式调用时会格式化选中的区域。"
  (interactive "r")
  (let* ((css (buffer-substring-no-properties start end))
         (formatted (etaf-css-process css)))
    (delete-region start end)
    (goto-char start)
    (insert formatted)))

;;;###autoload
(defun etaf-css-format-buffer ()
  "格式化当前缓冲区的 CSS 代码。"
  (interactive)
  (etaf-css-format-region (point-min) (point-max)))

;;; 示例和测试辅助函数

(defun etaf-css-example-parse ()
  "演示解析功能的示例。"
  (interactive)
  (let* ((css "a { color: red; margin: 10px; }\n.class { font-size: 14px; }")
         (ast (etaf-css-parse css)))
    (message "解析的 AST: %S" ast)
    ast))

(defun etaf-css-example-stringify ()
  "演示序列化功能的示例。"
  (interactive)
  (let* ((rule (etaf-css-create-rule "a"
                 (list (etaf-css-create-declaration "color" "red")
                       (etaf-css-create-declaration "margin" "10px"))))
         (root (etaf-css-create-root (list rule)))
         (css (etaf-css-stringify root)))
    (message "生成的 CSS:\n%s" css)
    css))

(defun etaf-css-example-walk ()
  "演示遍历 AST 的示例。"
  (interactive)
  (let* ((css "a { color: red; } .class { font-size: 14px; }")
         (ast (etaf-css-parse css)))
    (message "遍历 AST 中的所有声明:")
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-declaration-p node)
          (message "  发现声明: %s: %s"
                   (etaf-css-declaration-prop node)
                   (etaf-css-declaration-value node)))))))

(provide 'etaf-css)
;;; etaf-css.el ends here
