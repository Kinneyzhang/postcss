;;; etaf-css-test.el --- etaf-css 测试文件 -*- lexical-binding: t; -*-

;; Copyright (C) 2024

;;; Commentary:

;; etaf-css 的单元测试文件。

;;; Code:

(require 'etaf-css)
(require 'ert)

;;; 基础测试

(ert-deftest etaf-css-test-version ()
  "测试版本号定义。"
  (should (stringp etaf-css-version))
  (should (string= etaf-css-version "0.1.0")))

;;; 节点创建测试

(ert-deftest etaf-css-test-create-root ()
  "测试创建根节点。"
  (let ((root (etaf-css-create-root)))
    (should (etaf-css-root-p root))
    (should (eq (etaf-css-node-type root) 'root))
    (should (null (etaf-css-root-nodes root)))))

(ert-deftest etaf-css-test-create-rule ()
  "测试创建规则节点。"
  (let ((rule (etaf-css-create-rule "a")))
    (should (etaf-css-rule-p rule))
    (should (eq (etaf-css-node-type rule) 'rule))
    (should (string= (etaf-css-rule-selector rule) "a"))
    (should (null (etaf-css-rule-nodes rule)))))

(ert-deftest etaf-css-test-create-declaration ()
  "测试创建声明节点。"
  (let ((decl (etaf-css-create-declaration "color" "red")))
    (should (etaf-css-declaration-p decl))
    (should (eq (etaf-css-node-type decl) 'declaration))
    (should (string= (etaf-css-declaration-prop decl) "color"))
    (should (string= (etaf-css-declaration-value decl) "red"))
    (should (null (etaf-css-declaration-important decl)))))

(ert-deftest etaf-css-test-create-declaration-important ()
  "测试创建带 !important 的声明节点。"
  (let ((decl (etaf-css-create-declaration "color" "red" t)))
    (should (etaf-css-declaration-p decl))
    (should (etaf-css-declaration-important decl))))

(ert-deftest etaf-css-test-create-at-rule ()
  "测试创建 @规则节点。"
  (let ((at-rule (etaf-css-create-at-rule "media" "screen")))
    (should (etaf-css-at-rule-p at-rule))
    (should (eq (etaf-css-node-type at-rule) 'at-rule))
    (should (string= (etaf-css-at-rule-name at-rule) "media"))
    (should (string= (etaf-css-at-rule-params at-rule) "screen"))))

(ert-deftest etaf-css-test-create-comment ()
  "测试创建注释节点。"
  (let ((comment (etaf-css-create-comment "test comment")))
    (should (etaf-css-comment-p comment))
    (should (eq (etaf-css-node-type comment) 'comment))
    (should (string= (etaf-css-comment-text comment) "test comment"))))

;;; 词法分析测试

(ert-deftest etaf-css-test-tokenize-simple ()
  "测试简单的词法分析。"
  (let ((tokens (etaf-css-tokenize "a { }")))
    (should (listp tokens))
    (should (> (length tokens) 0))))

(ert-deftest etaf-css-test-tokenize-word ()
  "测试单词 token。"
  (let ((tokens (etaf-css-tokenize "color")))
    (should (equal (car tokens) '(word "color" 0 5)))))

(ert-deftest etaf-css-test-tokenize-braces ()
  "测试花括号 token。"
  (let ((tokens (etaf-css-tokenize "{}")))
    (should (eq (caar tokens) 'open-brace))
    (should (eq (car (cadr tokens)) 'close-brace))))

(ert-deftest etaf-css-test-tokenize-colon-semicolon ()
  "测试冒号和分号 token。"
  (let ((tokens (etaf-css-tokenize ":;")))
    (should (eq (caar tokens) 'colon))
    (should (eq (car (cadr tokens)) 'semicolon))))

(ert-deftest etaf-css-test-tokenize-comment ()
  "测试注释 token。"
  (let ((tokens (etaf-css-tokenize "/* comment */")))
    (should (eq (caar tokens) 'comment))
    (should (string= (cadar tokens) "/* comment */"))))

(ert-deftest etaf-css-test-tokenize-string ()
  "测试字符串 token。"
  (let ((tokens (etaf-css-tokenize "\"test\"")))
    (should (eq (caar tokens) 'string))
    (should (string= (cadar tokens) "\"test\""))))

(ert-deftest etaf-css-test-tokenize-at-keyword ()
  "测试 @ 关键字 token。"
  (let ((tokens (etaf-css-tokenize "@media")))
    (should (eq (caar tokens) 'at-keyword))
    (should (string= (cadar tokens) "@media"))))

;;; 语法分析测试

(ert-deftest etaf-css-test-parse-simple-rule ()
  "测试解析简单规则。"
  (let ((ast (etaf-css-parse "a { color: red; }")))
    (should (etaf-css-root-p ast))
    (should (= (length (etaf-css-root-nodes ast)) 1))
    (let ((rule (car (etaf-css-root-nodes ast))))
      (should (etaf-css-rule-p rule))
      (should (string= (etaf-css-rule-selector rule) "a"))
      (should (= (length (etaf-css-rule-nodes rule)) 1))
      (let ((decl (car (etaf-css-rule-nodes rule))))
        (should (etaf-css-declaration-p decl))
        (should (string= (etaf-css-declaration-prop decl) "color"))
        (should (string= (etaf-css-declaration-value decl) "red"))))))

(ert-deftest etaf-css-test-parse-multiple-declarations ()
  "测试解析多个声明。"
  (let* ((ast (etaf-css-parse "a { color: red; margin: 10px; }"))
         (rule (car (etaf-css-root-nodes ast)))
         (decls (etaf-css-rule-nodes rule)))
    (should (= (length decls) 2))
    (should (string= (etaf-css-declaration-prop (car decls)) "color"))
    (should (string= (etaf-css-declaration-prop (cadr decls)) "margin"))))

(ert-deftest etaf-css-test-parse-multiple-rules ()
  "测试解析多个规则。"
  (let* ((ast (etaf-css-parse "a { color: red; } p { margin: 0; }"))
         (rules (etaf-css-root-nodes ast)))
    (should (= (length rules) 2))
    (should (string= (etaf-css-rule-selector (car rules)) "a"))
    (should (string= (etaf-css-rule-selector (cadr rules)) "p"))))

(ert-deftest etaf-css-test-parse-complex-selector ()
  "测试解析复杂选择器。"
  (let* ((ast (etaf-css-parse ".class #id > div { color: red; }"))
         (rule (car (etaf-css-root-nodes ast))))
    (should (string= (etaf-css-rule-selector rule) ".class #id > div"))))

(ert-deftest etaf-css-test-parse-important ()
  "测试解析 !important。"
  (let* ((ast (etaf-css-parse "a { color: red !important; }"))
         (rule (car (etaf-css-root-nodes ast)))
         (decl (car (etaf-css-rule-nodes rule))))
    (should (etaf-css-declaration-important decl))))

(ert-deftest etaf-css-test-parse-comment ()
  "测试解析注释。"
  (let* ((ast (etaf-css-parse "/* comment */ a { color: red; }"))
         (nodes (etaf-css-root-nodes ast)))
    (should (= (length nodes) 2))
    (should (etaf-css-comment-p (car nodes)))
    (should (string= (etaf-css-comment-text (car nodes)) " comment "))))

(ert-deftest etaf-css-test-parse-at-rule ()
  "测试解析 @规则。"
  (let* ((ast (etaf-css-parse "@import url(\"test.css\");"))
         (at-rule (car (etaf-css-root-nodes ast))))
    (should (etaf-css-at-rule-p at-rule))
    (should (string= (etaf-css-at-rule-name at-rule) "import"))))

;;; 序列化测试

(ert-deftest etaf-css-test-stringify-declaration ()
  "测试序列化声明。"
  (let* ((decl (etaf-css-create-declaration "color" "red"))
         (css (etaf-css-stringify decl)))
    (should (string-match-p "color: red;" css))))

(ert-deftest etaf-css-test-stringify-rule ()
  "测试序列化规则。"
  (let* ((decl (etaf-css-create-declaration "color" "red"))
         (rule (etaf-css-create-rule "a" (list decl)))
         (css (etaf-css-stringify rule)))
    (should (string-match-p "a {" css))
    (should (string-match-p "color: red;" css))
    (should (string-match-p "}" css))))

(ert-deftest etaf-css-test-stringify-root ()
  "测试序列化根节点。"
  (let* ((decl (etaf-css-create-declaration "color" "red"))
         (rule (etaf-css-create-rule "a" (list decl)))
         (root (etaf-css-create-root (list rule)))
         (css (etaf-css-stringify root)))
    (should (string-match-p "a {" css))
    (should (string-match-p "color: red;" css))))

(ert-deftest etaf-css-test-stringify-comment ()
  "测试序列化注释。"
  (let* ((comment (etaf-css-create-comment "test"))
         (css (etaf-css-stringify comment)))
    (should (string-match-p "/\\* test \\*/" css))))

(ert-deftest etaf-css-test-stringify-at-rule ()
  "测试序列化 @规则。"
  (let* ((at-rule (etaf-css-create-at-rule "import" "url(\"test.css\")"))
         (css (etaf-css-stringify at-rule)))
    (should (string-match-p "@import url(\"test.css\");" css))))

;;; 往返测试（解析后序列化）

(ert-deftest etaf-css-test-roundtrip-simple ()
  "测试简单 CSS 的往返转换。"
  (let* ((original "a { color: red; }")
         (ast (etaf-css-parse original))
         (result (etaf-css-stringify ast)))
    ;; 检查关键部分存在
    (should (string-match-p "a" result))
    (should (string-match-p "color" result))
    (should (string-match-p "red" result))))

(ert-deftest etaf-css-test-roundtrip-multiple ()
  "测试多个规则的往返转换。"
  (let* ((original "a { color: red; } p { margin: 0; }")
         (ast (etaf-css-parse original))
         (result (etaf-css-stringify ast)))
    (should (string-match-p "a" result))
    (should (string-match-p "p" result))
    (should (string-match-p "color" result))
    (should (string-match-p "margin" result))))

;;; 节点操作测试

(ert-deftest etaf-css-test-node-append ()
  "测试向节点添加子节点。"
  (let ((root (etaf-css-create-root))
        (rule (etaf-css-create-rule "a")))
    (etaf-css-node-append root rule)
    (should (= (length (etaf-css-root-nodes root)) 1))
    (should (eq (etaf-css-node-parent rule) root))))

(ert-deftest etaf-css-test-walk-nodes ()
  "测试遍历节点。"
  (let* ((ast (etaf-css-parse "a { color: red; } p { margin: 0; }"))
         (count 0))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (setq count (1+ count))))
    ;; root + 2 rules + 2 declarations = 5
    (should (>= count 5))))

(ert-deftest etaf-css-test-walk-nodes-declarations ()
  "测试遍历并统计声明节点。"
  (let* ((ast (etaf-css-parse "a { color: red; margin: 10px; }"))
         (decl-count 0))
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-declaration-p node)
          (setq decl-count (1+ decl-count)))))
    (should (= decl-count 2))))

;;; 实用功能测试

(ert-deftest etaf-css-test-process ()
  "测试 process 函数。"
  (let* ((input "a{color:red;}")
         (output (etaf-css-process input)))
    (should (stringp output))
    (should (string-match-p "a" output))
    (should (string-match-p "color" output))
    (should (string-match-p "red" output))))

;;; 边界情况测试

(ert-deftest etaf-css-test-empty-css ()
  "测试空 CSS 字符串。"
  (let ((ast (etaf-css-parse "")))
    (should (etaf-css-root-p ast))
    (should (null (etaf-css-root-nodes ast)))))

(ert-deftest etaf-css-test-whitespace-only ()
  "测试只有空白的 CSS。"
  (let ((ast (etaf-css-parse "   \n  \t  ")))
    (should (etaf-css-root-p ast))
    (should (null (etaf-css-root-nodes ast)))))

(ert-deftest etaf-css-test-comment-only ()
  "测试只有注释的 CSS。"
  (let* ((ast (etaf-css-parse "/* comment */"))
         (nodes (etaf-css-root-nodes ast)))
    (should (= (length nodes) 1))
    (should (etaf-css-comment-p (car nodes)))))

;;; 运行所有测试

(defun etaf-css-run-tests ()
  "运行所有 etaf-css 测试。"
  (interactive)
  (ert-run-tests-interactively "^etaf-css-test-"))

(provide 'etaf-css-test)
;;; etaf-css-test.el ends here
