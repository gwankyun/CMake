# build_doc.ps1 —— 构建 CMake 文档
#
# presets 文档（Help/manual/presets/ 下的 *-properties.rst 与 schema.json）
# 由 Utilities/Scripts/regenerate-presets.py 生成，其真实输入有三个：
#   1. Help/manual/presets/schema.yaml          —— schema 与文档描述的单一事实来源
#   2. Utilities/Scripts/regenerate-presets.py  —— 生成脚本（含 WARNING/ERROR 描述模板）
#   3. Source/cmDiagnostics.h                   —— 诊断表（warnings/errors 的自动条目）
#
# 策略：对三个输入计算 SHA256 哈希，与上次成功再生时保存的哈希清单对比；
# 只要有任一输入内容变化（或首次运行、清单缺失），才重新生成。
# 再生失败时不更新哈希清单，下次构建会自动重试。
# 时间戳法在 git pull / checkout 后可能误报（mtime 变而内容未变），哈希法无此问题。

$current = $PWD
$build = Join-Path $current "build"

# 确保 build 目录存在（首次运行或被清理过的情况）
New-Item -ItemType Directory -Force -Path $build | Out-Null

# 哈希清单快照：每行 "<SHA256>  <文件名>"，与 Get-FileHash 的 OutputFormat 一致
$stampFile = Join-Path $build "presets-inputs.sha256"

# presets 文档的三个输入源（相对仓库根，转成绝对路径）
$sources = @(
    "Help/manual/presets/schema.yaml",
    "Utilities/Scripts/regenerate-presets.py",
    "Source/cmDiagnostics.h"
) | ForEach-Object { Join-Path $current $_ }

# 计算各输入的当前哈希清单
$curHashes = ($sources | ForEach-Object {
    "{0}  {1}" -f (Get-FileHash $_ -Algorithm SHA256).Hash, (Split-Path $_ -Leaf)
}) -join "`n"

# 读取上次记录的哈希清单；首次运行（文件不存在）为空串，必然触发一次再生。
# TrimEnd() 归一化 Set-Content 追加的行尾换行，避免比较误判。
$oldHashes = if (Test-Path $stampFile) { (Get-Content $stampFile -Raw).TrimEnd() } else { "" }

if ($curHashes -ne $oldHashes) {
    # 输入有变化：重新生成 presets 文档。
    # 用绝对路径调用，无需 Set-Location——脚本的 WORKSPACE 按自身位置定位，
    # 在任意工作目录下运行都能找到仓库根。
    py (Join-Path $current "Utilities/Scripts/regenerate-presets.py")
    if ($LASTEXITCODE -ne 0) {
        throw "regenerate-presets.py 执行失败；哈希清单未更新，下次构建将重试。"
    }

    # 仅在再生成功后写入新哈希清单，防止失败后误跳过
    $curHashes | Set-Content $stampFile
}
else {
    Write-Host "presets 输入未变化，跳过重新生成。"
}

# 构建文档
cmake --build --preset msvc
