$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
if (!(Test-Path pubspec.yaml)) { throw 'Extract the complete project and try again.' }
if (!(Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Add the Flutter SDK bin directory to PATH and reopen the terminal.' }
if (!(Test-Path android)) {
    $tempProject = Join-Path ([System.IO.Path]::GetTempPath()) ('journal_' + [guid]::NewGuid().ToString('N'))
    try {
        & flutter create --no-pub --platforms=android --org lk.e237992 --project-name food_and_drink_journal $tempProject
        if ($LASTEXITCODE -ne 0) { throw 'Flutter could not generate the Android runner.' }
        Copy-Item (Join-Path $tempProject 'android') -Destination android -Recurse
    } finally {
        if (Test-Path $tempProject) { Remove-Item -LiteralPath $tempProject -Recurse -Force }
    }
}
$manifest = 'android/app/src/main/AndroidManifest.xml'
[xml]$xml = Get-Content -LiteralPath $manifest -Raw
$androidNs = 'http://schemas.android.com/apk/res/android'
$permission = 'android.permission.INTERNET'
$existing = @($xml.manifest.SelectNodes('uses-permission')) | Where-Object { $_.GetAttribute('name',$androidNs) -eq $permission }
if (!$existing) {
    $node = $xml.CreateElement('uses-permission')
    [void]$node.SetAttribute('name',$androidNs,$permission)
    [void]$xml.manifest.InsertBefore($node,$xml.manifest.application)
}
[void]$xml.manifest.application.SetAttribute('label',$androidNs,'Food and Drink Journal')
$xml.Save((Resolve-Path $manifest).Path)
$gradle = 'android/app/build.gradle.kts'
if (!(Test-Path $gradle)) { throw 'Expected a current Flutter stable Kotlin-DSL Android project. Check flutter --version.' }
$file = Get-Content $gradle -Raw
$file = $file.Replace('minSdk = flutter.minSdkVersion','minSdk = maxOf(flutter.minSdkVersion, 23)')
[IO.File]::WriteAllText((Resolve-Path $gradle).Path,$file)
& flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed. Check your connection and Flutter version.' }
Write-Host 'Android runner ready. Continue with Firebase configuration in SETUP.md.'
