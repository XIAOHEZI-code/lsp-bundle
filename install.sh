#!/usr/bin/env bash
# ============================================================
# lsp-bundle install.sh — 一键安装 20+ LSP 语言服务器
# 编辑器无关，所有工具安装到 ~/.local/bin，无需 sudo
# ============================================================
set -euo pipefail

INSTALL_DIR="${HOME}/.local/bin"
NPM_GLOBAL_DIR="${HOME}/.npm-global"
TMP_DIR=""
SUCCESS_COUNT=0
SKIP_COUNT=0
FAIL_COUNT=0
TOTAL_COUNT=0

# ------------------------------------------------------------------
# 早期退出：--help
# ------------------------------------------------------------------
if [[ "${1:-}" == "--help" ]] || [[ "${1:-}" == "-h" ]]; then
  cat <<EOF
lsp-bundle install.sh — 一键安装 20+ LSP 语言服务器

用法:
  ./install.sh           安装所有 LSP 语言服务器到 ~/.local/bin
  ./install.sh --help    显示本帮助信息

环境要求:
  node / npm   用于安装基于 Node.js 的 LSP 服务器
  python3/pip  用于安装基于 Python 的 LSP 服务器
  go           可选，用于源码编译安装 gopls
  curl         用于下载预编译二进制文件

所有工具安装到 ${INSTALL_DIR}，无需 root 权限。
安装脚本可重复执行，已安装的项会自动跳过。
EOF
  exit 0
fi

# ------------------------------------------------------------------
# 清理函数
# ------------------------------------------------------------------
cleanup() {
  if [[ -n "${TMP_DIR}" ]] && [[ -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

# ------------------------------------------------------------------
# 平台检测（解析后内部使用规范名称）
# ------------------------------------------------------------------
detect_platform() {
  local os
  local arch

  case "$(uname -s)" in
    Linux)  os="linux" ;;
    Darwin) os="darwin" ;;
    *)
      echo "错误：不支持的操作系统 $(uname -s)" >&2
      exit 1
      ;;
  esac

  case "$(uname -m)" in
    x86_64|amd64) arch="x64" ;;
    aarch64|arm64) arch="arm64" ;;
    *)
      echo "错误：不支持的架构 $(uname -m)" >&2
      exit 1
      ;;
  esac

  OS="${os}"
  ARCH="${arch}"
}

