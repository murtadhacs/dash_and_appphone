# يبني نسخة الويب وينسخها إلى deploy/railway/site جاهزة للرفع.
#   powershell -File deploy/railway/prepare.ps1
$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot/../.."
Push-Location $root
try {
    flutter build web --dart-define=API_BASE_URL= --no-wasm-dry-run
    $site = Join-Path $PSScriptRoot 'site'
    # site/downloads (صفحة تحميل تطبيق ولي الأمر وملف APK) ليست من بناء Flutter: تبقى كما هي.
    if (Test-Path $site) {
        Get-ChildItem $site -Force | Where-Object { $_.Name -ne 'downloads' } | Remove-Item -Recurse -Force
    } else {
        New-Item -ItemType Directory $site | Out-Null
    }
    # -Force ليشمل الملفات المخفية مثل .last_build_id
    Get-ChildItem build/web -Force | Copy-Item -Destination $site -Recurse -Force
    Write-Host "جاهز: deploy/railway/site"
} finally {
    Pop-Location
}
