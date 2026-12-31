$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ge 7) { $PSNativeCommandUseErrorActionPreference = $true }
$tools = 'C:\UniseemBuild'
$env:RUSTUP_HOME = "$tools\rustup"
$env:CARGO_HOME = "$tools\cargo"
$env:QT_ROOT_DIR = "$tools\Qt\6.8.2\msvc2022_64"
$node = Get-ChildItem "$tools\Node" -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$ffmpeg = Get-ChildItem "$tools\ffmpeg" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
$env:Path = @($node.FullName, "$tools\Tools\node_modules\.bin", "$tools\go\bin", "$tools\Python", "$tools\Python\Scripts", "$tools\cargo\bin", "$tools\flutter\bin", "$($ffmpeg.FullName)\bin", "C:\Program Files\Git\bin", $env:Path) -join ';'
$env:CI = 'true'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:PUB_CACHE = "$tools\pub-cache"
$env:GIT_CONFIG_COUNT = '1'
$env:GIT_CONFIG_KEY_0 = 'safe.directory'
$env:GIT_CONFIG_VALUE_0 = 'C:/UniseemBuild/flutter'
$env:RELEASE_TAG = if ($env:CI_COMMIT_TAG) { $env:CI_COMMIT_TAG } else { $env:RELEASE_TAG }
if ($env:RELEASE_TAG -notmatch '^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,110}$') { throw 'Invalid RELEASE_TAG' }
$env:RUNNER_TEMP = Join-Path $env:CI_PROJECT_DIR '.job-temp'
New-Item -ItemType Directory -Force $env:RUNNER_TEMP | Out-Null
function Check-Exit { if ($LASTEXITCODE -ne 0) { throw "Command failed ($LASTEXITCODE)" } }
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (!(Test-Path $vswhere)) { throw 'Install Visual Studio Build Tools with the Desktop C++ workload on the Windows runner' }
$vsroot = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vsroot) { throw 'Missing MSVC x64 build tools' }
& $env:ComSpec /d /c ('call "' + $vsroot + '\Common7\Tools\VsDevCmd.bat" -no_logo -arch=x64 -host_arch=x64 >nul && set') | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1],$Matches[2],'Process') }
}
Check-Exit
if (!(Get-Command cargo -ErrorAction SilentlyContinue)) { throw 'Windows runner requires cargo on PATH' }
if (!(Get-Command node -ErrorAction SilentlyContinue)) { throw 'Windows runner requires node on PATH' }
if (!(Get-Command npm -ErrorAction SilentlyContinue)) { throw 'Windows runner requires npm on PATH' }
New-Item -ItemType Directory -Force release-files | Out-Null
if ($env:WINDOWS_CERTIFICATE_PFX) {
  $env:CSC_LINK=$env:WINDOWS_CERTIFICATE_PFX
  $env:CSC_KEY_PASSWORD=$env:WINDOWS_CERTIFICATE_PASSWORD
}
$version = (Get-Content -Raw apps/desktop/package.json | ConvertFrom-Json).version
if ($env:RELEASE_TAG -ne "v$version") { throw 'Tag does not match desktop version' }
if (!(Select-String -Path engine/Cargo.toml -Pattern ('^version\s*=\s*"'+[Regex]::Escape($version)+'"'))) { throw 'Engine version mismatch' }
cargo test --locked --manifest-path engine/Cargo.toml
Check-Exit
Push-Location apps/desktop
npm ci
Check-Exit
npm run typecheck
Check-Exit
npm run build:engine
Check-Exit
npm run dist:win
Check-Exit
Pop-Location
Copy-Item apps/desktop/dist/SJTUCanvasDownloader-win-x64-setup.exe release-files/
if (-not (Get-ChildItem -File -Recurse release-files)) { throw "Missing release files" }

$delivery = ".delivery/$env:CI_JOB_ID"
New-Item -ItemType Directory -Path $delivery -Force | Out-Null
[IO.File]::WriteAllText("$PWD/$delivery/job", $env:CI_JOB_ID)
[IO.File]::WriteAllText("$PWD/$delivery/tag", $env:RELEASE_TAG)
[IO.File]::WriteAllText("$PWD/$delivery/commit", $env:CI_COMMIT_SHA)
$bytes = (Get-ChildItem release-files -File -Recurse | Measure-Object Length -Sum).Sum
if ($bytes -gt 72MB) {
  $archive = "$env:RUNNER_TEMP\delivery.tgz"
  tar.exe -czf $archive release-files
  Check-Exit
  $inputFile = [IO.File]::OpenRead($archive)
  $buffer = New-Object byte[] (48MB)
  $number = 0
  try {
    while (($count = $inputFile.Read($buffer, 0, $buffer.Length)) -gt 0) {
      $file = "part{0:D5}" -f $number
      $chunk = "$env:RUNNER_TEMP\$file"
      $stream = [IO.File]::Create($chunk)
      try { $stream.Write($buffer, 0, $count) } finally { $stream.Dispose() }
      $url = "$env:CI_API_V4_URL/projects/$env:CI_PROJECT_ID/packages/generic/ci-delivery/$env:CI_JOB_ID/$file"
      curl.exe --fail --silent --show-error --retry 2 --header "JOB-TOKEN: $env:CI_JOB_TOKEN" --upload-file $chunk $url -o NUL
      Check-Exit
      $hash = (Get-FileHash -Algorithm SHA256 $chunk).Hash.ToLowerInvariant()
      Add-Content -Encoding ASCII "$delivery/parts.sha256" "$hash  $file"
      $number++
    }
  } finally { $inputFile.Dispose() }
  Move-Item release-files "$env:RUNNER_TEMP\saved-files"
}
