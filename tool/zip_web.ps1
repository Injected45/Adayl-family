# Zips app\build\web for Netlify, with forward-slash entry names.
# Compress-Archive in Windows PowerShell 5.1 writes backslashes, and Netlify then
# drops every sub-folder (canvaskit, assets): the site opens as a blank page.
$root = Join-Path $PSScriptRoot '..\app\build\web'
$root = (Resolve-Path $root).Path
$out  = Join-Path (Split-Path $root) 'adayl-web.zip'
if (Test-Path $out) { Remove-Item $out }
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$fs  = [IO.File]::Open($out, 'Create')
$zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
Get-ChildItem $root -Recurse -File | ForEach-Object {
  $rel = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
  [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel, [IO.Compression.CompressionLevel]::Optimal)
}
$zip.Dispose(); $fs.Dispose()
Write-Host ("zip: " + $out + " (" + (Get-Item $out).Length + " bytes)")
