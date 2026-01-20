# TaskScheduler_Manager.ps1
# Скрипт за управление на планирани задачи в Windows

param(
    [switch]$Menu
)

# Функция за показване на меню
function Show-Menu {
    Clear-Host
    Write-Host "======================================" -ForegroundColor Cyan
    Write-Host "   УПРАВЛЕНИЕ НА ПЛАНИРАНИ ЗАДАЧИ    " -ForegroundColor Yellow
    Write-Host "======================================" -ForegroundColor Cyan
    Write-Host "1. Покажи всички планирани задачи"
    Write-Host "2. Покажи задачи за текущия потребител"
    Write-Host "3. Създай нова задача"
    Write-Host "4. Изтрий задача"
    Write-Host "5. Активирай/Деактивирай задача"
    Write-Host "6. Стартирай задача веднага"
    Write-Host "7. Експортирай задачи"
    Write-Host "8. Импортирай задачи"
    Write-Host "9. Създай ежедневна задача"
    Write-Host "10. Създай задача при стартиране"
    Write-Host "11. Изход"
    Write-Host ""
}

# Функция за показване на всички задачи
function Show-AllTasks {
    Write-Host "`n=== ВСИЧКИ ПЛАНИРАНИ ЗАДАЧИ ===" -ForegroundColor Blue
    Get-ScheduledTask | Format-Table -Property TaskName, State, TaskPath
}

# Функция за показване на задачи за текущия потребител
function Show-CurrentUserTasks {
    $currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    Write-Host "`n=== ЗАДАЧИ ЗА $currentUser ===" -ForegroundColor Blue
    Get-ScheduledTask | Where-Object { $_.Principal.UserId -eq $currentUser } | 
        Format-Table -Property TaskName, State, NextRunTime
}

