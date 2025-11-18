;;; etaf-css-examples.el --- etaf-css 使用示例 -*- lexical-binding: t; -*-

;; Copyright (C) 2024

;;; Commentary:

;; 这个文件包含了 etaf-css 的各种使用示例和教程。

;;; Code:

(require 'etaf-css)

;;; 示例 1: 基本解析和序列化

(defun etaf-css-example-1-basic-parse ()
  "示例 1: 基本的 CSS 解析和序列化。"
  (interactive)
  (let* ((css-input "a { color: red; margin: 10px; }")
         (ast (etaf-css-parse css-input))
         (css-output (etaf-css-stringify ast)))
    (message "输入 CSS:\n%s\n\n解析后重新生成:\n%s" css-input css-output)
    (with-output-to-temp-buffer "*etaf-css 示例 1*"
      (princ "=== 基本解析和序列化 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css-input))
      (princ (format "AST 结构:\n%S\n\n" ast))
      (princ (format "输出 CSS:\n%s\n" css-output)))))

;;; 示例 2: 创建 AST

(defun etaf-css-example-2-create-ast ()
  "示例 2: 手动创建 CSS AST。"
  (interactive)
  (let* ((color-decl (etaf-css-create-declaration "color" "blue"))
         (margin-decl (etaf-css-create-declaration "margin" "20px"))
         (rule (etaf-css-create-rule ".my-class" (list color-decl margin-decl)))
         (root (etaf-css-create-root (list rule)))
         (css-output (etaf-css-stringify root)))
    (with-output-to-temp-buffer "*etaf-css 示例 2*"
      (princ "=== 手动创建 AST ===\n\n")
      (princ "创建的节点:\n")
      (princ (format "1. 声明: color: blue\n"))
      (princ (format "2. 声明: margin: 20px\n"))
      (princ (format "3. 规则: .my-class { ... }\n\n"))
      (princ (format "生成的 CSS:\n%s\n" css-output)))))

;;; 示例 3: 遍历 AST

(defun etaf-css-example-3-walk-ast ()
  "示例 3: 遍历 AST 节点。"
  (interactive)
  (let* ((css "a { color: red; font-size: 14px; }
.container { margin: 0; padding: 10px; }
#header { background: blue; }")
         (ast (etaf-css-parse css))
         (output '()))
    (push "=== 遍历 AST ===\n" output)
    (push (format "\n输入 CSS:\n%s\n\n" css) output)
    (push "找到的节点:\n\n" output)
    
    ;; 遍历所有规则
    (push "规则列表:\n" output)
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (push (format "  - 选择器: %s\n" (etaf-css-rule-selector node)) output))))
    
    ;; 遍历所有声明
    (push "\n声明列表:\n" output)
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-declaration-p node)
          (push (format "  - %s: %s\n"
                        (etaf-css-declaration-prop node)
                        (etaf-css-declaration-value node))
                output))))
    
    (with-output-to-temp-buffer "*etaf-css 示例 3*"
      (dolist (line (nreverse output))
        (princ line)))))

;;; 示例 4: 修改 AST

(defun etaf-css-example-4-modify-ast ()
  "示例 4: 修改 AST 节点。"
  (interactive)
  (let* ((css "a { color: red; } p { color: blue; } div { color: green; }")
         (ast (etaf-css-parse css)))
    
    (with-output-to-temp-buffer "*etaf-css 示例 4*"
      (princ "=== 修改 AST ===\n\n")
      (princ (format "原始 CSS:\n%s\n\n" css))
      
      ;; 修改所有颜色为紫色
      (etaf-css-walk-nodes ast
        (lambda (node)
          (when (and (etaf-css-declaration-p node)
                     (string= (etaf-css-declaration-prop node) "color"))
            (setf (etaf-css-declaration-value node) "purple"))))
      
      (let ((modified-css (etaf-css-stringify ast)))
        (princ (format "修改后（所有颜色改为 purple）:\n%s\n" modified-css))))))

;;; 示例 5: 处理注释

(defun etaf-css-example-5-comments ()
  "示例 5: 处理 CSS 注释。"
  (interactive)
  (let* ((css "/* 主样式 */
a { color: red; }
/* 段落样式 */
p { margin: 10px; }")
         (ast (etaf-css-parse css))
         (comments '()))
    
    ;; 提取所有注释
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-comment-p node)
          (push (etaf-css-comment-text node) comments))))
    
    (with-output-to-temp-buffer "*etaf-css 示例 5*"
      (princ "=== 处理注释 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css))
      (princ "找到的注释:\n")
      (dolist (comment (nreverse comments))
        (princ (format "  - \"%s\"\n" comment)))
      (princ (format "\n重新生成的 CSS:\n%s\n" (etaf-css-stringify ast))))))

;;; 示例 6: 处理 @规则

