param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("staging", "prod")]
    [string]$Env
)

$ErrorActionPreference = "Stop"
$envFile = "env/$Env.json"

Write-Host "==> Building Flutter Web ($Env) using $envFile..." -ForegroundColor Cyan
flutter.bat build web --release --dart-define-from-file=$envFile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "==> Deploying to Firebase Hosting target '$Env'..." -ForegroundColor Cyan
firebase.cmd deploy --only "hosting:$Env" --project absensi-pkm-merdeka
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "==> Deploy Web ($Env) selesai!" -ForegroundColor Green
