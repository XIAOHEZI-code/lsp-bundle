# LSP 语言服务器合辑

编辑器无关的 LSP 语言服务器整合方案，一条命令安装 20+ 语言支持。

## LSP 对 AI Agent 的意义

* 代码智能的基础设施 —— LSP 为 AI Agent 提供了精确的代码理解能力，包括符号解析、类型推断、引用查找
* 增强上下文感知 —— Agent 通过 LSP 可以跳转到函数定义、查找所有调用点、获取类型信息，远超纯文本检索
* 实时诊断反馈 —— Agent 在生成代码后能立即获得编译/静态检查结果，形成闭环验证
* 跨语言统一接口 —— 无论面对 Python、Go、Rust 还是 TypeScript，Agent 通过同一套协议与各语言交互

## LSP 工作原理

* 客户端-服务端架构 —— 编辑器/Agent 作为客户端，通过 JSON-RPC 2.0 协议与语言服务器通信
* 标准输入输出通信 —— 客户端启动语言服务器子进程，通过 stdin/stdout 管道交换 JSON 消息
* 核心协议能力 —— 代码补全（completion）、跳转定义（definition）、查找引用（references）、悬停提示（hover）、诊断信息（diagnostics）、代码格式化（formatting）、重命名（rename）
* 事件驱动模型 —— 服务器根据文档变更事件增量分析，只重新计算受影响的部分

## 为什么我们需要 LSP

* 消除 O(n×m) 的重复劳动 —— 在 LSP 出现之前，每种语言需要为每种编辑器单独写插件。LSP 将复杂度从 O(n×m) 降至 O(n+m)
* 编辑器选择自由 —— 开发者可以选择任何支持 LSP 的编辑器，同时享有同等级别的语言智能支持
* 语言工具一次开发 —— 语言开发者只需维护一个 LSP 服务器，所有编辑器直接受益
* 生态标准化 —— 统一的协议推动了语言工具链的繁荣，pyright、rust-analyzer、gopls 等已成为各自语言的事实标准

## 已收录的 LSP 服务器

### Python
* [pyright](https://github.com/microsoft/pyright) — Microsoft 开发的 Python 静态类型检查器，速度快、内存占用低
* [python-lsp-server](https://github.com/python-lsp/python-lsp-server) — Spyder 团队维护的 Python LSP，插件化架构

### TypeScript / JavaScript
* [typescript-language-server](https://github.com/typescript-language-server/typescript-language-server) — TypeScript 与 JavaScript 的语言服务器
* [vtsls](https://github.com/yioneko/vtsls) — 轻量级 TypeScript LSP 封装

### Bash
* [bash-language-server](https://github.com/bash-lsp/bash-language-server) — Shell 脚本的语法提示与诊断

### YAML
* [yaml-language-server](https://github.com/redhat-developer/yaml-language-server) — Red Hat 开发的 YAML 语言服务器

### JSON
* [vscode-json-languageserver](https://github.com/microsoft/vscode-languageserver-node) — JSON 模式验证与补全

### HTML / CSS
* [vscode-html-languageserver](https://github.com/microsoft/vscode-languageserver-node) — HTML 智能补全与诊断
* [vscode-css-languageserver](https://github.com/microsoft/vscode-languageserver-node) — CSS 智能补全与诊断

### Markdown
* [marksman](https://github.com/artempyanykh/marksman) — Markdown 文档的语言服务器，支持 wiki 链接与引用跳转

### Docker
* [dockerfile-language-server](https://github.com/rcjsuen/dockerfile-language-server) — Dockerfile 语法检查与补全

### Lua
* [lua-language-server](https://github.com/LuaLS/lua-language-server) — Lua 语言服务器，支持类型注解与多文件分析

### Go
* [gopls](https://github.com/golang/tools/tree/master/gopls) — Go 官方语言服务器

### Rust
* [rust-analyzer](https://github.com/rust-lang/rust-analyzer) — Rust 语言的事实标准 LSP 实现

### GraphQL
* [graphql-language-service-cli](https://github.com/graphql/graphql-language-service) — GraphQL 语法支持

### Tailwind CSS
* [tailwindcss-language-server](https://github.com/tailwindlabs/tailwindcss-intellisense) — Tailwind CSS 类名补全与提示

### Ansible
* [ansible-language-server](https://github.com/ansible/ansible-language-server) — Ansible Playbook 语法支持

### Terraform
* [terraform-ls](https://github.com/hashicorp/terraform-ls) — HashiCorp 官方 Terraform 语言服务器

### CMake
* [cmake-language-server](https://github.com/regen100/cmake-language-server) — CMake 脚本语言支持

### TOML
* [taplo](https://github.com/tamasfe/taplo) — TOML 配置文件的格式化与验证工具

### SQL
* [sqls](https://github.com/sqls-server/sqls) — SQL 语言服务器

### VimScript
* [vim-language-server](https://github.com/iamcco/vim-language-server) — Vim 脚本语言支持

## 使用方法

* [一键安装](./install.sh) — 执行 install.sh 自动安装所有 LSP 语言服务器
  注意：**安装过程无需 sudo，所有工具安装到用户目录下**

## 致谢

本项目仅做**整合收录**，所有 LSP 服务器版权归原作者所有。请访问上方各仓库链接了解更多。
