param(
   [string]$TerminalDataPath = "C:\Users\USER\AppData\Roaming\MetaQuotes\Terminal\D0E8209F77C8CF37AD8BF550E51FF075",
   [int]$PollMilliseconds = 500
)

$ErrorActionPreference = "Stop"
$logDir = Join-Path $TerminalDataPath "MQL5\logs"
$lastFile = $null
$lastLineCount = 0

Write-Host "AMIGO live monitor started. Press Ctrl+C to stop." -ForegroundColor Cyan
Write-Host "Watching: $logDir" -ForegroundColor DarkGray

while ($true) {
   $file = Get-ChildItem -LiteralPath $logDir -Filter "*.log" |
      Sort-Object LastWriteTime -Descending | Select-Object -First 1

   if ($null -eq $file) {
      Write-Host "[$(Get-Date -Format HH:mm:ss)] No terminal log found." -ForegroundColor Yellow
      Start-Sleep -Milliseconds $PollMilliseconds
      continue
   }

   if ($file.FullName -ne $lastFile) {
      $lastFile = $file.FullName
      $lastLineCount = 0
      Write-Host "[$(Get-Date -Format HH:mm:ss)] Switched to $($file.Name)" -ForegroundColor DarkGray
   }

   $allLines = @(Get-Content -LiteralPath $file.FullName)
   if ($allLines.Count -lt $lastLineCount) { $lastLineCount = 0 }
   $newLines = if ($lastLineCount -eq 0) { $allLines | Select-Object -Last 80 } else { $allLines | Select-Object -Skip $lastLineCount }
   $lastLineCount = $allLines.Count
   $newLines = $newLines |
      Where-Object { $_ -match "AMIGO \(XAUUSDm" -and $_ -notmatch "intent=HP-SCALPER|sym=(EURUSDm|USDJPYm)" }

   foreach ($line in $newLines) {
         if ($line -match "RUNTIME_GATE|MICRO_FALLBACK|REQUEST intent=|DEAL_ADD|EXECUTION_REJECTED|RISK_MODIFIER_INVALID|ACCOUNT_RISK|MISSED_OPPORTUNITY|status=EXECUTED") {
            $color = if ($line -match "DEAL_ADD|status=EXECUTED") { "Green" }
                     elseif ($line -match "RISK_MODIFIER_INVALID|EXECUTION_REJECTED|risk_ready=BLOCKED|MIN_LOT_UNSAFE") { "Red" }
                     elseif ($line -match "MISSED_OPPORTUNITY|NO_ELIGIBLE_HORIZON|REGIME_NO_TRADE|SCORE_GATE") { "Yellow" }
                     else { "White" }
            Write-Host $line -ForegroundColor $color
         }
      }
   Start-Sleep -Milliseconds $PollMilliseconds
}
