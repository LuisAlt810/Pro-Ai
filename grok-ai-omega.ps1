<#
grok-ai-omega.ps1
Improved, bug-fixed Grok AI GUI (PowerShell)
- Edit $GROK_API_KEY below to change the default key ("key_test").
- Replace $DefaultEndpoint if you have a specific endpoint.
- Simulation mode ON by default to avoid accidental destructive actions.
- All system actions require explicit user confirmation.
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ---------- Edit this constant ----------
$GROK_API_KEY = "key_test"   # <<< edit this constant to set your default Grok API key
$DefaultEndpoint = "https://api.x.ai/v1/chat/completions"  # <<< replace with your real endpoint if available
$DefaultGrokModel = "llama-2-7b-hf"   # change if your provider uses a different name
# ---------------------------------------

# Relaunch function to request elevation
function Relaunch-AsAdmin {
    param($ScriptPath)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'powershell.exe'
    $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""
    $psi.Verb = 'runas'
    try {
        [System.Diagnostics.Process]::Start($psi) | Out-Null
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Failed to start as administrator or user canceled elevation.","Elevation Required",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Warning)
        exit
    }
    exit
}

# Check for admin
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $IsAdmin) {
    $res = [System.Windows.Forms.MessageBox]::Show("This application can use admin-level features for OS actions. Relaunch as administrator now?","Admin required",[System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Question)
    if ($res -eq [System.Windows.Forms.DialogResult]::Yes) {
        Relaunch-AsAdmin -ScriptPath $MyInvocation.MyCommand.Path
    } else {
        [System.Windows.Forms.MessageBox]::Show("Proceeding without admin. Some features may be disabled.","Notice",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Information)
    }
} else {
    Write-Host "Running as Administrator"
}

# -------------------------
# Build UI
# -------------------------
$form = New-Object System.Windows.Forms.Form
$form.Text = "Grok AI — Omega Assistant"
$form.Size = New-Object System.Drawing.Size(920,720)
$form.MinimumSize = New-Object System.Drawing.Size(860,680)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $true
$form.BackColor = [System.Drawing.Color]::FromArgb(28,28,30)
$form.ForeColor = [System.Drawing.Color]::White
$form.Font = New-Object System.Drawing.Font("Segoe UI",10)
$form.KeyPreview = $true

# Title
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = "Grok AI — Omega Assistant"
$lblTitle.Font = New-Object System.Drawing.Font("Segoe UI Semibold",16)
$lblTitle.ForeColor = [System.Drawing.Color]::FromArgb(230,230,230)
$lblTitle.AutoSize = $true
$lblTitle.Location = New-Object System.Drawing.Point(16,12)
$form.Controls.Add($lblTitle)

# API key label / textbox
$lblApi = New-Object System.Windows.Forms.Label
$lblApi.Text = "Grok API Key:"
$lblApi.Location = New-Object System.Drawing.Point(16,54)
$lblApi.AutoSize = $true
$lblApi.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($lblApi)

$txtApi = New-Object System.Windows.Forms.TextBox
$txtApi.Location = New-Object System.Drawing.Point(130,50)
$txtApi.Size = New-Object System.Drawing.Size(760,26)
$txtApi.UseSystemPasswordChar = $true
$txtApi.Text = $GROK_API_KEY
$form.Controls.Add($txtApi)

# Endpoint label / textbox
$lblEndpoint = New-Object System.Windows.Forms.Label
$lblEndpoint.Text = "API Endpoint:"
$lblEndpoint.Location = New-Object System.Drawing.Point(16,86)
$lblEndpoint.AutoSize = $true
$lblEndpoint.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($lblEndpoint)

$txtEndpoint = New-Object System.Windows.Forms.TextBox
$txtEndpoint.Location = New-Object System.Drawing.Point(130,82)
$txtEndpoint.Size = New-Object System.Drawing.Size(760,26)
$txtEndpoint.Text = $DefaultEndpoint
$form.Controls.Add($txtEndpoint)

# Prompt label / textbox
$lblPrompt = New-Object System.Windows.Forms.Label
$lblPrompt.Text = "Prompt:"
$lblPrompt.Location = New-Object System.Drawing.Point(16,118)
$lblPrompt.AutoSize = $true
$lblPrompt.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($lblPrompt)

$txtPrompt = New-Object System.Windows.Forms.TextBox
$txtPrompt.Location = New-Object System.Drawing.Point(16,142)
$txtPrompt.Size = New-Object System.Drawing.Size(874,220)
$txtPrompt.Multiline = $true
$txtPrompt.ScrollBars = 'Vertical'
$form.Controls.Add($txtPrompt)

# Request format radio buttons
$lblFormat = New-Object System.Windows.Forms.Label
$lblFormat.Text = "Request Format:"
$lblFormat.Location = New-Object System.Drawing.Point(16,372)
$lblFormat.AutoSize = $true
$lblFormat.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($lblFormat)

$rbGrok = New-Object System.Windows.Forms.RadioButton
$rbGrok.Location = New-Object System.Drawing.Point(20,396)
$rbGrok.Size = New-Object System.Drawing.Size(260,24)
$rbGrok.Text = "Grok-compatible (recommended)"
$rbGrok.Checked = $true
$rbGrok.ForeColor = [System.Drawing.Color]::White
$form.Controls.Add($rbGrok)

$rbGeneric = New-Object System.Windows.Forms.RadioButton
$rbGeneric.Location = New-Object System.Drawing.Point(300,396)
$rbGeneric.Size = New-Object System.Drawing.Size(240,24)
$rbGeneric.Text = "Generic JSON (fallback)"
$rbGeneric.ForeColor = [System.Drawing.Color]::White
$form.Controls.Add($rbGeneric)

# Simulation & history
$chkSim = New-Object System.Windows.Forms.CheckBox
$chkSim.Location = New-Object System.Drawing.Point(16,428)
$chkSim.Size = New-Object System.Drawing.Size(360,24)
$chkSim.Text = "Simulation mode (do not execute destructive edits)"
$chkSim.Checked = $true
$chkSim.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($chkSim)

$chkSaveHistory = New-Object System.Windows.Forms.CheckBox
$chkSaveHistory.Location = New-Object System.Drawing.Point(390,428)
$chkSaveHistory.Size = New-Object System.Drawing.Size(420,24)
$chkSaveHistory.Text = "Save prompt/response history locally (consent required)"
$chkSaveHistory.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($chkSaveHistory)

# Buttons
$btnNormal = New-Object System.Windows.Forms.Button
$btnNormal.Location = New-Object System.Drawing.Point(16,462)
$btnNormal.Size = New-Object System.Drawing.Size(260,64)
$btnNormal.Text = "Normal AI  (Ctrl+N)"
$btnNormal.Font = New-Object System.Drawing.Font("Segoe UI",11,[System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnNormal)

$btnOS = New-Object System.Windows.Forms.Button
$btnOS.Location = New-Object System.Drawing.Point(296,462)
$btnOS.Size = New-Object System.Drawing.Size(260,64)
$btnOS.Text = "OS AI (System)  (Ctrl+O)"
$btnOS.Font = New-Object System.Drawing.Font("Segoe UI",11,[System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnOS)

$btnClear = New-Object System.Windows.Forms.Button
$btnClear.Location = New-Object System.Drawing.Point(576,462)
$btnClear.Size = New-Object System.Drawing.Size(150,64)
$btnClear.Text = "Clear  (Ctrl+L)"
$form.Controls.Add($btnClear)

$btnExit = New-Object System.Windows.Forms.Button
$btnExit.Location = New-Object System.Drawing.Point(742,462)
$btnExit.Size = New-Object System.Drawing.Size(148,64)
$btnExit.Text = "Exit  (Ctrl+Q)"
$form.Controls.Add($btnExit)

# Progress bar and status
$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = New-Object System.Drawing.Point(16,540)
$progress.Size = New-Object System.Drawing.Size(874,20)
$progress.Style = [System.Windows.Forms.ProgressBarStyle]::Marquee
$progress.MarqueeAnimationSpeed = 30
$progress.Visible = $false
$form.Controls.Add($progress)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Location = New-Object System.Drawing.Point(16,568)
$lblStatus.Size = New-Object System.Drawing.Size(874,22)
$lblStatus.Text = "Ready."
$lblStatus.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($lblStatus)

# Output area
$lblOutput = New-Object System.Windows.Forms.Label
$lblOutput.Location = New-Object System.Drawing.Point(16,596)
$lblOutput.Size = New-Object System.Drawing.Size(240,22)
$lblOutput.Text = "AI Response & Log:"
$lblOutput.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($lblOutput)

$txtOutput = New-Object System.Windows.Forms.TextBox
$txtOutput.Location = New-Object System.Drawing.Point(16,622)
$txtOutput.Size = New-Object System.Drawing.Size(874,56)
$txtOutput.Multiline = $true
$txtOutput.ReadOnly = $true
$txtOutput.ScrollBars = 'Vertical'
$form.Controls.Add($txtOutput)

# -------------------------
# History configuration
# -------------------------
$historyDir = Join-Path $env:APPDATA "GrokAI"
$historyFile = Join-Path $historyDir "history.json"
$historyEnabled = $false
$historyWarnShown = $false

$chkSaveHistory.Add_CheckedChanged({
    try {
        if ($chkSaveHistory.Checked) {
            if (-not $historyWarnShown) {
                $consent = [System.Windows.Forms.MessageBox]::Show("Saving history will store prompts and AI responses locally at:`n$historyFile`nDo you consent to this?","Consent required",[System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Question)
                $historyWarnShown = $true
                if ($consent -ne [System.Windows.Forms.DialogResult]::Yes) {
                    $chkSaveHistory.Checked = $false
                    return
                }
            }
            if (-not (Test-Path $historyDir)) { New-Item -ItemType Directory -Path $historyDir -Force | Out-Null }
            $historyEnabled = $true
            Append-Log "History enabled: $historyFile"
        } else {
            $historyEnabled = $false
            Append-Log "History disabled."
        }
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Failed to enable history: $($_.Exception.Message)","Error",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Error)
        $chkSaveHistory.Checked = $false
        $historyEnabled = $false
    }
})

# -------------------------
# Logging helper
# -------------------------
function Append-Log {
    param([string]$text)
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    try {
        $txtOutput.AppendText("[$timestamp] $text`r`n")
    } catch {
        Write-Host "Log error: $text"
    }
}

# -------------------------
# Send-AIRequest (robust & safe)
# -------------------------
function Send-AIRequest {
    param(
        [string]$ApiKey,
        [string]$Endpoint,
        [string]$Prompt,
        [bool]$UseGrokFormat = $true
    )

    if ([string]::IsNullOrWhiteSpace($ApiKey) -or [string]::IsNullOrWhiteSpace($Endpoint)) {
        throw "API key or endpoint missing. Please fill both fields or edit the script's constants."
    }

    $headers = @{ "Authorization" = "Bearer $ApiKey"; "Content-Type" = "application/json" }

    if ($UseGrokFormat) {
        $payload = @{
            model = $DefaultGrokModel
            prompt = $Prompt
            max_tokens = 800
            temperature = 0.6
        }
    } else {
        $payload = @{
            input = $Prompt
        }
    }

    $jsonBody = $payload | ConvertTo-Json -Depth 12

    try {
        Append-Log "Sending request to AI endpoint..."
        # Use Invoke-RestMethod without version-specific timeout flags to maximize compatibility
        $response = Invoke-RestMethod -Uri $Endpoint -Method Post -Body $jsonBody -Headers $headers -ContentType "application/json" -ErrorAction Stop

        # Extract likely text fields
        $textOutput = ""
        if ($null -eq $response) {
            $textOutput = ""
        } else {
            # Try common fields in order
            if ($response -is [System.Collections.IEnumerable] -and $response -isnot [string]) {
                # Try to find textual fields inside enumerable (like choices)
                if ($response.choices -and $response.choices[0] -and $response.choices[0].text) {
                    $textOutput = $response.choices[0].text
                } else {
                    $textOutput = ($response | ConvertTo-Json -Depth 8)
                }
            } else {
                if ($response.text) { $textOutput = $response.text }
                elseif ($response.output_text) { $textOutput = $response.output_text }
                elseif ($response.output -and ($response.output -is [string])) { $textOutput = $response.output }
                elseif ($response.result -and $response.result.output_text) { $textOutput = $response.result.output_text }
                else { $textOutput = ($response | ConvertTo-Json -Depth 8) }
            }
        }

        Append-Log "AI response received."
        return $textOutput
    } catch {
        Append-Log "Error calling AI: $($_.Exception.Message)"
        throw $_
    }
}

# -------------------------
# Whitelisted OS actions
# -------------------------
$ActionHandlers = @{
    'osk' = {
        Append-Log "Action: Open on-screen keyboard (osk)"
        if ($chkSim.Checked) { Append-Log "Simulation mode ON — skipping actual execution." } else { Start-Process "osk" -ErrorAction SilentlyContinue }
    }
    'notepad' = {
        Append-Log "Action: Open Notepad"
        if ($chkSim.Checked) { Append-Log "Simulation mode ON — skipping actual execution." } else { Start-Process "notepad.exe" -ErrorAction SilentlyContinue }
    }
    'calc' = {
        Append-Log "Action: Open Calculator"
        if ($chkSim.Checked) { Append-Log "Simulation mode ON — skipping actual execution." } else { Start-Process "calc.exe" -ErrorAction SilentlyContinue }
    }
    'open_url' = {
        param($url)
        Append-Log "Action: Open URL: $url"
        if ($chkSim.Checked) { Append-Log "Simulation mode ON — skipping actual execution." } else { Start-Process $url -ErrorAction SilentlyContinue }
    }
    'create_file' = {
        param($path, $content)
        Append-Log "Action: Create/Edit file: $path"
        if ($chkSim.Checked) {
            Append-Log "Simulation mode ON — skipping file write."
        } else {
            $confirm = [System.Windows.Forms.MessageBox]::Show("AI requests to create/edit file:`n$path`nProceed?","Confirm file write",[System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Warning)
            if ($confirm -eq [System.Windows.Forms.DialogResult]::Yes) {
                try {
                    $dir = Split-Path -Path $path -Parent
                    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
                    Set-Content -Path $path -Value $content -Force
                    Append-Log "Wrote to file: $path"
                } catch {
                    Append-Log "Failed to write file: $($_.Exception.Message)"
                }
            } else {
                Append-Log "User denied file write."
            }
        }
    }
}

# -------------------------
# Parse AI response for actions
# -------------------------
function Parse-And-Execute-Actions {
    param([string]$ResponseText)
    if ([string]::IsNullOrWhiteSpace($ResponseText)) {
        Append-Log "No text returned to parse for actions."
        return
    }

    $r = $ResponseText.ToLower()
    $detected = @()

    if ($r -match '\b(osk|on-?screen keyboard|on screen keyboard|open onscreen keyboard|open keyboard)\b') { $detected += 'osk' }
    if ($r -match '\bnotepad\b') { $detected += 'notepad' }
    if ($r -match '\b(calc|calculator)\b') { $detected += 'calc' }

    # URL detection
    $urlPattern = '(https?://[^\s`"\'<>]+)'
    $urlMatches = [regex]::Matches($ResponseText, $urlPattern)
    foreach ($m in $urlMatches) {
        $detected += @{ type='open_url'; url=$m.Value }
    }

    # Create file detection (loose)
    $fileMatch = [regex]::Match($ResponseText, 'create (a )?file\s+([a-zA-Z]:\\[^\s`"\'<>]+)\s+with content[:\-]?\s*(.+)$', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if ($fileMatch.Success) {
        $path = $fileMatch.Groups[2].Value
        $content = $fileMatch.Groups[3].Value
        $detected += @{ type='create_file'; path=$path; content=$content }
    }

    if ($detected.Count -eq 0) {
        Append-Log "No trusted action keywords detected in AI response."
        return
    }

    foreach ($item in $detected) {
        if ($item -is [string]) {
            $actionKey = $item
            $friendly = switch ($actionKey) {
                'osk' { 'Open on-screen keyboard' }
                'notepad' { 'Open Notepad' }
                'calc' { 'Open Calculator' }
                default { $actionKey }
            }
            $ans = [System.Windows.Forms.MessageBox]::Show("AI suggests: $friendly.`nDo you want to allow this AI to do: '$friendly' ?","Allow action?",[System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Question)
            if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) {
                try { & $ActionHandlers[$actionKey] } catch { Append-Log "Failed to execute action $actionKey: $($_.Exception.Message)" }
            } else { Append-Log "User denied action: $friendly" }

        } elseif ($item -is [System.Collections.Hashtable] -and $item.type -eq 'open_url') {
            $url = $item.url
            $ans = [System.Windows.Forms.MessageBox]::Show("AI suggests opening URL:`n$url`nDo you allow this?","Allow open URL",[System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Question)
            if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) { & $ActionHandlers['open_url'] $url } else { Append-Log "User denied opening URL." }

        } elseif ($item -is [System.Collections.Hashtable] -and $item.type -eq 'create_file') {
            $path = $item.path
            $content = $item.content
            $ans = [System.Windows.Forms.MessageBox]::Show("AI suggests creating/editing file:`n$path`nDo you allow this?","Allow file create/edit",[System.Windows.Forms.MessageBoxButtons]::YesNo,[System.Windows.Forms.MessageBoxIcon]::Warning)
            if ($ans -eq [System.Windows.Forms.DialogResult]::Yes) { & $ActionHandlers['create_file'] $path $content } else { Append-Log "User denied file create/edit." }
        } else {
            Append-Log "Unknown detected item in parse results."
        }
    }
}

# -------------------------
# Save history helper
# -------------------------
function Save-History {
    param([string]$prompt, [string]$responseText)
    if (-not $historyEnabled) { return }
    try {
        $entry = @{
            timestamp = (Get-Date).ToString("o")
            prompt = $prompt
            response = $responseText
        }
        $arr = @()
        if (Test-Path $historyFile) {
            try { $arr = Get-Content $historyFile -Raw | ConvertFrom-Json } catch { $arr = @() }
        }
        $arr += $entry
        $arr | ConvertTo-Json -Depth 12 | Set-Content -Path $historyFile -Force
        Append-Log "Saved to history."
    } catch {
        Append-Log "Failed saving history: $($_.Exception.Message)"
    }
}

# -------------------------
# Button events
# -------------------------
$btnNormal.Add_Click({
    try {
        $apiKey = $txtApi.Text.Trim()
        $endpoint = $txtEndpoint.Text.Trim()
        $prompt = $txtPrompt.Text.Trim()
        if ([string]::IsNullOrWhiteSpace($prompt)) {
            [System.Windows.Forms.MessageBox]::Show("Please enter a prompt.","No prompt",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Exclamation)
            return
        }

        $lblStatus.Text = "Sending Normal AI request..."
        $progress.Visible = $true
        $form.Refresh()

        $useGrok = $rbGrok.Checked
        $resp = Send-AIRequest -ApiKey $apiKey -Endpoint $endpoint -Prompt $prompt -UseGrokFormat:$useGrok

        $txtOutput.AppendText("----- AI RESPONSE START -----`r`n")
        $txtOutput.AppendText($resp + "`r`n")
        $txtOutput.AppendText("----- AI RESPONSE END -----`r`n")
        $lblStatus.Text = "Normal AI: response received."
        Save-History -prompt $prompt -responseText $resp
    } catch {
        Append-Log "Error in Normal AI: $($_.Exception.Message)"
        $lblStatus.Text = "Error in Normal AI (see log)."
    } finally {
        $progress.Visible = $false
    }
})

$btnOS.Add_Click({
    try {
        $apiKey = $txtApi.Text.Trim()
        $endpoint = $txtEndpoint.Text.Trim()
        $prompt = $txtPrompt.Text.Trim()
        if ([string]::IsNullOrWhiteSpace($prompt)) {
            [System.Windows.Forms.MessageBox]::Show("Please enter a prompt for OS AI.","No prompt",[System.Windows.Forms.MessageBoxButtons]::OK,[System.Windows.Forms.MessageBoxIcon]::Exclamation)
            return
        }

        $lblStatus.Text = "Sending OS AI request..."
        $progress.Visible = $true
        $form.Refresh()

        $useGrok = $rbGrok.Checked
        $resp = Send-AIRequest -ApiKey $apiKey -Endpoint $endpoint -Prompt $prompt -UseGrokFormat:$useGrok

        $txtOutput.AppendText("----- OS AI RESPONSE START -----`r`n")
        $txtOutput.AppendText($resp + "`r`n")
        $txtOutput.AppendText("----- OS AI RESPONSE END -----`r`n")
        $lblStatus.Text = "OS AI: response received. Parsing for actions..."
        Save-History -prompt $prompt -responseText $resp

        Parse-And-Execute-Actions -ResponseText $resp
        $lblStatus.Text = "OS AI: parsed actions."
    } catch {
        Append-Log "Error in OS AI: $($_.Exception.Message)"
        $lblStatus.Text = "Error in OS AI (see log)."
    } finally {
        $progress.Visible = $false
    }
})

$btnClear.Add_Click({
    $txtPrompt.Clear()
    $txtOutput.Clear()
    $lblStatus.Text = "Cleared."
})

$btnExit.Add_Click({ $form.Close() })

# Keyboard shortcuts
$form.Add_KeyDown({
    param($sender,$e)
    try {
        if ($e.Control -and $e.KeyCode -eq 'N') { $btnNormal.PerformClick(); $e.Handled = $true }
        if ($e.Control -and $e.KeyCode -eq 'O') { $btnOS.PerformClick(); $e.Handled = $true }
        if ($e.Control -and $e.KeyCode -eq 'L') { $btnClear.PerformClick(); $e.Handled = $true }
        if ($e.Control -and $e.KeyCode -eq 'Q') { $btnExit.PerformClick(); $e.Handled = $true }
    } catch { }
})

# Startup message
Append-Log "AI GUI started. Admin: $IsAdmin. Simulation mode default: $($chkSim.Checked)"
Append-Log "Default API key preloaded (edit $GROK_API_KEY at top of script to change default)."
[void] $form.ShowDialog()
