# Windows 11 IoT в VirtualBox с выходом через Throne

Рабочая схема для VirtualBox 7.2.22 и Throne 1.4.6. Виртуальная машина выходит в интернет через VLESS с XHTTP и REALITY поверх корпоративного HTTP-прокси `bsd-proxy`. Redmine, Confluence и Test IT идут через отдельное правило к тому же HTTP-прокси.

Подготовь ISO Windows 11 IoT, установщик Throne для Windows, учётные данные `bsd-proxy` и рабочий профиль VLESS для этой ВМ. Если на сервере 3x-ui клиенту ВМ нужен свой выход, в соответствующем правиле маршрутизации укажи Email клиента в поле **Пользователь**.

## 1. Настройка виртуальной машины и установка Windows

1. Создай `Win11Iot_ClaudeCode` в VirtualBox. Выбери Windows 11 (64-bit), подключи ISO и выбери ручную установку.
2. Задай параметры ВМ.

   | Параметр | Значение |
   |---|---|
   | Процессоры и память | 6 виртуальных процессоров, 8 ГБ ОЗУ |
   | Диск | Динамический VDI, 500 ГиБ |
   | Система | PIIX3, I/O APIC и PAE/NX включены, USB-планшет |
   | Загрузка | UEFI, TPM 2.0, безопасная загрузка включена |
   | Экран | VBoxSVGA, 128 МБ видеопамяти, 3D-ускорение выключено |
   | Сеть | Только **Адаптер 1**, тип подключения **NAT**, Intel PRO/1000 MT Desktop (82540EM) |
   | Сетевой кабель и порты | **Подключить виртуальный кабель** выключено, список пробросов портов пуст |