# Функция за създаване на нова задача
function New-Task {
    Write-Host "`n=== СЪЗДАВАНЕ НА НОВА ЗАДАЧА ===" -ForegroundColor Blue
    
    $taskName = Read-Host "Име на задачата"
    $description = Read-Host "Описание"
    $actionPath = Read-Host "Път до програма/скрипт"
    $actionArgs = Read-Host "Аргументи (оставете празно ако няма)"
    
    Write-Host "`nИзберете тип тригер:"
    Write-Host "1. Дневно"
    Write-Host "2. Седмично"
    Write-Host "3. Месечно"
    Write-Host "4. При стартиране"
    Write-Host "5. При логване"
    $triggerType = Read-Host "Избор [1-5]"
    
    $action = New-ScheduledTaskAction -Execute $actionPath -Argument $actionArgs
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
    
    switch ($triggerType) {
        "1" {
            $time = Read-Host "Време (HH:mm)"
            $trigger = New-ScheduledTaskTrigger -Daily -At $time
        }
        "2" {
            $time = Read-Host "Време (HH:mm)"
            $daysOfWeek = Read-Host "Дни от седмицата (разделени със запетая: Monday,Wednesday,Friday)"
            $trigger = New-ScheduledTaskTrigger -Weekly -At $time -DaysOfWeek $daysOfWeek.Split(',')
        }
        "4" {
            $trigger = New-ScheduledTaskTrigger -AtStartup
        }
        "5" {
            $trigger = New-ScheduledTaskTrigger -AtLogOn
        }
        default {
            $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(5)
        }
    }
    
    $settings = New-ScheduledTaskSettingsSet
    
    try {
        Register-ScheduledTask -TaskName $taskName `
            -Description $description `
            -Action $action `
            -Trigger $trigger `
            -Principal $principal `
            -Settings $settings
        
        Write-Host "Задачата '$taskName' беше успешно създадена!" -ForegroundColor Green
    }
    catch {
        Write-Host "Грешка при създаване на задача: $_" -ForegroundColor Red
    }
}

# Функция за създаване на ежедневна задача
function New-DailyTask {
    Write-Host "`n=== СЪЗДАВАНЕ НА ЕЖЕДНЕВНА ЗАДАЧА ===" -ForegroundColor Blue
    
    $taskName = Read-Host "Име на задачата"
    $description = Read-Host "Описание"
    $actionPath = Read-Host "Път до програма/скрипт"
    $actionArgs = Read-Host "Аргументи"
    $time = Read-Host "Време за изпълнение (HH:mm)"
    
    $action = New-ScheduledTaskAction -Execute $actionPath -Argument $actionArgs
    $trigger = New-ScheduledTaskTrigger -Daily -At $time
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount
    $settings = New-ScheduledTaskSettingsSet
    
    Register-ScheduledTask -TaskName $taskName `
        -Description $description `
        -Action $action `
        -Trigger $trigger `
        -Principal $principal `
        -Settings $settings
    
    Write-Host "Ежедневната задача '$taskName' беше създадена!" -ForegroundColor Green
}

# Функция за създаване на задача при стартиране
function New-StartupTask {
    Write-Host "`n=== СЪЗДАВАНЕ НА ЗАДАЧА ПРИ СТАРТИРАНЕ ===" -ForegroundColor Blue
    
    $taskName = Read-Host "Име на задачата"
    $description = Read-Host "Описание"
    $actionPath = Read-Host "Път до програма/скрипт"
    $actionArgs = Read-Host "Аргументи"
    $delay = Read-Host "Закъснение след стартиране (в секунди, по подразбиране 30)"
    
    if (-not $delay) { $delay = 30 }
    
    $action = New-ScheduledTaskAction -Execute $actionPath -Argument $actionArgs
    $trigger = New-ScheduledTaskTrigger -AtStartup
    $trigger.Delay = "PT${delay}S"
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount
    $settings = New-ScheduledTaskSettingsSet
    
    Register-ScheduledTask -TaskName $taskName `
        -Description $description `
        -Action $action `
        -Trigger $trigger `
        -Principal $principal `
        -Settings $settings
    
    Write-Host "Задачата при стартиране '$taskName' беше създадена!" -ForegroundColor Green
}

# Функция за изтриване на задача
function Remove-Task {
    Write-Host "`n=== ИЗТРИВАНЕ НА ЗАДАЧА ===" -ForegroundColor Blue
    
    $taskName = Read-Host "Име на задачата за изтриване"
    
    try {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
        Write-Host "Задачата '$taskName' беше успешно изтрита!" -ForegroundColor Green
    }
    catch {
        Write-Host "Грешка при изтриване на задача: $_" -ForegroundColor Red
    }
}

# Функция за активиране/деактивиране на задача
function Set-TaskState {
    Write-Host "`n=== ПРОМЯНА НА СЪСТОЯНИЕ НА ЗАДАЧА ===" -ForegroundColor Blue
    
    $taskName = Read-Host "Име на задачата"
    
    try {
        $task = Get-ScheduledTask -TaskName $taskName
        if ($task.State -eq "Disabled") {
            Enable-ScheduledTask -TaskName $taskName
            Write-Host "Задачата '$taskName' беше активирана!" -ForegroundColor Green
        }
        else {
            Disable-ScheduledTask -TaskName $taskName -Confirm:$false
            Write-Host "Задачата '$taskName' беше деактивирана!" -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host "Грешка: $_" -ForegroundColor Red
    }
}

# Функция за експортиране на задачи
function Export-Tasks {
    Write-Host "`n=== ЕКСПОРТИРАНЕ НА ЗАДАЧИ ===" -ForegroundColor Blue
    
    $exportPath = Read-Host "Път за експортиране (по подразбиране: C:\TaskBackup\)"
    if (-not $exportPath) { $exportPath = "C:\TaskBackup\" }
    
    if (-not (Test-Path $exportPath)) {
        New-Item -ItemType Directory -Path $exportPath -Force | Out-Null
    }
    
    $tasks = Get-ScheduledTask
    foreach ($task in $tasks) {
        $taskName = $task.TaskName
        $safeName = $taskName -replace '[^\w\-]', '_'
        $xmlPath = Join-Path $exportPath "$safeName.xml"
        
        try {
            Export-ScheduledTask -TaskName $taskName | Out-File -FilePath $xmlPath
            Write-Host "Експортирана: $taskName -> $xmlPath" -ForegroundColor Green
        }
        catch {
            Write-Host "Грешка при експортиране на $taskName`: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
    
    Write-Host "`nВсички задачи бяха експортирани в $exportPath" -ForegroundColor Green
}

# Главен цикъл на менюто
if ($Menu) {
    do {
        Show-Menu
        $selection = Read-Host "Изберете опция"
        
        switch ($selection) {
            "1" { Show-AllTasks }
            "2" { Show-CurrentUserTasks }
            "3" { New-Task }
            "4" { Remove-Task }
            "5" { Set-TaskState }
            "6" { 
                $taskName = Read-Host "Име на задачата за стартиране"
                Start-ScheduledTask -TaskName $taskName
                Write-Host "Задачата '$taskName' беше стартирана!" -ForegroundColor Green
            }
            "7" { Export-Tasks }
            "8" { 
                Write-Host "Импортиране от XML файл..." -ForegroundColor Blue
                $xmlPath = Read-Host "Път до XML файла"
                Register-ScheduledTask -Xml (Get-Content $xmlPath | Out-String) -TaskName (Read-Host "Ново име на задачата")
            }
            "9" { New-DailyTask }
            "10" { New-StartupTask }
            "11" { 
                Write-Host "Довиждане!" -ForegroundColor Green
                return 
            }
            default { Write-Host "Невалиден избор!" -ForegroundColor Red }
        }
        
        if ($selection -ne "11") {
            Write-Host "`nНатиснете Enter за продължение..."
            Read-Host
        }
    } while ($selection -ne "11")
}
else {
    # Показване на помощна информация
    Write-Host "`nИзползване:" -ForegroundColor Yellow
    Write-Host "  .\TaskScheduler_Manager.ps1 -Menu    - Показва интерактивно меню"
    Write-Host "`nПримери за директно използване:" -ForegroundColor Yellow
    Write-Host "  Get-ScheduledTask                    - Покажи всички задачи"
    Write-Host "  Get-ScheduledTask -TaskName 'Task1' - Покажи конкретна задача"
    Write-Host "  Start-ScheduledTask -TaskName 'Task1' - Стартирай задача"
}