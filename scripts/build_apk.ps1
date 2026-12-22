param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("staging", "prod")]
    [string]$Env,

    [ValidateSet("apk", "appbundle")]
    [string]$Format = "apk"
)

$ErrorActionPreference = "Stop"
$envFile = "env/$Env.json"

Write-Host "==> Building Android $Format (flavor: $Env) using $envFile..." -ForegroundColor Cyan
flutter.bat build $Format --release --flavor $Env --target-platform android-arm,android-arm64 --dart-define-from-file=$envFile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "==> Build Android $Format ($Env) selesai!" -ForegroundColor Green