# ------------------------------------------------------------------
# 获取 GitHub 最新 release 版本号
# ------------------------------------------------------------------
get_latest_release() {
  local repo="$1"
  local tag
  tag=$(curl -fsS "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null \
    | grep -o '"tag_name": *"[^"]*"' \
    | grep -o '[^"]*"$' \
    | tr -d '"')
  if [[ -z "${tag}" ]]; then
    echo ""
    return 1
  fi
  # 去掉前导 v（如果有）
  echo "${tag#v}"
}

# ------------------------------------------------------------------
# 下载文件（curl 优先，wget 备用）
# ------------------------------------------------------------------
download() {
  local url="$1"
  local output="$2"
  if command -v curl &>/dev/null; then
    curl -fsSL -o "${output}" "${url}"
  elif command -v wget &>/dev/null; then
    wget -q -O "${output}" "${url}"
  else
    echo "  错误：需要 curl 或 wget 来下载文件" >&2
    return 1
  fi
}

# ------------------------------------------------------------------
# 检查二进制是否已安装
# ------------------------------------------------------------------
is_installed() {
  local name="$1"
  command -v "${name}" &>/dev/null
}

# ------------------------------------------------------------------
# 通过 npm 安装包（全局 + 用户目录），幂等
# ------------------------------------------------------------------
install_npm_package() {
  local pkg_name="$1"
  local bin_name="${2:-${pkg_name}}"

  TOTAL_COUNT=$((TOTAL_COUNT + 1))

  if is_installed "${bin_name}"; then
    echo "  [跳过] ${pkg_name}（已安装）"
    SKIP_COUNT=$((SKIP_COUNT + 1))
    return 0
  fi

  echo "  [安装] ${pkg_name}（npm）..."
  if npm install -g "${pkg_name}" --prefix "${NPM_GLOBAL_DIR}" --quiet; then
    echo "    ✓ 完成"
    SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    return 0
  else
    echo "    ✗ 失败"
    FAIL_COUNT=$((FAIL_COUNT + 1))
    return 1
  fi
}

# ------------------------------------------------------------------
# 通过 pip 安装包（用户目录），幂等
# ------------------------------------------------------------------
install_pip_package() {
  local pkg_name="$1"
  local bin_name="${2:-${pkg_name}}"

  TOTAL_COUNT=$((TOTAL_COUNT + 1))

  if is_installed "${bin_name}"; then
    echo "  [跳过] ${pkg_name}（已安装）"
    SKIP_COUNT=$((SKIP_COUNT + 1))
    return 0
  fi

  echo "  [安装] ${pkg_name}（pip）..."
  if pip install --user --quiet "${pkg_name}" 2>&1; then
    echo "    ✓ 完成"
    SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    return 0
  else
    echo "    ✗ 失败"
    FAIL_COUNT=$((FAIL_COUNT + 1))
    return 1
  fi
}

# ------------------------------------------------------------------
# 下载预编译二进制并安装
# 参数：显示名称、安装后的二进制名、下载URL、归档类型(tar.gz|zip|gz|raw)
# ------------------------------------------------------------------
install_binary() {
  local display_name="$1"
  local bin_name="$2"
  local url="$3"
  local archive_type="$4"

  TOTAL_COUNT=$((TOTAL_COUNT + 1))

  if is_installed "${bin_name}"; then
    echo "  [跳过] ${display_name}（已安装）"
    SKIP_COUNT=$((SKIP_COUNT + 1))
    return 0
  fi

  echo "  [安装] ${display_name}（二进制下载）..."
  mkdir -p "${TMP_DIR}/${bin_name}"

  local archive_path="${TMP_DIR}/${bin_name}/archive"

  if ! download "${url}" "${archive_path}"; then
    echo "    ✗ 下载失败: ${url}"
    FAIL_COUNT=$((FAIL_COUNT + 1))
    return 1
  fi

  case "${archive_type}" in
    tar.gz)
      tar -xzf "${archive_path}" -C "${TMP_DIR}/${bin_name}" 2>/dev/null
      ;;
    zip)
      unzip -qo "${archive_path}" -d "${TMP_DIR}/${bin_name}" 2>/dev/null
      ;;
    gz)
      gunzip -c "${archive_path}" > "${INSTALL_DIR}/${bin_name}"
      chmod +x "${INSTALL_DIR}/${bin_name}"
      echo "    ✓ 完成"
      SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
      return 0
      ;;
    raw)
      cp "${archive_path}" "${INSTALL_DIR}/${bin_name}"
      chmod +x "${INSTALL_DIR}/${bin_name}"
      echo "    ✓ 完成"
      SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
      return 0
      ;;
    *)
      echo "    ✗ 不支持的归档类型: ${archive_type}"
      FAIL_COUNT=$((FAIL_COUNT + 1))
      return 1
      ;;
  esac

  # 查找并安装二进制文件到 INSTALL_DIR
  local found
  found=$(find "${TMP_DIR}/${bin_name}" -type f -name "${bin_name}" -executable 2>/dev/null | head -1)
  if [[ -z "${found}" ]]; then
    # 某些包可能不带可执行位，再试一次不检查可执行位
    found=$(find "${TMP_DIR}/${bin_name}" -type f -name "${bin_name}" 2>/dev/null | head -1)
  fi
  if [[ -z "${found}" ]]; then
    echo "    ✗ 在归档中找不到 ${bin_name} 可执行文件"
    FAIL_COUNT=$((FAIL_COUNT + 1))
    return 1
  fi

  cp "${found}" "${INSTALL_DIR}/${bin_name}"
  chmod +x "${INSTALL_DIR}/${bin_name}"
  echo "    ✓ 完成"
  SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
  return 0
}

# ------------------------------------------------------------------
# PATH 设置
# ------------------------------------------------------------------
setup_path() {
  local path_line='export PATH="'"${INSTALL_DIR}"':'"${NPM_GLOBAL_DIR}"'/bin:${HOME}/.local/share/pipx/venvs:${PATH}"'

  for rc_file in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
    if [[ -f "${rc_file}" ]]; then
      if ! grep -q '\.local/bin' "${rc_file}" 2>/dev/null; then
        echo "" >> "${rc_file}"
        echo "# lsp-bundle: 语言服务器路径" >> "${rc_file}"
        echo "${path_line}" >> "${rc_file}"
        echo "  PATH 已添加到 ${rc_file}"
      fi
    fi
  done

  # 确保当前会话也有正确的 PATH
  export PATH="${INSTALL_DIR}:${NPM_GLOBAL_DIR}/bin:${HOME}/.local/share/pipx/venvs:${PATH}"
}