(defun etaf-css-example-6-at-rules ()
  "示例 6: 处理 CSS @规则。"
  (interactive)
  (let* ((css "@import url(\"style.css\");
@media screen and (max-width: 600px) {
  a { color: red; }
}")
         (ast (etaf-css-parse css)))
    
    (with-output-to-temp-buffer "*etaf-css 示例 6*"
      (princ "=== 处理 @规则 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css))
      (princ "找到的 @规则:\n")
      
      (etaf-css-walk-nodes ast
        (lambda (node)
          (when (etaf-css-at-rule-p node)
            (princ (format "  - @%s %s\n"
                          (etaf-css-at-rule-name node)
                          (or (etaf-css-at-rule-params node) ""))))))
      
      (princ (format "\n重新生成的 CSS:\n%s\n" (etaf-css-stringify ast))))))

;;; 示例 7: 提取特定属性

(defun etaf-css-example-7-extract-properties ()
  "示例 7: 提取特定的 CSS 属性。"
  (interactive)
  (let* ((css "a { color: red; font-size: 14px; margin: 10px; }
p { color: blue; font-size: 16px; padding: 5px; }
div { color: green; font-size: 18px; }")
         (ast (etaf-css-parse css))
         (color-values '())
         (font-sizes '()))
    
    ;; 提取所有颜色和字体大小
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-declaration-p node)
          (let ((prop (etaf-css-declaration-prop node))
                (value (etaf-css-declaration-value node)))
            (cond
             ((string= prop "color")
              (push value color-values))
             ((string= prop "font-size")
              (push value font-sizes)))))))
    
    (with-output-to-temp-buffer "*etaf-css 示例 7*"
      (princ "=== 提取特定属性 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css))
      (princ "提取的颜色值:\n")
      (dolist (color (nreverse color-values))
        (princ (format "  - %s\n" color)))
      (princ "\n提取的字体大小:\n")
      (dolist (size (nreverse font-sizes))
        (princ (format "  - %s\n" size))))))

;;; 示例 8: 统计信息

(defun etaf-css-example-8-statistics ()
  "示例 8: 统计 CSS 信息。"
  (interactive)
  (let* ((css "/* 样式表开始 */
a { color: red; margin: 10px; }
.container { padding: 20px; background: white; }
#header { font-size: 24px; }
@media screen { a { color: blue; } }
/* 样式表结束 */")
         (ast (etaf-css-parse css))
         (stats (list :rules 0 :declarations 0 :at-rules 0 :comments 0)))
    
    (etaf-css-walk-nodes ast
      (lambda (node)
        (cond
         ((etaf-css-rule-p node)
          (cl-incf (plist-get stats :rules)))
         ((etaf-css-declaration-p node)
          (cl-incf (plist-get stats :declarations)))
         ((etaf-css-at-rule-p node)
          (cl-incf (plist-get stats :at-rules)))
         ((etaf-css-comment-p node)
          (cl-incf (plist-get stats :comments))))))
    
    (with-output-to-temp-buffer "*etaf-css 示例 8*"
      (princ "=== CSS 统计信息 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css))
      (princ "统计结果:\n")
      (princ (format "  规则数量: %d\n" (plist-get stats :rules)))
      (princ (format "  声明数量: %d\n" (plist-get stats :declarations)))
      (princ (format "  @规则数量: %d\n" (plist-get stats :at-rules)))
      (princ (format "  注释数量: %d\n" (plist-get stats :comments))))))

;;; 示例 9: 实用工具 - 颜色替换

(defun etaf-css-example-9-replace-colors ()
  "示例 9: 实用工具 - 批量替换颜色。"
  (interactive)
  (let* ((css "a { color: red; background: red; }
p { border-color: red; color: blue; }")
         (ast (etaf-css-parse css))
         (old-color "red")
         (new-color "darkred"))
    
    ;; 替换所有包含颜色的属性
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (and (etaf-css-declaration-p node)
                   (string-match-p "color\\|background\\|border"
                                   (etaf-css-declaration-prop node)))
          (let ((value (etaf-css-declaration-value node)))
            (when (string-match-p old-color value)
              (setf (etaf-css-declaration-value node)
                    (replace-regexp-in-string old-color new-color value)))))))
    
    (with-output-to-temp-buffer "*etaf-css 示例 9*"
      (princ "=== 批量替换颜色 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css))
      (princ (format "替换: %s → %s\n\n" old-color new-color))
      (princ (format "输出 CSS:\n%s\n" (etaf-css-stringify ast))))))

;;; 示例 10: 实用工具 - 添加前缀

(defun etaf-css-example-10-add-prefix ()
  "示例 10: 实用工具 - 为所有选择器添加前缀。"
  (interactive)
  (let* ((css "a { color: red; }
.button { padding: 10px; }
#header { font-size: 20px; }")
         (ast (etaf-css-parse css))
         (prefix ".app "))
    
    ;; 为所有规则添加前缀
    (etaf-css-walk-nodes ast
      (lambda (node)
        (when (etaf-css-rule-p node)
          (let ((selector (etaf-css-rule-selector node)))
            (setf (etaf-css-rule-selector node)
                  (concat prefix selector))))))
    
    (with-output-to-temp-buffer "*etaf-css 示例 10*"
      (princ "=== 添加选择器前缀 ===\n\n")
      (princ (format "输入 CSS:\n%s\n\n" css))
      (princ (format "前缀: \"%s\"\n\n" prefix))
      (princ (format "输出 CSS:\n%s\n" (etaf-css-stringify ast))))))

;;; 运行所有示例

(defun etaf-css-run-all-examples ()
  "运行所有 etaf-css 示例。"
  (interactive)
  (let ((examples '(etaf-css-example-1-basic-parse
                    etaf-css-example-2-create-ast
                    etaf-css-example-3-walk-ast
                    etaf-css-example-4-modify-ast
                    etaf-css-example-5-comments
                    etaf-css-example-6-at-rules
                    etaf-css-example-7-extract-properties
                    etaf-css-example-8-statistics
                    etaf-css-example-9-replace-colors
                    etaf-css-example-10-add-prefix)))
    (message "开始运行所有示例...")
    (dolist (example examples)
      (message "运行: %s" example)
      (funcall example)
      (sit-for 0.5))
    (message "所有示例运行完成！")))

(provide 'etaf-css-examples)
;;; etaf-css-examples.el ends here
