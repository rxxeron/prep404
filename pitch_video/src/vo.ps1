param([string]$Voice = "Microsoft Zira Desktop", [int]$Rate = 1)
Add-Type -AssemblyName System.Speech
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
New-Item -ItemType Directory -Force (Join-Path $dir "vo") | Out-Null
$lines = Get-Content (Join-Path $dir "vo.json") -Raw | ConvertFrom-Json
$fmt = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(24000, [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)
$result = [ordered]@{}
foreach ($l in $lines) {
  $s = New-Object System.Speech.Synthesis.SpeechSynthesizer
  $s.SelectVoice($Voice); $s.Rate = $Rate
  $out = Join-Path $dir ("vo\" + $l.id + ".wav")
  $s.SetOutputToWaveFile($out, $fmt)
  $src = "sp_" + $l.id
  Register-ObjectEvent -InputObject $s -EventName SpeakProgress -SourceIdentifier $src | Out-Null
  $s.Speak($l.text)
  Start-Sleep -Milliseconds 200
  $words = @(Get-Event -SourceIdentifier $src -ErrorAction SilentlyContinue | ForEach-Object {
    @{ w = $_.SourceEventArgs.Text; c = $_.SourceEventArgs.CharacterPosition; t = [math]::Round($_.SourceEventArgs.AudioPosition.TotalSeconds, 3) } })
  Get-Event -SourceIdentifier $src -ErrorAction SilentlyContinue | Remove-Event
  Unregister-Event -SourceIdentifier $src
  $s.Dispose()
  $result[$l.id] = @{ text = $l.text; words = $words }
}
$result | ConvertTo-Json -Depth 5 -Compress | Set-Content (Join-Path $dir "vo_timings.json") -Encoding utf8