# ------------------------------------------------------------------
# 安装汇总
# ------------------------------------------------------------------
print_summary() {
  echo ""
  echo "=============================================="
  echo "  安装汇总"
  echo "=============================================="
  echo "  总计: ${TOTAL_COUNT}  成功: ${SUCCESS_COUNT}  跳过: ${SKIP_COUNT}  失败: ${FAIL_COUNT}"
  echo ""

  if [[ ${FAIL_COUNT} -gt 0 ]]; then
    echo "  部分安装失败。请检查上方的错误信息。"
    echo "  可以重新运行 install.sh 重试安装。"
  else
    echo "  全部 LSP 服务器安装就绪！"
  fi

  echo ""
  echo "  提示：如果命令找不到，请执行："
  echo "    source ~/.bashrc   # 或 source ~/.zshrc"
}

# ==================================================================
# 主流程
# ==================================================================
main() {
  echo "=============================================="
  echo "  lsp-bundle — LSP 语言服务器合辑安装器"
  echo "=============================================="
  echo ""

  # 1. 平台检测
  detect_platform
  echo "  平台: ${OS}/${ARCH}"
  echo ""

  # 2. 创建目录并提前加入 PATH（确保幂等检查能找到已安装的包）
  mkdir -p "${INSTALL_DIR}"
  mkdir -p "${NPM_GLOBAL_DIR}/bin"
  export PATH="${INSTALL_DIR}:${NPM_GLOBAL_DIR}/bin:${HOME}/.local/share/pipx/venvs:${PATH}"
  TMP_DIR=$(mktemp -d "/tmp/lsp-bundle.XXXXXX")

  # 3. 检查前置条件
  echo "── 检查前置条件 ──"

  local missing_prereqs=()

  if ! command -v node &>/dev/null; then
    missing_prereqs+=("node")
  else
    echo "  ✓ node $(node --version)"
  fi

  if ! command -v npm &>/dev/null; then
    missing_prereqs+=("npm")
  else
    echo "  ✓ npm $(npm --version)"
  fi

  if ! command -v python3 &>/dev/null; then
    missing_prereqs+=("python3")
  else
    echo "  ✓ python3 $(python3 --version 2>&1)"
  fi

  if ! command -v pip &>/dev/null && ! command -v pip3 &>/dev/null; then
    missing_prereqs+=("pip")
  else
    if command -v pip3 &>/dev/null; then
      echo "  ✓ pip3 $(pip3 --version 2>&1 | head -1)"
    else
      echo "  ✓ pip $(pip --version 2>&1 | head -1)"
    fi
  fi

  if ! command -v curl &>/dev/null && ! command -v wget &>/dev/null; then
    missing_prereqs+=("curl 或 wget")
  else
    if command -v curl &>/dev/null; then
      echo "  ✓ curl"
    else
      echo "  ✓ wget"
    fi
  fi

  if [[ ${#missing_prereqs[@]} -gt 0 ]]; then
    echo ""
    echo "  错误：缺少必要工具: ${missing_prereqs[*]}" >&2
    echo "  请先安装缺失的工具后重新运行。" >&2
    exit 1
  fi

  echo ""

  # 4. npm 全局安装的 LSP
  echo "── 安装 npm 语言服务器 ──"
  install_npm_package "pyright"              "pyright"
  install_npm_package "bash-language-server" "bash-language-server"
  install_npm_package "yaml-language-server" "yaml-language-server"
  install_npm_package "typescript"           "tsc"
  install_npm_package "typescript-language-server" "typescript-language-server"
  install_npm_package "vscode-langservers-extracted" "vscode-html-language-server"
  install_npm_package "dockerfile-language-server-nodejs" "docker-langserver"
  install_npm_package "@graphql-language-service/cli" "graphql-language-service"
  install_npm_package "@tailwindcss/language-server" "tailwindcss-language-server"
  install_npm_package "diagnostic-languageserver" "diagnostic-languageserver"
  install_npm_package "vim-language-server" "vim-language-server"
  install_npm_package "@ansible/ansible-language-server" "ansible-language-server"
  echo ""

  # 5. pip 安装的 LSP
  echo "── 安装 pip 语言服务器 ──"
  install_pip_package "python-lsp-server"    "pylsp"
  install_pip_package "cmake-language-server" "cmake-language-server"
  echo ""

  # 6. 预编译二进制下载
  echo "── 下载预编译二进制 ──"

  # --- lua-language-server ---
  local lua_ver
  lua_ver=$(get_latest_release "LuaLS/lua-language-server" || echo "")
  if [[ -n "${lua_ver}" ]]; then
    local lua_url="https://github.com/LuaLS/lua-language-server/releases/download/${lua_ver}/lua-language-server-${lua_ver}-${OS}-${ARCH/x64/x64}.tar.gz"
    install_binary "lua-language-server" "lua-language-server" "${lua_url}" "tar.gz"
  else
    TOTAL_COUNT=$((TOTAL_COUNT + 1))
    echo "  [失败] lua-language-server（获取版本信息失败）"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi

  # --- rust-analyzer ---
  local rust_target
  case "${OS}/${ARCH}" in
    linux/x64)   rust_target="x86_64-unknown-linux-gnu" ;;
    linux/arm64) rust_target="aarch64-unknown-linux-gnu" ;;
    darwin/x64)  rust_target="x86_64-apple-darwin" ;;
    darwin/arm64) rust_target="aarch64-apple-darwin" ;;
  esac
  install_binary "rust-analyzer" "rust-analyzer" \
    "https://github.com/rust-lang/rust-analyzer/releases/latest/download/rust-analyzer-${rust_target}.gz" "gz"

  # --- marksman ---
  local marksman_arch
  case "${OS}/${ARCH}" in
    linux/x64)    marksman_arch="linux-x64" ;;
    linux/arm64)  marksman_arch="linux-arm64" ;;
    darwin/x64)   marksman_arch="macos-x64" ;;
    darwin/arm64) marksman_arch="macos-arm64" ;;
  esac
  install_binary "marksman" "marksman" \
    "https://github.com/artempyanykh/marksman/releases/latest/download/marksman-${marksman_arch}" "raw"

  # --- terraform-ls ---
  local tf_os_arch
  case "${OS}/${ARCH}" in
    linux/x64)    tf_os_arch="linux_amd64" ;;
    linux/arm64)  tf_os_arch="linux_arm64" ;;
    darwin/x64)   tf_os_arch="darwin_amd64" ;;
    darwin/arm64) tf_os_arch="darwin_arm64" ;;
  esac
  install_binary "terraform-ls" "terraform-ls" \
    "https://releases.hashicorp.com/terraform-ls/0.37.0/terraform-ls_0.37.0_${tf_os_arch}.zip" "zip"

  # --- taplo ---
  local taplo_target
  case "${OS}/${ARCH}" in
    linux/x64)    taplo_target="linux-x86_64" ;;
    linux/arm64)  taplo_target="linux-aarch64" ;;
    darwin/x64)   taplo_target="darwin-x86_64" ;;
    darwin/arm64) taplo_target="darwin-aarch64" ;;
  esac
  install_binary "taplo" "taplo" \
    "https://github.com/tamasfe/taplo/releases/latest/download/taplo-full-${taplo_target}.gz" "gz"

  # --- sqls ---
  local sqls_arch
  case "${ARCH}" in
    x64)   sqls_arch="amd64" ;;
    arm64) sqls_arch="arm64" ;;
  esac
  install_binary "sqls" "sqls" \
    "https://github.com/sqls-server/sqls/releases/latest/download/sqls_0.2.45_linux_${sqls_arch}.tar.gz" "tar.gz"

  # --- gopls (二进制下载，go install 作为备用) ---
  local gopls_ver
  gopls_ver=$(get_latest_release "golang/tools" || echo "")
  if [[ -n "${gopls_ver}" ]]; then
    # golang/tools 的 tag 格式是 gopls/vX.Y.Z，需要提取版本号
    gopls_ver="${gopls_ver#gopls/}"
    local gopls_os_arch
    case "${OS}/${ARCH}" in
      linux/x64)    gopls_os_arch="linux_amd64" ;;
      linux/arm64)  gopls_os_arch="linux_arm64" ;;
      darwin/x64)   gopls_os_arch="darwin_amd64" ;;
      darwin/arm64) gopls_os_arch="darwin_arm64" ;;
    esac
    install_binary "gopls" "gopls" \
      "https://github.com/golang/tools/releases/download/gopls%2Fv${gopls_ver}/gopls_${gopls_ver}_${gopls_os_arch}.zip" "zip"
  else
    TOTAL_COUNT=$((TOTAL_COUNT + 1))
    echo "  [失败] gopls（获取版本信息失败）"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi

  echo ""

  # 7. 如果 go 可用，用 go install 安装/更新 gopls（备用方案）
  if command -v go &>/dev/null; then
    echo "── Go 工具链安装 ──"
    echo "  检测到 Go，尝试用 go install 安装 gopls（备用）..."
    if is_installed "gopls"; then
      echo "  [跳过] gopls（已安装）"
    else
      if go install golang.org/x/tools/gopls@latest 2>&1; then
        echo "    ✓ gopls 安装完成（go install）"
      else
        echo "    ✗ gopls go install 失败（二进制下载版本可能已可用）"
      fi
    fi
    echo ""
  fi

  # 8. PATH 设置
  echo "── 配置 PATH ──"
  setup_path
  echo ""

  # 9. 打印汇总
  print_summary
}

main "$@"
