# PostCSS (Emacs Lisp Implementation)

This repository now includes **etaf-css**, a complete Emacs Lisp re-implementation of PostCSS core functionality.

## 📚 Documentation

- **[中文文档 (Chinese README)](./README-zh.md)** - Complete documentation in Chinese
- **[使用指南 (User Guide)](./GUIDE-zh.md)** - Comprehensive usage guide
- **[Original PostCSS README](./README-postcss.md)** - Original PostCSS documentation

## ✨ Features

The Emacs Lisp implementation provides:

- ✅ **CSS Parsing**: Parse CSS strings into Abstract Syntax Trees (AST)
- ✅ **AST Traversal**: Walk and inspect all nodes in the AST
- ✅ **CSS Generation**: Serialize AST back to formatted CSS strings
- ✅ **Node Operations**: Create, modify, and manipulate CSS AST nodes
- ✅ **Interactive Commands**: Format CSS in Emacs buffers
- ✅ **Comprehensive Tests**: 35 tests covering all functionality

## 🚀 Quick Start

### Installation

```elisp
;; Add to your Emacs configuration
(require 'etaf-css)
```

### Basic Usage

```elisp
;; Parse CSS
(setq ast (etaf-css-parse "a { color: red; }"))

;; Traverse nodes
(etaf-css-walk-nodes ast
  (lambda (node)
    (when (etaf-css-declaration-p node)
      (message "Found: %s: %s"
               (etaf-css-declaration-prop node)
               (etaf-css-declaration-value node)))))

;; Generate CSS
(etaf-css-stringify ast)
;; => "a {
;;       color: red;
;;     }"
```

## 📦 Files

### Core Implementation
- **`etaf-css.el`** - Main implementation (~650 lines)
  - Complete tokenizer (lexical analyzer)
  - Complete parser (syntax analyzer)  
  - Complete stringifier (CSS generator)
  - All core data structures
  - Interactive formatting commands

### Documentation
- **`README-zh.md`** - Complete Chinese documentation with API reference
- **`GUIDE-zh.md`** - Comprehensive usage guide with examples
- **`etaf-css-examples.el`** - 10 practical examples demonstrating all features
- **`etaf-css-test.el`** - 35 unit tests (all passing ✅)

## 🧪 Testing

All tests pass successfully:

```bash
emacs --batch -l etaf-css.el -l etaf-css-test.el -f ert-run-tests-batch-and-exit
```

Result: **35/35 tests passed** ✅

## 📖 Examples

### Parse and Format

```elisp
(etaf-css-process "a{color:red;margin:10px}")
;; => "a {
;;       color: red;
;;       margin: 10px;
;;     }"
```

### Modify AST

```elisp
;; Change all red colors to blue
(let ((ast (etaf-css-parse "a { color: red; } p { background: red; }")))
  (etaf-css-walk-nodes ast
    (lambda (node)
      (when (and (etaf-css-declaration-p node)
                 (string-match-p "color\\|background" 
                                (etaf-css-declaration-prop node))
                 (string= "red" (etaf-css-declaration-value node)))
        (setf (etaf-css-declaration-value node) "blue"))))
  (etaf-css-stringify ast))
```

### Create AST Manually

```elisp
(let* ((decl1 (etaf-css-create-declaration "color" "blue"))
       (decl2 (etaf-css-create-declaration "font-size" "16px"))
       (rule (etaf-css-create-rule ".button" (list decl1 decl2)))
       (root (etaf-css-create-root (list rule))))
  (etaf-css-stringify root))
```

## 🎯 Use Cases

1. **CSS Tools in Emacs**: Build CSS-related tools and extensions
2. **CSS Formatting**: Auto-format CSS code
3. **CSS Analysis**: Analyze and extract CSS information
4. **CSS Transformation**: Batch modify CSS properties
5. **Learning**: Understand how CSS parsers work

## 🏗️ Architecture

### Data Structures

- **Node**: Base structure for all AST nodes
- **Root**: Represents the entire CSS document
- **Rule**: CSS selector rules (e.g., `a { ... }`)
- **Declaration**: CSS property declarations (e.g., `color: red`)
- **AtRule**: CSS @-rules (e.g., `@media { ... }`)
- **Comment**: CSS comments (e.g., `/* comment */`)

### Processing Pipeline

```
CSS String → Tokenize → Parse → AST → Transform → Stringify → CSS String
```

## 🔧 Interactive Commands

- `M-x etaf-css-format-region` - Format selected CSS region
- `M-x etaf-css-format-buffer` - Format entire CSS buffer

## 📊 Comparison with PostCSS

| Feature | PostCSS | etaf-css |
|---------|---------|----------|
| CSS Parsing | ✅ | ✅ |
| AST Operations | ✅ | ✅ |
| CSS Generation | ✅ | ✅ |
| Plugin System | ✅ | ⚠️ Basic |
| Source Maps | ✅ | ❌ |
| Syntax Extensions | ✅ | ❌ |
| Error Recovery | ✅ | ⚠️ Basic |
| SCSS/LESS | ✅ | ❌ |

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## 📄 License

MIT License - see LICENSE file for details

## 🔗 Links

- [PostCSS Official Website](https://postcss.org/)
- [PostCSS GitHub](https://github.com/postcss/postcss)
- [Emacs Lisp Manual](https://www.gnu.org/software/emacs/manual/elisp.html)

## 📝 Changelog

### v0.1.0 (2024)

- ✅ Initial release
- ✅ Complete CSS parsing functionality
- ✅ AST node creation and manipulation
- ✅ CSS serialization functionality
- ✅ Interactive formatting commands
- ✅ Full Chinese documentation
- ✅ Comprehensive test suite (35 tests)
- ✅ 10 practical examples

---

**Note**: This Emacs Lisp implementation (etaf-css) is a simplified version focusing on core PostCSS functionality. For production CSS processing with extensive plugin support, use the original [PostCSS](https://postcss.org/).
