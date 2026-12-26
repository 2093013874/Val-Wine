#!/usr/bin/env bash
# ==============================================================================
# Val-Wine.app 原生 SwiftUI 启动器构建与打包脚本
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_APP="${OUTPUT_APP:-$SCRIPT_DIR/.build/Val-Wine.app}"
BUILD_CONFIG="release"
EMBED_RUNTIME=""
BACKGROUND_IMG=""

usage() {
    cat <<EOF
用法: ./build_app.sh [选项]
  --debug                     使用 debug 配置构建（默认 release）
  --output <path>             指定输出 .app 路径（默认: .build/Val-Wine.app）
  --embed-runtime <dir>       将指定的 ARM64EC Wine runtime 目录嵌入 Contents/Resources/runtime
  --background <file>         将指定的海报背景图 (.png/.jpg) 嵌入 Contents/Resources/background.<ext>
  -h, --help                  显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --debug)
            BUILD_CONFIG="debug"
            shift
            ;;
        --output)
            OUTPUT_APP="$2"
            shift 2
            ;;
        --embed-runtime)
            EMBED_RUNTIME="$2"
            shift 2
            ;;
        --background)
            BACKGROUND_IMG="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "未知参数: $1" >&2
            usage
            exit 1
            ;;
    esac
done

echo "==> [1/4] 编译 Val-Wine ($BUILD_CONFIG)..."
cd "$SCRIPT_DIR"
swift build -c "$BUILD_CONFIG"

BIN_DIR="$(swift build -c "$BUILD_CONFIG" --show-bin-path)"
EXEC_BIN="$BIN_DIR/Val-Wine"
if [[ ! -x "$EXEC_BIN" ]]; then
    echo "错误: 未找到编译产物 $EXEC_BIN" >&2
    exit 1
fi

echo "==> [2/4] 组装标准 macOS App Bundle: $OUTPUT_APP"
rm -rf "$OUTPUT_APP"
mkdir -p "$OUTPUT_APP/Contents/MacOS"
mkdir -p "$OUTPUT_APP/Contents/Resources"

cp -f "$EXEC_BIN" "$OUTPUT_APP/Contents/MacOS/Val-Wine"
chmod +x "$OUTPUT_APP/Contents/MacOS/Val-Wine"
cp -f "$SCRIPT_DIR/Resources/Info.plist" "$OUTPUT_APP/Contents/Info.plist"
printf 'APPL????' > "$OUTPUT_APP/Contents/PkgInfo"

# 预留背景图替换位：优先 --background，其次检测 Resources/background.{png,jpg,jpeg}
if [[ -n "$BACKGROUND_IMG" ]]; then
    if [[ ! -f "$BACKGROUND_IMG" ]]; then
        echo "错误: 找不到背景图文件 $BACKGROUND_IMG" >&2
        exit 1
    fi
    ext="${BACKGROUND_IMG##*.}"
    ext_lower="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
    cp -f "$BACKGROUND_IMG" "$OUTPUT_APP/Contents/Resources/background.$ext_lower"
    echo "    已嵌入背景图: Resources/background.$ext_lower"
else
    for ext in png jpg jpeg; do
        if [[ -f "$SCRIPT_DIR/Resources/background.$ext" ]]; then
            cp -f "$SCRIPT_DIR/Resources/background.$ext" "$OUTPUT_APP/Contents/Resources/background.$ext"
            echo "    已自动拷贝背景图: Resources/background.$ext"
            break
        fi
    done
fi

# 预留图标位与交流群二维码资源
if [[ -f "$SCRIPT_DIR/Resources/AppIcon.icns" ]]; then
    cp -f "$SCRIPT_DIR/Resources/AppIcon.icns" "$OUTPUT_APP/Contents/Resources/AppIcon.icns"
fi
if [[ -f "$SCRIPT_DIR/Resources/qq-group-qr.png" ]]; then
    cp -f "$SCRIPT_DIR/Resources/qq-group-qr.png" "$OUTPUT_APP/Contents/Resources/qq-group-qr.png"
fi

# 可选嵌入 ARM64EC Wine 运行时（默认留空槽，支持开发期自动定位或随时嵌入）
if [[ -n "$EMBED_RUNTIME" ]]; then
    if [[ ! -x "$EMBED_RUNTIME/bin/wine" ]]; then
        echo "错误: 指定 runtime 目录缺少可执行 bin/wine: $EMBED_RUNTIME" >&2
        exit 1
    fi
    echo "==> [3/4] 嵌入完整 ARM64EC Wine + cross86 + DXMT 运行时至 Contents/Resources/runtime..."
    cp -c -a "$EMBED_RUNTIME" "$OUTPUT_APP/Contents/Resources/runtime" 2>/dev/null || rsync -a "$EMBED_RUNTIME/" "$OUTPUT_APP/Contents/Resources/runtime/"
else
    echo "==> [3/4] 跳过 runtime 嵌入（预留 Contents/Resources/runtime/ 槽位，运行时优先读取该目录，否则兜底 VAL_WINE_RUNTIME 或开发期路径）"
fi

echo "==> [4/4] 执行 Ad-Hoc 签名与校验..."
ENTITLEMENTS_FILE="$SCRIPT_DIR/Resources/Val-Wine.entitlements"
if [[ -f "$ENTITLEMENTS_FILE" ]]; then
    codesign --force --entitlements "$ENTITLEMENTS_FILE" --sign - "$OUTPUT_APP/Contents/MacOS/Val-Wine"
    codesign --force --entitlements "$ENTITLEMENTS_FILE" --sign - "$OUTPUT_APP"
else
    codesign --force --sign - "$OUTPUT_APP/Contents/MacOS/Val-Wine"
    codesign --force --sign - "$OUTPUT_APP"
fi
codesign -v "$OUTPUT_APP"

echo ""
echo "✅ 打包完成: $OUTPUT_APP"
echo "   可执行文件: $(du -h "$OUTPUT_APP/Contents/MacOS/Val-Wine" | awk '{print $1}')"
echo "   自定义背景图替换位: $OUTPUT_APP/Contents/Resources/background.png"
echo "   独立运行时嵌入位:   $OUTPUT_APP/Contents/Resources/runtime/"
