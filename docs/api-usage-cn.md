# PostCSS 核心功能与 API 使用指南

## 目录

* [仓库概述](#仓库概述)
* [核心功能](#核心功能)
* [架构概览](#架构概览)
* [核心 API](#核心-api)
  * [postcss()](#postcss)
  * [postcss.parse()](#postcssparse)
  * [postcss.stringify()](#postcssstringify)
  * [Processor](#processor)
  * [Root 节点](#root-节点)
  * [Node 节点](#node-节点)
  * [Rule 节点](#rule-节点)
  * [Declaration 节点](#declaration-节点)
  * [AtRule 节点](#atrule-节点)
  * [Comment 节点](#comment-节点)
* [API 使用示例](#api-使用示例)
* [插件开发](#插件开发)

---

## 仓库概述

PostCSS 是一个用 JavaScript 编写的工具，用于通过插件来转换 CSS 样式。它不是一个预处理器（如 Sass 或 Less），而是一个用于 CSS 语法转换的框架。

**主要特点：**
- 🔌 插件化架构：通过插件系统扩展功能
- 🚀 高性能：优化的词法分析和解析算法
- 🌳 AST 操作：将 CSS 转换为抽象语法树（AST）进行操作
- 🔧 灵活性：支持自定义语法和解析器
- 🌍 广泛应用：被 Autoprefixer、Stylelint、cssnano 等知名工具使用

**技术栈：**
- Node.js (^10 || ^12 || >=14)
- 主要依赖：nanoid, picocolors, source-map-js

---

## 核心功能

### 1. CSS 解析（Parsing）
PostCSS 可以将 CSS 字符串解析为抽象语法树（AST），这个过程分为两个阶段：
- **词法分析（Tokenization）**：将 CSS 字符串分解为 token 列表
- **语法分析（Parsing）**：将 token 转换为 AST 节点结构

### 2. AST 转换（Transformation）
通过插件系统，可以遍历和修改 AST 中的节点：
- 添加、删除或修改 CSS 规则
- 插入浏览器前缀
- 转换未来的 CSS 语法
- 检查 CSS 代码质量

### 3. 代码生成（Stringification）
将修改后的 AST 转换回 CSS 字符串，支持：
- Source Map 生成
- 保留原始格式信息
- 自定义输出格式

### 4. 插件系统
PostCSS 提供了强大的插件 API：
- 支持访问者模式（Visitor Pattern）
- 异步插件处理
- 插件组合和链式调用

---

## 架构概览

PostCSS 的工作流程如下：

```
CSS 字符串 
   ↓
[Tokenizer] 词法分析
   ↓
Token 列表
   ↓
[Parser] 语法分析
   ↓
AST (抽象语法树)
   ↓
[Plugins] 插件转换
   ↓
修改后的 AST
   ↓
[Stringifier] 字符串化
   ↓
输出 CSS
```

### 核心模块

1. **Tokenizer** (`lib/tokenize.js`)
   - 将 CSS 字符串分解为 token
   - 性能优化，处理约 90% 的解析时间
   - 使用流式 API 减少内存占用

2. **Parser** (`lib/parser.js`)
   - 将 token 转换为 AST 节点
   - 创建 Node 对象（Root, Rule, Declaration 等）
   - 记录源码位置信息

3. **Processor** (`lib/processor.js`)
   - 管理插件列表
   - 执行插件转换
   - 处理异步操作

4. **Stringifier** (`lib/stringifier.js`)
   - 遍历 AST 生成 CSS 字符串
   - 生成 Source Map
   - 保留格式信息

---

## 核心 API

### postcss()

创建一个新的 PostCSS 处理器实例。

**语法：**
```javascript
postcss(plugins)
```

**参数：**
- `plugins` (Array|Plugin): 插件数组或单个插件

**返回值：**
- `Processor`: PostCSS 处理器实例

**示例：**
```javascript
const postcss = require('postcss');
const autoprefixer = require('autoprefixer');
const nested = require('postcss-nested');

// 创建处理器
const processor = postcss([autoprefixer, nested]);

// 或者
const processor = postcss()
  .use(autoprefixer)
  .use(nested);
```

---

### postcss.parse()

将 CSS 字符串解析为 AST（Root 节点）。

**语法：**
```javascript
postcss.parse(css, options)
```

**参数：**
- `css` (String): CSS 字符串
- `options` (Object): 可选配置
  - `from` (String): 输入文件路径
  - `map` (Object): Source Map 选项

**返回值：**
- `Root`: AST 根节点

**示例：**
```javascript
const postcss = require('postcss');

const css = `
  .example {
    color: red;
  }
`;

const root = postcss.parse(css, { from: 'input.css' });

console.log(root.type); // 'root'
console.log(root.nodes.length); // 1
console.log(root.nodes[0].selector); // '.example'
```

---

### postcss.stringify()

将 AST 转换为 CSS 字符串。

**语法：**
```javascript
postcss.stringify(node, builder)
```

**参数：**
- `node` (Node): AST 节点
- `builder` (Function): 字符串构建函数

**示例：**
```javascript
const postcss = require('postcss');

const root = postcss.root();
const rule = postcss.rule({ selector: '.test' });
const decl = postcss.decl({ prop: 'color', value: 'blue' });

rule.append(decl);
root.append(rule);

const css = postcss.stringify(root);
console.log(css); // .test { color: blue }
```

---

### Processor

处理器类，管理插件并执行 CSS 转换。

**主要方法：**

#### process(css, options)

处理 CSS 并返回结果。

**参数：**
- `css` (String|Result): CSS 字符串或之前的 Result 对象
- `options` (Object): 处理选项
  - `from` (String): 输入文件路径
  - `to` (String): 输出文件路径
  - `map` (Object): Source Map 配置
  - `parser` (Function): 自定义解析器
  - `stringifier` (Function): 自定义字符串化器

**返回值：**
- `LazyResult`: 延迟结果对象

**示例：**
```javascript
const postcss = require('postcss');
const autoprefixer = require('autoprefixer');

const css = 'a { display: flex; }';

postcss([autoprefixer])
  .process(css, { from: 'src/app.css', to: 'dest/app.css' })
  .then(result => {
    console.log(result.css);
    // a { display: -webkit-box; display: flex; }
    
    if (result.map) {
      console.log(result.map.toString());
    }
  });
```

#### use(plugin)

添加插件到处理器。

**参数：**
- `plugin` (Plugin): PostCSS 插件

**返回值：**
- `Processor`: 返回自身以支持链式调用

**示例：**
```javascript
const processor = postcss()
  .use(autoprefixer)
  .use(nested)
  .use(cssnano);
```

---

### Root 节点

表示 CSS 文件的根节点，包含所有顶级节点。

**类型：** `root`

**属性：**
- `type` (String): 'root'
- `nodes` (Array): 子节点数组
- `first` (Node): 第一个子节点
- `last` (Node): 最后一个子节点

**方法：**
- `append(node)`: 在末尾添加节点
- `prepend(node)`: 在开头添加节点
- `insertBefore(oldNode, newNode)`: 在指定节点前插入
- `insertAfter(oldNode, newNode)`: 在指定节点后插入
- `removeChild(node)`: 移除子节点
- `removeAll()`: 移除所有子节点
- `walkRules(callback)`: 遍历所有规则
- `walkDecls(callback)`: 遍历所有声明
- `walkAtRules(callback)`: 遍历所有 at-rule

**示例：**
```javascript
const postcss = require('postcss');

const root = postcss.root();
console.log(root.type); // 'root'

// 添加规则
root.append(postcss.rule({ selector: 'a' }));

// 遍历所有规则
root.walkRules(rule => {
  console.log(rule.selector); // 'a'
});
```

---

### Node 节点

所有 AST 节点的基类。

**通用属性：**
- `type` (String): 节点类型
- `parent` (Container): 父节点
- `source` (Object): 源码位置信息
  - `start` (Object): 起始位置 { line, column }
  - `end` (Object): 结束位置 { line, column }
  - `input` (Input): 输入对象

**通用方法：**

#### clone(overrides)

克隆节点。

**示例：**
```javascript
const decl = postcss.decl({ prop: 'color', value: 'red' });
const clone = decl.clone({ value: 'blue' });

console.log(clone.value); // 'blue'
```

#### remove()

从父节点中移除自身。

**示例：**
```javascript
rule.walkDecls(decl => {
  if (decl.prop === 'color') {
    decl.remove(); // 移除所有 color 声明
  }
});
```

#### replaceWith(...nodes)

用新节点替换当前节点。

**示例：**
```javascript
decl.replaceWith(
  postcss.decl({ prop: 'color', value: 'red' }),
  postcss.decl({ prop: 'background', value: 'white' })
);
```

#### toString()

将节点转换为 CSS 字符串。

**示例：**
```javascript
const rule = postcss.rule({ selector: 'a' });
rule.append({ prop: 'color', value: 'blue' });

console.log(rule.toString()); // a { color: blue }
```

#### error(message, options)

创建一个与该节点关联的错误对象。

**示例：**
```javascript
if (decl.value === 'invalid') {
  throw decl.error('Invalid value', { plugin: 'my-plugin' });
}
```

---

### Rule 节点

表示 CSS 规则（选择器 + 声明块）。

**类型：** `rule`

**属性：**
- `selector` (String): CSS 选择器
- `selectors` (Array): 选择器数组（逗号分隔）
- `nodes` (Array): 子节点（Declaration 或 Comment）

**示例：**
```javascript
const rule = postcss.rule({ selector: '.example, .test' });

console.log(rule.selector); // '.example, .test'
console.log(rule.selectors); // ['.example', '.test']

// 添加声明
rule.append({
  prop: 'color',
  value: 'red'
});

// 修改选择器
rule.selector = '.new-example';

console.log(rule.toString());
// .new-example {
//   color: red
// }
```

---

### Declaration 节点

表示 CSS 声明（属性-值对）。

**类型：** `decl`

**属性：**
- `prop` (String): 属性名
- `value` (String): 属性值
- `important` (Boolean): 是否有 !important

**示例：**
```javascript
const decl = postcss.decl({
  prop: 'color',
  value: 'red',
  important: true
});

console.log(decl.prop); // 'color'
console.log(decl.value); // 'red'
console.log(decl.important); // true
console.log(decl.toString()); // color: red !important

// 修改值
decl.value = 'blue';
decl.important = false;
```

---

### AtRule 节点

表示 CSS at-rule（如 @media, @import 等）。

**类型：** `atrule`

**属性：**
- `name` (String): at-rule 名称（不含 @）
- `params` (String): at-rule 参数
- `nodes` (Array): 子节点（如果有代码块）

**示例：**
```javascript
// 创建 @media 规则
const media = postcss.atRule({
  name: 'media',
  params: 'screen and (min-width: 768px)'
});

const rule = postcss.rule({ selector: '.container' });
rule.append({ prop: 'width', value: '960px' });
media.append(rule);

console.log(media.toString());
// @media screen and (min-width: 768px) {
//   .container {
//     width: 960px
//   }
// }

// 创建 @import 规则
const importRule = postcss.atRule({
  name: 'import',
  params: '"normalize.css"'
});

console.log(importRule.toString());
// @import "normalize.css"
```

---

### Comment 节点

表示 CSS 注释。

**类型：** `comment`

**属性：**
- `text` (String): 注释内容（不含 /* */ ）

**示例：**
```javascript
const comment = postcss.comment({ text: 'This is a comment' });

console.log(comment.text); // 'This is a comment'
console.log(comment.toString()); // /* This is a comment */

// 修改注释
comment.text = 'Updated comment';
```

---

## API 使用示例

### 示例 1：解析和遍历 CSS

```javascript
const postcss = require('postcss');

const css = `
  .example {
    color: red;
    font-size: 14px;
  }
  
  @media (min-width: 768px) {
    .example {
      font-size: 16px;
    }
  }
`;

const root = postcss.parse(css);

// 遍历所有规则
root.walkRules(rule => {
  console.log('选择器:', rule.selector);
  
  // 遍历规则中的声明
  rule.walkDecls(decl => {
    console.log(`  ${decl.prop}: ${decl.value}`);
  });
});

// 遍历所有声明（包括嵌套的）
root.walkDecls('font-size', decl => {
  console.log('找到 font-size:', decl.value);
});

// 遍历所有 @media 规则
root.walkAtRules('media', atRule => {
  console.log('@media 参数:', atRule.params);
});
```

### 示例 2：修改 CSS

```javascript
const postcss = require('postcss');

const css = `
  .example {
    color: red;
    font-size: 14px;
  }
`;

const root = postcss.parse(css);

// 修改所有颜色值
root.walkDecls('color', decl => {
  if (decl.value === 'red') {
    decl.value = 'blue';
  }
});

// 添加新声明
root.walkRules(rule => {
  rule.append({
    prop: 'margin',
    value: '0 auto'
  });
});

console.log(root.toString());
// .example {
//   color: blue;
//   font-size: 14px;
//   margin: 0 auto
// }
```

### 示例 3：构建 CSS

```javascript
const postcss = require('postcss');

// 创建根节点
const root = postcss.root();

// 创建规则
const rule = postcss.rule({ selector: '.button' });

// 添加声明
rule.append({ prop: 'padding', value: '10px 20px' });
rule.append({ prop: 'background', value: '#007bff' });
rule.append({ prop: 'color', value: 'white' });
rule.append({ prop: 'border', value: 'none' });

// 添加到根节点
root.append(rule);

// 创建 hover 规则
const hoverRule = postcss.rule({ selector: '.button:hover' });
hoverRule.append({ prop: 'background', value: '#0056b3' });
root.append(hoverRule);

// 创建媒体查询
const media = postcss.atRule({
  name: 'media',
  params: '(max-width: 768px)'
});

const mobileRule = postcss.rule({ selector: '.button' });
mobileRule.append({ prop: 'width', value: '100%' });
media.append(mobileRule);
root.append(media);

console.log(root.toString());
```

### 示例 4：创建插件

```javascript
const postcss = require('postcss');

// 创建一个插件，将所有颜色转换为大写
const uppercaseColors = postcss.plugin('uppercase-colors', () => {
  return (root) => {
    root.walkDecls(decl => {
      if (decl.prop.includes('color')) {
        decl.value = decl.value.toUpperCase();
      }
    });
  };
});

// 使用插件
const css = '.example { color: #fff; background-color: #000; }';

postcss([uppercaseColors()])
  .process(css, { from: undefined })
  .then(result => {
    console.log(result.css);
    // .example { color: #FFF; background-color: #000; }
  });
```

### 示例 5：现代插件 API（PostCSS 8+）

```javascript
// 现代插件不使用 postcss.plugin()
module.exports = (opts = {}) => {
  return {
    postcssPlugin: 'my-plugin',
    
    // 在处理前执行一次
    Once(root, { result }) {
      console.log('开始处理');
    },
    
    // 访问所有规则
    Rule(rule) {
      // 处理规则
    },
    
    // 访问所有声明
    Declaration(decl) {
      if (decl.prop === 'color' && decl.value === 'red') {
        decl.value = 'blue';
      }
    },
    
    // 访问所有 at-rules
    AtRule: {
      // 特定的 at-rule
      media(atRule) {
        console.log('处理 @media:', atRule.params);
      }
    },
    
    // 在处理后执行一次
    OnceExit(root, { result }) {
      console.log('处理完成');
    }
  };
};

module.exports.postcss = true;
```

### 示例 6：异步插件

```javascript
module.exports = (opts = {}) => {
  return {
    postcssPlugin: 'async-plugin',
    
    async Declaration(decl) {
      if (decl.prop === 'background-image') {
        // 异步处理，例如优化图片
        const optimized = await optimizeImage(decl.value);
        decl.value = optimized;
      }
    }
  };
};

module.exports.postcss = true;
```

### 示例 7：错误处理

```javascript
const postcss = require('postcss');

module.exports = (opts = {}) => {
  return {
    postcssPlugin: 'validator',
    
    Declaration(decl) {
      // 检查无效的属性值
      if (decl.prop === 'z-index' && decl.value === '999999') {
        throw decl.error(
          'z-index 值过大',
          { 
            plugin: 'validator',
            word: decl.value 
          }
        );
      }
      
      // 或者发出警告
      if (decl.prop === 'float' && decl.value !== 'none') {
        decl.warn(
          result,
          '不推荐使用 float，建议使用 flexbox'
        );
      }
    }
  };
};

module.exports.postcss = true;
```

### 示例 8：使用 Source Map

```javascript
const postcss = require('postcss');
const fs = require('fs');

const css = fs.readFileSync('input.css', 'utf8');

postcss([autoprefixer])
  .process(css, {
    from: 'input.css',
    to: 'output.css',
    map: { 
      inline: false,  // 不内联到 CSS 中
      annotation: true  // 添加注释指向 map 文件
    }
  })
  .then(result => {
    // 写入 CSS 文件
    fs.writeFileSync('output.css', result.css);
    
    // 写入 Source Map
    if (result.map) {
      fs.writeFileSync('output.css.map', result.map.toString());
    }
  });
```

---

## 插件开发

### 插件结构

PostCSS 8+ 推荐使用函数式插件 API：

```javascript
module.exports = (opts = {}) => {
  // 插件初始化，处理选项
  
  return {
    postcssPlugin: '插件名称',
    
    // 插件逻辑
    prepare(result) {
      // 可选：在处理前准备共享状态
      return {
        // 返回访问者对象
      };
    }
  };
};

// 标记为 PostCSS 插件
module.exports.postcss = true;
```

### 访问者模式（Visitor Pattern）

PostCSS 支持以下访问者钩子：

- `Once`: 在开始处理时执行一次
- `OnceExit`: 在处理完成时执行一次
- `Root`: 访问根节点
- `RootExit`: 离开根节点时
- `Rule`: 访问规则节点
- `RuleExit`: 离开规则节点时
- `AtRule`: 访问所有 at-rule
- `AtRuleExit`: 离开 at-rule 时
- `Declaration`: 访问声明节点
- `DeclarationExit`: 离开声明节点时
- `Comment`: 访问注释节点
- `CommentExit`: 离开注释节点时

### 插件示例：添加浏览器前缀

```javascript
module.exports = (opts = {}) => {
  const prefixes = opts.prefixes || ['-webkit-', '-moz-', '-ms-'];
  const properties = opts.properties || ['transform', 'transition'];
  
  return {
    postcssPlugin: 'simple-prefixer',
    
    Declaration(decl) {
      // 只处理指定的属性
      if (!properties.includes(decl.prop)) {
        return;
      }
      
      // 为每个前缀创建新声明
      prefixes.forEach(prefix => {
        // 在当前声明之前插入
        decl.cloneBefore({
          prop: prefix + decl.prop
        });
      });
    }
  };
};

module.exports.postcss = true;
```

### 最佳实践

1. **性能优化**
   - 只遍历需要的节点类型
   - 使用特定的 walker 方法（walkDecls, walkRules 等）
   - 避免不必要的字符串操作

2. **错误处理**
   - 使用 `node.error()` 创建带位置信息的错误
   - 使用 `node.warn()` 发出警告而不中断处理
   - 提供清晰的错误消息

3. **测试**
   - 为插件编写单元测试
   - 测试边界情况和错误条件
   - 使用 PostCSS 的测试工具

4. **文档**
   - 提供清晰的 README
   - 说明插件选项
   - 提供使用示例

---

## 相关资源

- [PostCSS 官方网站](https://postcss.org/)
- [PostCSS API 文档](https://postcss.org/api/)
- [PostCSS 插件列表](https://github.com/postcss/postcss/blob/main/docs/plugins.md)
- [插件开发指南](https://github.com/postcss/postcss/blob/main/docs/writing-a-plugin.md)
- [AST 浏览器](https://astexplorer.net/#/2uBU1BLuJ1)
- [PostCSS GitHub](https://github.com/postcss/postcss)

---

## 总结

PostCSS 是一个强大而灵活的 CSS 处理工具：

1. **核心能力**：将 CSS 解析为 AST，通过插件转换，再生成 CSS
2. **主要 API**：parse, stringify, Processor, Node 类型（Root, Rule, Declaration, AtRule, Comment）
3. **插件系统**：基于访问者模式的现代插件 API
4. **应用场景**：自动添加前缀、代码检查、转换未来语法、代码优化等

通过理解和使用这些核心 API，你可以开发强大的 CSS 处理工具和插件。