3. Пока ВМ выключена, выполни на **хосте** в PowerShell. Команда отключает доступ к loopback хоста через NAT и обмен данными через буфер и перетаскивание. [Параметры VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/vboxmanage.html#vboxmanage-modifyvm)

   ```powershell
   & "$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe" modifyvm 'Win11Iot_ClaudeCode' `
       --nat-localhostreachable1=off --clipboard-mode=disabled --drag-and-drop=disabled
   ```

4. Запусти ВМ, установи Windows 11 IoT без сети и создай локальную учётную запись.
5. В меню **Устройства** подключи образ **Дополнений гостевой ОС**. Запусти `VBoxWindowsAdditions.exe` с виртуального DVD и перезагрузи гостевую Windows. [Дополнения гостевой ОС](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/guestadditions.html)

## 2. Базовая настройка Windows после установки

1. Открой **Settings → Privacy & security → Location** и выключи **Location services**. **Allow location override** оставь выключенным.
2. В **Settings → Time & language → Date & time** выключи **Set time zone automatically** и выбери **(UTC-05:00) Eastern Time (US & Canada)**. Оставь включёнными **Set time automatically** и **Adjust for daylight saving time automatically**. Для региона выбери **United States**. [Местоположение Windows](https://support.microsoft.com/ru-ru/windows/privacy/windows-location-service-and-privacy) · [Дата, время и часовой пояс](https://support.microsoft.com/ru-ru/windows/experience/personalization/set-time-date-and-time-zone-settings-in-windows)
3. Скопируй установщик Throne в гостевую Windows и установи его для всех пользователей. Для переноса можно временно подключить общую папку только для чтения. После копирования убери её из настроек ВМ.

## 3. Настройка сети и Throne

### 3.1. Подготовь профили и DNS при отключённом кабеле

1. Запусти Throne от имени администратора. В группе `Default` добавь профиль типа **HTTP** с именем `bsd-proxy`, адресом `192.168.0.11`, портом `3128` и учётными данными прокси.
2. Создай группу `VPN` типа **Стандартный**. Установи **Фронт-прокси** в `[Default] bsd-proxy`, **Выходной прокси** в `Нет`, **Профиль маршрутизации** в `Глобальный (Default)`. Импортируй в `VPN` профиль **VLESS (Xray)** с XHTTP и REALITY. В рабочем профиле адрес сервера задан как `194.32.230.52:443`. [Цепочки в Throne](https://throneproj.github.io/ru/advanced/chains/)
3. В **Настройки → Настройки режима TUN** включи **Вкл. TUN-маршрутизацию** и **Строгая маршрутизация**. Если включён **Обход частных диапазонов**, замени в его списке `192.168.0.0/16` на `192.168.0.11/32`, чтобы обращения к корпоративным сайтам попадали в TUN. [Настройки TUN](https://throneproj.github.io/ru/guides/tun_mode/) · [Защита DNS в Windows](https://throneproj.github.io/ru/advanced/windows_tun_mode/)
4. В **Настройки → Настройки маршрутизации → DNS** выбери **DNS-сервер по умолчанию** `remote`, **Удалённый DNS** `https://1.1.1.1/dns-query`, **DNS для прямых запросов** `localhost`. Отметь **Включить DNS-маршрутизацию**, оставь FakeIP выключенным. В **Предопределенные ответы** включи ответы и вставь строки в формате `IP имя`. [Настройки DNS в Throne](https://throneproj.github.io/ru/guides/dns/)

   ```text
   127.0.0.1 localhost
   192.168.10.154 redmine.bolid.ru
   192.168.101.150 confluence.bolid.ru
   192.168.202.20 testit.bolid.ru
   ```

5. Выбери **Маршруты → Изменить текущий профиль → Правила** и создай правило `Корпоративные сайты`. Добавь в одно условие **Диапазон IP** три значения `192.168.10.154/32`, `192.168.101.150/32` и `192.168.202.20/32`. Добавь условия **Порт** со значением `80` и **Сеть** со значением `tcp`. В выпадающем списке действия выбери `[Default] bsd-proxy`. Поставь правило выше **Остальной трафик**, оставь **Конечный выход** `Прокси` и нажми **Сохранить**. [Правила маршрутизации Throne](https://throneproj.github.io/ru/guides/routing/)

### 3.2. Настрой брандмауэр и подключи кабель

1. Оставь Throne открытым от имени администратора. При отключённом кабеле запусти PowerShell **от имени администратора внутри ВМ** и выполни блок. Он сохраняет копию политики, разрешает ядру Throne только TCP к `192.168.0.11:3128` через `Ethernet` и включает блокировку остальных исходящих соединений через этот адаптер. Правило DHCP сохраняется.

   ```powershell
   & {
       $ErrorActionPreference = 'Stop'
       $corePaths = @(Get-Process -Name ThroneCore |
           Select-Object -ExpandProperty Path |
           Where-Object { $_ } |
           Sort-Object -Unique)
       if (-not $corePaths.Count) { throw 'Путь к ThroneCore.exe не найден' }

       $backupPath = Join-Path $env:USERPROFILE 'firewall-before-throne.wfw'
       if (-not (Test-Path -LiteralPath $backupPath)) {
           netsh advfirewall export $backupPath
           if ($LASTEXITCODE -ne 0) { throw 'Не удалось сохранить политику брандмауэра' }
       }

       Enable-NetFirewallRule -Name 'CoreNet-DHCP-Out'
       $keep = @('CoreNet-DHCP-Out', 'Throne-Tun-Egress')
       foreach ($corePath in $corePaths) {
           $rule = New-NetFirewallRule -DisplayName 'Throne - HTTP proxy' `
               -Direction Outbound -Action Allow -Profile Any -Program $corePath `
               -InterfaceAlias 'Ethernet' -Protocol TCP `
               -RemoteAddress '192.168.0.11' -RemotePort 3128
           $keep += $rule.Name
       }

       Set-NetFirewallProfile -Name Domain,Private,Public -Enabled True -DefaultOutboundAction Block
       Get-NetFirewallRule -PolicyStore PersistentStore -Direction Outbound -Action Allow -Enabled True |
           Where-Object { $_.Name -notin $keep } |
           Disable-NetFirewallRule

       Get-NetFirewallProfile -PolicyStore ActiveStore |
           Format-Table Name, Enabled, DefaultOutboundAction
   }
   ```

   В таблице для всех трёх профилей ожидаются `True` и `Block`. Блок берёт пути запущенных ядер Throne. В режиме с правами администратора Throne может использовать `C:\Program Files\Throne Core\<каталог>\ThroneCore.exe`. [Правила Windows Firewall](https://learn.microsoft.com/windows/security/operating-system-security/network-security/windows-firewall/rules) · [New-NetFirewallRule](https://learn.microsoft.com/powershell/module/netsecurity/new-netfirewallrule)

2. В VirtualBox включи **Подключить виртуальный кабель** у **Адаптера 1**. Гостевой `Ethernet` получит адрес по DHCP. Для стандартного NAT ожидаются `10.0.2.15` и шлюз `10.0.2.2`. [NAT в VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/networkingdetails.html)
3. В Throne включи **Режим Tun**, оставь **Системный прокси** выключенным и запусти профиль из группы `VPN`. После появления `throne-tun` выполни в том же PowerShell.

   ```powershell
   New-NetFirewallRule -Name 'Throne-Tun-Egress' -DisplayName 'Throne - traffic through TUN' `
       -Direction Outbound -Action Allow -Profile Any -InterfaceAlias 'throne-tun'
   ```

4. Перезапусти профиль VLESS с включённым TUN и очисти кеш DNS Windows командой `ipconfig /flushdns`.

### 3.3. Проверь готовую ВМ

1. При активном TUN выполни команду. Она должна вывести ожидаемый IP VPN. Для настроенного профиля проверочный IP был `173.199.118.229`.

   ```powershell
   curl.exe -sS --noproxy '*' --max-time 12 https://api.ipify.org
   ```

2. Открой в браузере ВМ `http://redmine.bolid.ru`, `http://confluence.bolid.ru` и `http://testit.bolid.ru`.
3. При активном TUN проверь прямое подключение из PowerShell к `bsd-proxy`. Ожидается `False`.

   ```powershell
   Test-NetConnection 192.168.0.11 -Port 3128 -InformationLevel Quiet -WarningAction SilentlyContinue
   ```

4. Полностью закрой Throne, сохрани брандмауэр включённым и проверь прямой TCP-выход. Обе команды должны вернуть `False`. После проверки снова запусти VLESS с TUN.

   ```powershell
   Test-NetConnection 1.1.1.1 -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue
   Test-NetConnection '2606:4700:4700::1111' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue
   ```
